import 'package:sqflite_common/sqlite_api.dart';

import '../errors.dart';
import '../ledger/ledger.dart';

class PurchaseLine {
  final int productId;
  final int quantity;
  final int unitCost;
  const PurchaseLine(this.productId, this.quantity, this.unitCost);
}

class SaleLine {
  final int productId;
  final int quantity;
  final int unitPrice;
  const SaleLine(this.productId, this.quantity, this.unitPrice);
}

class TransferLine {
  final int productId;
  final int quantity;
  const TransferLine(this.productId, this.quantity);
}

/// Result of an operation that can touch an already-counted day.
class ReverseResult {
  /// True when part of the record was on a counted day: current stock was left unchanged,
  /// reports are corrected, and that day's saved count is now out of date.
  final bool onCountedDay;
  const ReverseResult(this.onCountedDay);
}

class CountResult {
  final int saved;
  final int withDifference;
  const CountResult(this.saved, this.withDifference);
}

/// One row of the daily-count screen.
class CountRow {
  final int productId;
  final String name;
  final DayFigures figures;
  final int? physical; // saved count, if any
  final int? savedExpected;
  final String? note;
  const CountRow(this.productId, this.name, this.figures, this.physical, this.savedExpected, this.note);

  /// The saved count was made against different figures (a record changed afterwards).
  bool get stale => physical != null && savedExpected != null && savedExpected != figures.expected;
}

/// All business rules in one place. Screens collect input and call these methods;
/// nothing else is allowed to write to the database.
///
/// Rules (unchanged from the PHP version):
///  * never sell / transfer / remove more than the stock in that location (no negative stock)
///  * a counted day is closed: no new movement dated on or before a product's latest count
///  * voiding or deleting reverses the effect; on a counted day stock is left alone
///  * a sale's cost is the unit cost of the latest completed purchase of that product
class InventoryService {
  final Database db;
  const InventoryService(this.db);

  // ------------------------------------------------------------------ helpers

  /// product_id -> "Name SIZE" for the given ids (or all products if null).
  /// Pass the transaction as [ex] when called inside one (using [db] there would deadlock).
  Future<Map<int, String>> productNames([Iterable<int>? ids, DatabaseExecutor? ex]) async {
    final rows = await (ex ?? db).rawQuery('''
      SELECT p.product_id AS id, p.product_name AS name, s.name AS size
      FROM products p LEFT JOIN size_types s ON s.size_type_id = p.size_type_id''');
    final all = {
      for (final r in rows)
        r['id'] as int: '${r['name']}${r['size'] == null ? '' : ' ${r['size']}'}',
    };
    if (ids == null) return all;
    return {for (final id in ids) if (all.containsKey(id)) id: all[id]!};
  }

  Future<int> latestCost(DatabaseExecutor ex, int productId) async {
    final rows = await ex.rawQuery('''
      SELECT pi.unit_price AS c FROM purchase_items pi
      JOIN purchases pu ON pu.purchase_id = pi.purchase_id
      WHERE pi.product_id = ? AND pu.status = 'completed'
      ORDER BY pu.purchase_date DESC, pi.purchase_item_id DESC LIMIT 1''', [productId]);
    return rows.isEmpty ? 0 : rows.first['c'] as int;
  }

  Future<Map<int, String>> _requireProducts(DatabaseExecutor ex, Iterable<int> ids) async {
    final names = await productNames(ids, ex);
    for (final id in ids) {
      if (!names.containsKey(id)) throw const RuleException(RuleCode.productNotFound);
    }
    return names;
  }

  void _qty(int q) {
    if (q < 1) throw const RuleException(RuleCode.invalidQuantity);
  }

  /// Returns the supplier with this name (any letter case), creating it if it is new.
  Future<int> findOrCreateSupplier(String name) async {
    final n = name.trim();
    final rows = await db.query('suppliers',
        where: 'supplier_name = ? COLLATE NOCASE', whereArgs: [n], limit: 1);
    if (rows.isNotEmpty) return rows.first['supplier_id'] as int;
    return db.insert('suppliers', {'supplier_name': n});
  }

  // ---------------------------------------------------------------- purchases

  /// Stock goes into WH.
  Future<int> recordPurchase({
    required DateTime date,
    required List<PurchaseLine> lines,
    int? supplierId,
    String? note,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      _qty(l.quantity);
      if (l.unitCost < 0) throw const RuleException(RuleCode.invalidPrice);
    }
    return db.transaction((tx) => _recordPurchaseTx(tx,
        date: date, lines: lines, supplierId: supplierId, note: note));
  }

  /// [forceId] keeps the record number when an edit replaces a purchase.
  Future<int> _recordPurchaseTx(
    DatabaseExecutor tx, {
    required DateTime date,
    required List<PurchaseLine> lines,
    int? supplierId,
    String? note,
    int? forceId,
  }) async {
    {
      final names = await _requireProducts(tx, lines.map((l) => l.productId));
      await Ledger.requireOpenDay(tx, names, ymd(date), [Loc.wh]);

      final total = lines.fold<int>(0, (s, l) => s + l.quantity * l.unitCost);
      final id = await tx.insert('purchases', {
        if (forceId != null) 'purchase_id': forceId,
        'supplier_id': supplierId,
        'purchase_date': ymdHms(date),
        'total_amount': total,
        'description': note,
      });
      for (final l in lines) {
        await tx.insert('purchase_items', {
          'purchase_id': id,
          'product_id': l.productId,
          'quantity': l.quantity,
          'unit_price': l.unitCost,
        });
        await Ledger.add(tx,
            productId: l.productId,
            location: Loc.wh,
            qtyChange: l.quantity,
            eventType: EventType.purchase,
            when: date,
            refId: id);
      }
      return id;
    }
  }

  /// Removes a purchase and its stock completely (no "voided" leftover). Refused if the day
  /// was counted or the goods were already moved on (WH would go below zero).
  Future<void> deletePurchase(int purchaseId) => db.transaction((tx) async {
        final ids = await _removePurchaseTx(tx, purchaseId);
        await _requireNotNegative(tx, ids, Loc.wh);
      });

  Future<Set<int>> _removePurchaseTx(DatabaseExecutor tx, int purchaseId) async {
    final pu = await tx.query('purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    if (pu.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    final rows = await tx.query('stock_ledger',
        where: "event_type = 'purchase' AND ref_id = ?", whereArgs: [purchaseId]);
    final names = await productNames(null, tx);
    final day = (pu.first['purchase_date'] as String).substring(0, 10);
    final ids = {for (final r in rows) r['product_id'] as int};
    await Ledger.requireOpenDay(tx, {for (final id in ids) id: names[id] ?? '#$id'}, day, [Loc.wh]);
    await tx.delete('stock_ledger',
        where: "event_type = 'purchase' AND ref_id = ?", whereArgs: [purchaseId]);
    await tx.delete('purchase_items', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    await tx.delete('purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    return ids;
  }

  Future<void> _requireNotNegative(DatabaseExecutor tx, Iterable<int> productIds, Loc loc) async {
    final names = await productNames(null, tx);
    for (final id in productIds.toSet()) {
      final have = await Ledger.stock(tx, id, loc);
      if (have < 0) {
        throw RuleException(RuleCode.wouldGoNegative,
            {'product': names[id] ?? '#$id', 'have': have, 'location': loc.db});
      }
    }
  }

  /// Replaces a purchase with new lines, keeping its number. Refused on a counted day, or if
  /// the change would leave WH with less than zero.
  Future<void> updatePurchase({
    required int purchaseId,
    required DateTime date,
    required List<PurchaseLine> lines,
    int? supplierId,
    String? note,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      _qty(l.quantity);
      if (l.unitCost < 0) throw const RuleException(RuleCode.invalidPrice);
    }
    await db.transaction((tx) async {
      final old = await _removePurchaseTx(tx, purchaseId);
      await _recordPurchaseTx(tx,
          date: date, lines: lines, supplierId: supplierId, note: note, forceId: purchaseId);
      await _requireNotNegative(tx, [...old, ...lines.map((l) => l.productId)], Loc.wh);
    });
  }

  /// Removes the purchase's items from WH. Refused if the day was counted or if WH
  /// would go negative.
  Future<void> voidPurchase(int purchaseId) async {
    await db.transaction((tx) async {
      final pu = await tx.query('purchases',
          where: "purchase_id = ? AND status = 'completed'", whereArgs: [purchaseId]);
      if (pu.isEmpty) throw const RuleException(RuleCode.alreadyVoided);
      final rows = await tx.query('stock_ledger',
          where: "event_type = 'purchase' AND ref_id = ? AND voided = 0", whereArgs: [purchaseId]);
      final names = await productNames(null, tx);
      final day = (pu.first['purchase_date'] as String).substring(0, 10);
      await Ledger.requireOpenDay(tx, {for (final r in rows) r['product_id'] as int: names[r['product_id']]!}, day, [Loc.wh]);
      await Ledger.reverse(tx, rows, names);
      await tx.update('purchases', {'status': 'voided'},
          where: 'purchase_id = ?', whereArgs: [purchaseId]);
    });
  }

  // -------------------------------------------------------------------- sales

  /// Stock comes out of the Sale location. Cost is taken from the latest purchase.
  Future<int> recordSale({
    required DateTime date,
    required List<SaleLine> lines,
    String payment = 'Cash',
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      _qty(l.quantity);
      if (l.unitPrice < 0) throw const RuleException(RuleCode.invalidPrice);
    }
    return db.transaction((tx) => _recordSaleTx(tx, date: date, lines: lines, payment: payment));
  }

  /// [forceId] keeps the bill number when an edit replaces a sale.
  Future<int> _recordSaleTx(
    DatabaseExecutor tx, {
    required DateTime date,
    required List<SaleLine> lines,
    String payment = 'Cash',
    int? forceId,
  }) async {
    {
      final names = await _requireProducts(tx, lines.map((l) => l.productId));
      await Ledger.requireOpenDay(tx, names, ymd(date), [Loc.sale]);

      final wanted = <int, int>{};
      for (final l in lines) {
        wanted[l.productId] = (wanted[l.productId] ?? 0) + l.quantity;
      }
      for (final e in wanted.entries) {
        await Ledger.requireStock(tx, e.key, names[e.key]!, Loc.sale, e.value);
      }

      final total = lines.fold<int>(0, (s, l) => s + l.quantity * l.unitPrice);
      final id = await tx.insert('sales', {
        if (forceId != null) 'sale_id': forceId,
        'sale_date': ymdHms(date),
        'total_amount': total,
        'payment_method': payment,
      });
      for (final l in lines) {
        await tx.insert('sale_items', {
          'sale_id': id,
          'product_id': l.productId,
          'quantity': l.quantity,
          'unit_price': l.unitPrice,
          'unit_cost': await latestCost(tx, l.productId),
        });
        await Ledger.add(tx,
            productId: l.productId,
            location: Loc.sale,
            qtyChange: -l.quantity,
            eventType: EventType.sale,
            when: date,
            refId: id);
      }
      return id;
    }
  }

  /// Removes a sale completely and puts its goods back in Sale. On a counted day the stock
  /// the count set is left alone (see [Ledger.reverse]).
  Future<ReverseResult> deleteSale(int saleId) async {
    return db.transaction((tx) async {
      final s = await tx.query('sales', where: 'sale_id = ?', whereArgs: [saleId]);
      if (s.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      final rows = await tx.query('stock_ledger',
          where: "event_type = 'sale' AND ref_id = ? AND voided = 0", whereArgs: [saleId]);
      final counted = await Ledger.reverse(tx, rows, await productNames(null, tx));
      await tx.delete('stock_ledger',
          where: "event_type = 'sale' AND ref_id = ?", whereArgs: [saleId]);
      await tx.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      await tx.delete('sales', where: 'sale_id = ?', whereArgs: [saleId]);
      return ReverseResult(counted);
    });
  }

  /// Replaces a sale with new lines, keeping its number. The old goods go back first, so the
  /// new bill is checked against the stock as it would be without the old one. Refused when
  /// the sale's day was counted.
  Future<void> updateSale({
    required int saleId,
    required DateTime date,
    required List<SaleLine> lines,
    String payment = 'Cash',
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      _qty(l.quantity);
      if (l.unitPrice < 0) throw const RuleException(RuleCode.invalidPrice);
    }
    await db.transaction((tx) async {
      final s = await tx.query('sales', where: 'sale_id = ?', whereArgs: [saleId]);
      if (s.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      final rows = await tx.query('stock_ledger',
          where: "event_type = 'sale' AND ref_id = ?", whereArgs: [saleId]);
      final names = await productNames(null, tx);
      final day = (s.first['sale_date'] as String).substring(0, 10);
      await Ledger.requireOpenDay(
          tx, {for (final r in rows) r['product_id'] as int: names[r['product_id']] ?? '?'}, day, [Loc.sale]);
      await tx.delete('stock_ledger',
          where: "event_type = 'sale' AND ref_id = ?", whereArgs: [saleId]);
      await tx.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      await tx.delete('sales', where: 'sale_id = ?', whereArgs: [saleId]);
      await _recordSaleTx(tx, date: date, lines: lines, payment: payment, forceId: saleId);
    });
  }

  Future<ReverseResult> voidSale(int saleId) async {
    return db.transaction((tx) async {
      final s = await tx.query('sales',
          where: "sale_id = ? AND status = 'completed'", whereArgs: [saleId]);
      if (s.isEmpty) throw const RuleException(RuleCode.alreadyVoided);
      final rows = await tx.query('stock_ledger',
          where: "event_type = 'sale' AND ref_id = ? AND voided = 0", whereArgs: [saleId]);
      final counted = await Ledger.reverse(tx, rows, await productNames(null, tx));
      await tx.update('sales', {'status': 'voided'}, where: 'sale_id = ?', whereArgs: [saleId]);
      return ReverseResult(counted);
    });
  }

  /// Permanently removes a voided sale and its (already reversed) ledger rows.
  Future<void> deleteVoidedSale(int saleId) async {
    await db.transaction((tx) async {
      final s = await tx.query('sales', where: 'sale_id = ?', whereArgs: [saleId]);
      if (s.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      if (s.first['status'] != 'voided') throw const RuleException(RuleCode.notVoided);
      await tx.delete('stock_ledger',
          where: "event_type = 'sale' AND ref_id = ? AND voided = 1", whereArgs: [saleId]);
      await tx.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      await tx.delete('sales', where: 'sale_id = ?', whereArgs: [saleId]);
    });
  }

  /// Permanently removes a voided purchase and its (already reversed) ledger rows.
  Future<void> deleteVoidedPurchase(int purchaseId) async {
    await db.transaction((tx) async {
      final p = await tx.query('purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
      if (p.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      if (p.first['status'] != 'voided') throw const RuleException(RuleCode.notVoided);
      await tx.delete('stock_ledger',
          where: "event_type = 'purchase' AND ref_id = ? AND voided = 1", whereArgs: [purchaseId]);
      await tx.delete('purchase_items', where: 'purchase_id = ?', whereArgs: [purchaseId]);
      await tx.delete('purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    });
  }

  // ---------------------------------------------------------------- transfers

  /// WH goes down and Sale goes up by the same amount.
  Future<void> transfer({
    required DateTime date,
    required List<TransferLine> lines,
    String? note,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      _qty(l.quantity);
    }
    await db.transaction((tx) async {
      final names = await _requireProducts(tx, lines.map((l) => l.productId));
      // a transfer touches both locations, so either one being counted closes the day
      await Ledger.requireOpenDay(tx, names, ymd(date));

      final wanted = <int, int>{};
      for (final l in lines) {
        wanted[l.productId] = (wanted[l.productId] ?? 0) + l.quantity;
      }
      for (final e in wanted.entries) {
        await Ledger.requireStock(tx, e.key, names[e.key]!, Loc.wh, e.value);
      }
      for (final l in lines) {
        final out = await Ledger.add(tx,
            productId: l.productId,
            location: Loc.wh,
            qtyChange: -l.quantity,
            eventType: EventType.transferOut,
            when: date,
            note: note);
        await tx.update('stock_ledger', {'group_id': out},
            where: 'ledger_id = ?', whereArgs: [out]);
        await Ledger.add(tx,
            productId: l.productId,
            location: Loc.sale,
            qtyChange: l.quantity,
            eventType: EventType.transferIn,
            when: date,
            groupId: out,
            note: note);
      }
    });
  }

  /// [groupId] is the group_id shared by the two rows of one transfer line.
  /// Refused once either location was counted, or if Sale no longer has the units.
  Future<void> deleteTransfer(int groupId) async {
    await db.transaction((tx) async {
      final rows = await tx.query('stock_ledger',
          where: 'group_id = ? AND voided = 0', whereArgs: [groupId]);
      if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      final names = await productNames(null, tx);
      final day = rows.first['event_day'] as String;
      await Ledger.requireOpenDay(
          tx, {for (final r in rows) r['product_id'] as int: names[r['product_id']]!}, day);
      await Ledger.reverse(tx, rows, names);
      // delete, not void: nothing of the line stays behind
      await tx.delete('stock_ledger', where: 'group_id = ?', whereArgs: [groupId]);
    });
  }

  /// Changes the quantity or note of one transfer line, keeping its number. Refused on a
  /// counted day, if WH has too little, or if Sale already sold what would be taken back.
  Future<void> updateTransfer({
    required int groupId,
    required int quantity,
    String? note,
    DateTime? date,
  }) async {
    _qty(quantity);
    await db.transaction((tx) async {
      final rows = await tx.query('stock_ledger', where: 'group_id = ?', whereArgs: [groupId]);
      if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      final out = rows.firstWhere((r) => (r['qty_change'] as int) < 0);
      final pid = out['product_id'] as int;
      final names = await productNames(null, tx);
      final oldDay = out['event_day'] as String;
      await Ledger.requireOpenDay(tx, {pid: names[pid] ?? '#$pid'}, oldDay);
      final when = date ?? DateTime.parse(out['event_date'] as String);
      await Ledger.requireOpenDay(tx, {pid: names[pid] ?? '#$pid'}, ymd(when));
      await tx.delete('stock_ledger', where: 'group_id = ?', whereArgs: [groupId]);
      await Ledger.requireStock(tx, pid, names[pid] ?? '#$pid', Loc.wh, quantity);
      await Ledger.add(tx,
          productId: pid,
          location: Loc.wh,
          qtyChange: -quantity,
          eventType: EventType.transferOut,
          when: when,
          groupId: groupId,
          note: note,
          ledgerId: groupId);
      await Ledger.add(tx,
          productId: pid,
          location: Loc.sale,
          qtyChange: quantity,
          eventType: EventType.transferIn,
          when: when,
          groupId: groupId,
          note: note);
      await _requireNotNegative(tx, [pid], Loc.sale);
    });
  }

  // ---------------------------------------------------------------------- FOC

  /// received = free stock from a supplier (WH +); given = free to a customer (Sale -).
  Future<int> recordFoc({
    required int productId,
    required int quantity,
    required bool received,
    required DateTime date,
    String? note,
  }) async {
    _qty(quantity);
    return db.transaction((tx) async {
      final names = await _requireProducts(tx, [productId]);
      final loc = received ? Loc.wh : Loc.sale;
      await Ledger.requireOpenDay(tx, names, ymd(date), [loc]);
      if (!received) await Ledger.requireStock(tx, productId, names[productId]!, loc, quantity);
      return Ledger.add(tx,
          productId: productId,
          location: loc,
          qtyChange: received ? quantity : -quantity,
          eventType: received ? EventType.focIn : EventType.focOut,
          when: date,
          note: note);
    });
  }

  Future<ReverseResult> deleteFoc(int ledgerId) => _deleteOne(ledgerId, const ['foc_in', 'foc_out']);

  // -------------------------------------------------------------- adjustments

  static const adjustmentKinds = ['damaged', 'lost', 'found', 'correction', 'other'];

  /// damaged / lost remove stock, found adds it. correction / other need [increase]
  /// and a [note] explaining why.
  Future<int> recordAdjustment({
    required int productId,
    required int quantity,
    required String kind,
    required Loc location,
    required DateTime date,
    bool increase = false,
    String? note,
  }) async {
    _qty(quantity);
    final int sign;
    switch (kind) {
      case 'damaged':
      case 'lost':
        sign = -1;
      case 'found':
        sign = 1;
      case 'correction':
      case 'other':
        sign = increase ? 1 : -1;
        if (note == null || note.trim().isEmpty) {
          throw const RuleException(RuleCode.reasonRequired);
        }
      default:
        throw const RuleException(RuleCode.invalidQuantity);
    }
    return db.transaction((tx) async {
      final names = await _requireProducts(tx, [productId]);
      await Ledger.requireOpenDay(tx, names, ymd(date), [location]);
      if (sign < 0) await Ledger.requireStock(tx, productId, names[productId]!, location, quantity);
      return Ledger.add(tx,
          productId: productId,
          location: location,
          qtyChange: sign * quantity,
          eventType: EventType.adjustment,
          when: date,
          reason: kind,
          note: note);
    });
  }

  Future<ReverseResult> deleteAdjustment(int ledgerId) => _deleteOne(ledgerId, const ['adjustment']);

  Future<ReverseResult> _deleteOne(int ledgerId, List<String> types) {
    return db.transaction((tx) async {
      final rows = await tx.query('stock_ledger',
          where: 'ledger_id = ? AND voided = 0 AND event_type IN (${List.filled(types.length, '?').join(',')})',
          whereArgs: [ledgerId, ...types]);
      if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      return ReverseResult(await Ledger.reverse(tx, rows, await productNames(null, tx)));
    });
  }

  // -------------------------------------------------------------- daily count

  /// Rows for the daily-count screen: expected figures plus any saved count.
  Future<List<CountRow>> countSheet(String day, Loc location) async {
    final figs = await Ledger.dayFigures(db, day, location);
    final names = await productNames();
    final saved = await db.query('daily_counts',
        where: 'inventory_date = ? AND location = ?', whereArgs: [day, location.db]);
    final byId = {for (final r in saved) r['product_id'] as int: r};
    final active = {
      for (final r in await db.query('products', columns: ['product_id', 'is_active']))
        r['product_id'] as int: r['is_active'] == 1,
    };
    final out = <CountRow>[];
    final ids = names.keys.toList()..sort((a, b) => names[a]!.compareTo(names[b]!));
    for (final id in ids) {
      if (active[id] != true && !byId.containsKey(id)) continue;
      final s = byId[id];
      out.add(CountRow(id, names[id]!, figs[id]!, s?['physical_closing'] as int?,
          s?['calculated_closing'] as int?, s?['description'] as String?));
    }
    return out;
  }

  /// Saves physical counts for [day] in [location]. Expected figures are recalculated here,
  /// never trusted from the screen. Counting a day again replaces the earlier count.
  /// A product already counted on a LATER day cannot be counted for this earlier day.
  Future<CountResult> saveCount({
    required String day,
    required Loc location,
    required Map<int, int> physical,
    Map<int, String> notes = const {},
  }) async {
    if (physical.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final v in physical.values) {
      if (v < 0) throw const RuleException(RuleCode.invalidQuantity);
    }
    return db.transaction((tx) async {
      final names = await _requireProducts(tx, physical.keys);

      final lastRows = await tx.rawQuery(
          'SELECT product_id AS pid, MAX(inventory_date) AS d FROM daily_counts WHERE location = ? GROUP BY product_id',
          [location.db]);
      final last = {for (final r in lastRows) r['pid'] as int: r['d'] as String};
      for (final pid in physical.keys) {
        final l = last[pid];
        if (l != null && l.compareTo(day) > 0) {
          throw RuleException(RuleCode.dayClosed, {'product': names[pid]!, 'countDate': l});
        }
      }

      var diffs = 0;
      final when = DateTime.parse('$day 23:59:59');
      // Opening and movements ignore this day's count rows, so one calculation serves all products.
      final figs = await Ledger.dayFigures(tx, day, location);
      for (final e in physical.entries) {
        final pid = e.key;
        // drop this day's earlier count rows so a recount replaces them
        await tx.delete('stock_ledger',
            where: "product_id = ? AND location = ? AND event_day = ? AND event_type IN ('count','count_adjust')",
            whereArgs: [pid, location.db, day]);
        final f = figs[pid]!;
        final diff = e.value - f.expected;
        if (diff != 0) {
          diffs++;
          await Ledger.add(tx,
              productId: pid,
              location: location,
              qtyChange: diff,
              eventType: EventType.count,
              when: when);
        }
        final note = notes[pid]?.trim();
        await tx.insert(
            'daily_counts',
            {
              'product_id': pid,
              'inventory_date': day,
              'location': location.db,
              'opening_quantity': f.opening,
              'calculated_closing': f.expected,
              'physical_closing': e.value,
              'difference': diff,
              'description': (note == null || note.isEmpty) ? null : note,
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      return CountResult(physical.length, diffs);
    });
  }
}