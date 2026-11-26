import 'package:sqflite_common/sqlite_api.dart';

import '../errors.dart';
import '../ledger/ledger.dart' show ymd, ymdHms;
import 'kitchen_models.dart';
import 'qty.dart';

/// Kitchen rules: items, purchases into the main WH, voiding. Screens only call these.
class KitchenService {
  final Database db;
  const KitchenService(this.db);

  static KItem itemFromRow(Map<String, Object?> r) => KItem(
        r['item_id'] as int,
        r['item_name'] as String,
        r['kind'] as String,
        r['buy_unit'] as String,
        r['use_unit'] as String,
        r['factor_milli'] as int,
        r['is_active'] == 1,
        general: r['general'] == 1,
        grp: (r['grp'] as String?) ?? '',
      );

  // -------------------------------------------------------------------- items

  Future<List<KItem>> items() async {
    final rows = await db.query('k_items',
        orderBy: 'is_active DESC, kind DESC, item_name COLLATE NOCASE');
    return [for (final r in rows) itemFromRow(r)];
  }

  /// The item group the user picked. Juice and vegetables count as wet goods.
  static String _group(String kind) => const ['wet', 'dry', 'juice', 'vegetable'].contains(kind) ? kind : 'wet';

  (String, String, String, int) _clean(
      String name, String kind, String buyUnit, String useUnit, int factorMilli) {
    final n = name.trim();
    if (n.isEmpty) throw const RuleException(RuleCode.nameRequired);
    final buy = buyUnit.trim();
    final use = useUnit.trim();
    if (buy.isEmpty || use.isEmpty) throw const RuleException(RuleCode.unitRequired);
    final same = buy.toLowerCase() == use.toLowerCase();
    if (!same && factorMilli < 1) throw const RuleException(RuleCode.invalidQuantity);
    return (n, buy, use, same ? 1000 : factorMilli);
  }

  Future<void> _checkDuplicate(String name, int exceptId) async {
    final rows = await db.rawQuery(
        'SELECT 1 FROM k_items WHERE item_name = ? COLLATE NOCASE AND item_id != ? LIMIT 1',
        [name, exceptId]);
    if (rows.isNotEmpty) throw const RuleException(RuleCode.duplicateName);
  }

  Future<int> addItem({
    required String name,
    required String kind,
    required String buyUnit,
    required String useUnit,
    required int factorMilli,
    bool general = false,
  }) async {
    final (n, buy, use, factor) = _clean(name, kind, buyUnit, useUnit, factorMilli);
    await _checkDuplicate(n, -1);
    return db.insert('k_items', {
      'item_name': n,
      'kind': kind == 'dry' ? 'dry' : 'wet',
      'grp': _group(kind),
      'buy_unit': buy,
      'use_unit': use,
      'factor_milli': factor,
      'general': general ? 1 : 0,
    });
  }

  /// Changing the conversion only affects purchases made afterwards; stock already in the
  /// warehouse is kept in the stock unit.
  Future<void> updateItem({
    required int id,
    required String name,
    required String kind,
    required String buyUnit,
    required String useUnit,
    required int factorMilli,
    bool general = false,
  }) async {
    final (n, buy, use, factor) = _clean(name, kind, buyUnit, useUnit, factorMilli);
    await _checkDuplicate(n, id);
    await db.update(
      'k_items',
      {
        'item_name': n,
        'kind': kind == 'dry' ? 'dry' : 'wet',
        'grp': _group(kind),
        'buy_unit': buy,
        'use_unit': use,
        'factor_milli': factor,
        'general': general ? 1 : 0,
      },
      where: 'item_id = ?',
      whereArgs: [id],
    );
  }

  /// An item that still has stock cannot be hidden, or that stock would vanish from the lists.
  Future<void> setItemActive(int id, bool active) async {
    if (!active) {
      final have = await _totalStock(db, id);
      if (have > 0) {
        final name = (await db.query('k_items',
                columns: ['item_name'], where: 'item_id = ?', whereArgs: [id]))
            .first['item_name'];
        throw RuleException(RuleCode.stillInStock, {'product': '$name', 'have': fmtMilli(have)});
      }
    }
    await db.update('k_items', {'is_active': active ? 1 : 0},
        where: 'item_id = ?', whereArgs: [id]);
  }

  /// Only an item that was never bought or moved can be deleted; otherwise hide it.
  Future<void> deleteItem(int id) async {
    final rows = await db.query('k_items',
        columns: ['item_name'], where: 'item_id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    for (final t in const ['k_ledger', 'k_purchase_items']) {
      final c = (await db.rawQuery('SELECT COUNT(*) AS c FROM $t WHERE item_id = ?', [id]))
          .first['c'] as int;
      if (c > 0) {
        throw RuleException(RuleCode.hasHistory, {'name': '${rows.first['item_name']}'});
      }
    }
    final inRecipe = (await db.rawQuery('SELECT COUNT(*) AS c FROM k_recipe WHERE item_id = ?', [id]))
        .first['c'] as int;
    if (inRecipe > 0) throw RuleException(RuleCode.inRecipe, {'name': '${rows.first['item_name']}'});
    await db.delete('k_items', where: 'item_id = ?', whereArgs: [id]);
  }

  // -------------------------------------------------------------------- stock

  static Future<int> _totalStock(DatabaseExecutor ex, int itemId) async {
    final r = await ex.rawQuery(
        'SELECT COALESCE(SUM(qty_milli), 0) AS s FROM k_ledger WHERE item_id = ? AND voided = 0',
        [itemId]);
    return r.first['s'] as int;
  }

  /// Stock of one item in one place, in the stock unit (thousandths).
  Future<int> stock(int itemId, KLoc loc) async {
    final r = await db.rawQuery(
        'SELECT COALESCE(SUM(qty_milli), 0) AS s FROM k_ledger '
        'WHERE item_id = ? AND location = ? AND voided = 0',
        [itemId, loc.db]);
    return r.first['s'] as int;
  }

  static Future<void> _ledger(
    DatabaseExecutor ex, {
    required int itemId,
    required KLoc loc,
    required int qtyMilli,
    required String type,
    required DateTime when,
    int? refId,
    int? groupId,
    String? note,
  }) async {
    await ex.insert('k_ledger', {
      'item_id': itemId,
      'location': loc.db,
      'qty_milli': qtyMilli,
      'event_type': type,
      'event_date': ymdHms(when),
      'event_day': ymd(when),
      'ref_id': refId,
      'group_id': groupId,
      'note': note,
    });
  }

  // ---------------------------------------------------------------- transfers

  static Future<int> _stockTx(DatabaseExecutor ex, int itemId, String loc) async {
    final r = await ex.rawQuery(
        'SELECT COALESCE(SUM(qty_milli), 0) AS s FROM k_ledger '
        'WHERE item_id = ? AND location = ? AND voided = 0',
        [itemId, loc]);
    return r.first['s'] as int;
  }

  /// Moves goods from the main WH to Kitchen or BBQ. WH goes down, the section goes up.
  Future<void> transfer({
    required DateTime date,
    required KLoc to,
    required List<KTransferLine> lines,
    String? note,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    if (to == KLoc.wh) throw const RuleException(RuleCode.invalidQuantity);
    for (final l in lines) {
      if (l.qtyMilli < 1) throw const RuleException(RuleCode.invalidQuantity);
    }
    await db.transaction((tx) async {
      final wanted = <int, int>{};
      for (final l in lines) {
        wanted[l.itemId] = (wanted[l.itemId] ?? 0) + l.qtyMilli;
      }
      for (final e in wanted.entries) {
        final rows = await tx.query('k_items',
            columns: ['item_name'], where: 'item_id = ?', whereArgs: [e.key]);
        if (rows.isEmpty) throw const RuleException(RuleCode.productNotFound);
        final have = await _stockTx(tx, e.key, 'wh');
        if (e.value > have) {
          throw RuleException(RuleCode.notEnoughStock, {
            'product': '${rows.first['item_name']}',
            'have': fmtMilli(have),
            'wanted': fmtMilli(e.value),
            'location': 'wh',
          });
        }
      }
      for (final l in lines) {
        final out = await tx.insert('k_ledger', {
          'item_id': l.itemId,
          'location': 'wh',
          'qty_milli': -l.qtyMilli,
          'event_type': 'transfer_out',
          'event_date': ymdHms(date),
          'event_day': ymd(date),
          'note': note,
        });
        await tx.update('k_ledger', {'group_id': out}, where: 'ledger_id = ?', whereArgs: [out]);
        await _ledger(tx,
            itemId: l.itemId,
            loc: to,
            qtyMilli: l.qtyMilli,
            type: 'transfer_in',
            when: date,
            groupId: out,
            note: note);
      }
    });
  }

  /// Removes one moved line completely (both its WH and department rows). Refused when the
  /// department no longer holds that much.
  Future<void> deleteTransfer(int groupId) => db.transaction((tx) async {
        final rows = await tx.query('k_ledger', where: 'group_id = ?', whereArgs: [groupId]);
        if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
        final pairs = {for (final r in rows) (r['item_id'] as int, r['location'] as String)};
        await tx.delete('k_ledger', where: 'group_id = ?', whereArgs: [groupId]);
        await _requireNotNegative(tx, pairs);
      });

  /// Changes a moved line (quantity, destination, note), keeping its number. Refused if the
  /// WH has too little, or a department would be left with less than it already used.
  Future<void> updateTransfer({
    required int groupId,
    required KLoc to,
    required int qtyMilli,
    String? note,
    DateTime? date,
  }) async {
    if (qtyMilli < 1) throw const RuleException(RuleCode.invalidQuantity);
    if (to == KLoc.wh) throw const RuleException(RuleCode.invalidQuantity);
    await db.transaction((tx) async {
      final rows = await tx.query('k_ledger', where: 'group_id = ?', whereArgs: [groupId]);
      if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      final out = rows.firstWhere((r) => (r['qty_milli'] as int) < 0);
      final itemId = out['item_id'] as int;
      final when = date ?? DateTime.parse(out['event_date'] as String);
      final oldPlaces = {for (final r in rows) r['location'] as String};
      await tx.delete('k_ledger', where: 'group_id = ?', whereArgs: [groupId]);
      final have = await _stockTx(tx, itemId, 'wh');
      if (qtyMilli > have) {
        final name = (await tx.query('k_items',
                columns: ['item_name'], where: 'item_id = ?', whereArgs: [itemId]))
            .first['item_name'];
        throw RuleException(RuleCode.notEnoughStock, {
          'product': '$name',
          'have': fmtMilli(have),
          'wanted': fmtMilli(qtyMilli),
          'location': 'wh',
        });
      }
      await tx.insert('k_ledger', {
        'ledger_id': groupId,
        'item_id': itemId,
        'location': 'wh',
        'qty_milli': -qtyMilli,
        'event_type': 'transfer_out',
        'event_date': ymdHms(when),
        'event_day': ymd(when),
        'group_id': groupId,
        'note': note,
      });
      await _ledger(tx,
          itemId: itemId,
          loc: to,
          qtyMilli: qtyMilli,
          type: 'transfer_in',
          when: when,
          groupId: groupId,
          note: note);
      await _requireNotNegative(tx, [for (final loc in {...oldPlaces, to.db}) (itemId, loc)]);
    });
  }

  /// Takes one moved line back (undo). Refused when the section no longer holds that much.
  Future<void> voidTransfer(int groupId) async {
    await db.transaction((tx) async {
      final rows = await tx.query('k_ledger',
          where: 'group_id = ? AND voided = 0', whereArgs: [groupId]);
      if (rows.isEmpty) throw const RuleException(RuleCode.alreadyVoided);
      for (final r in rows) {
        final q = r['qty_milli'] as int;
        if (q <= 0) continue; // only the receiving side can run short
        final id = r['item_id'] as int;
        final have = await _stockTx(tx, id, r['location'] as String);
        if (have - q < 0) {
          final name = (await tx.query('k_items',
                  columns: ['item_name'], where: 'item_id = ?', whereArgs: [id]))
              .first['item_name'];
          throw RuleException(RuleCode.wouldGoNegative,
              {'product': '$name', 'have': fmtMilli(have), 'location': r['location'] as String});
        }
      }
      for (final r in rows) {
        await tx.update('k_ledger', {'voided': 1}, where: 'ledger_id = ?', whereArgs: [r['ledger_id']]);
      }
    });
  }

  // ---------------------------------------------------------------- purchases

  /// Bought goods go into the main WH, converted to each item's stock unit.
  Future<int> recordPurchase({
    required DateTime date,
    required List<KPurchaseLine> lines,
    int? supplierId,
    String? note,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      if (l.buyQtyMilli < 1) throw const RuleException(RuleCode.invalidQuantity);
      if (l.unitPrice < 0) throw const RuleException(RuleCode.invalidPrice);
    }
    return db.transaction((tx) => _recordPurchaseTx(tx,
        date: date, lines: lines, supplierId: supplierId, note: note));
  }

  /// [forceId] keeps the record number when an edit replaces a purchase.
  Future<int> _recordPurchaseTx(
    DatabaseExecutor tx, {
    required DateTime date,
    required List<KPurchaseLine> lines,
    int? supplierId,
    String? note,
    int? forceId,
  }) async {
    {
      final items = <int, KItem>{};
      for (final l in lines) {
        final rows = await tx.query('k_items', where: 'item_id = ?', whereArgs: [l.itemId]);
        if (rows.isEmpty) throw const RuleException(RuleCode.productNotFound);
        items[l.itemId] = itemFromRow(rows.first);
      }
      final total = lines.fold<int>(0, (s, l) => s + lineTotal(l.buyQtyMilli, l.unitPrice));
      final id = await tx.insert('k_purchases', {
        if (forceId != null) 'purchase_id': forceId,
        'supplier_id': supplierId,
        'purchase_date': ymdHms(date),
        'total_amount': total,
        'description': note,
      });
      for (final l in lines) {
        final use = toUseMilli(l.buyQtyMilli, items[l.itemId]!.factorMilli);
        if (use < 1) throw const RuleException(RuleCode.invalidQuantity);
        await tx.insert('k_purchase_items', {
          'purchase_id': id,
          'item_id': l.itemId,
          'buy_qty_milli': l.buyQtyMilli,
          'unit_price': l.unitPrice,
          'use_qty_milli': use,
        });
        await _ledger(tx,
            itemId: l.itemId, loc: KLoc.wh, qtyMilli: use, type: 'purchase', when: date, refId: id);
      }
      return id;
    }
  }

  /// Refuses when any of these (item, place) pairs holds less than zero.
  static Future<void> _requireNotNegative(DatabaseExecutor tx, Iterable<(int, String)> pairs) async {
    for (final k in pairs.toSet()) {
      final have = await _stockTx(tx, k.$1, k.$2);
      if (have < 0) {
        final name = (await tx.query('k_items',
                columns: ['item_name'], where: 'item_id = ?', whereArgs: [k.$1]))
            .first['item_name'];
        throw RuleException(RuleCode.wouldGoNegative,
            {'product': '$name', 'have': fmtMilli(have), 'location': k.$2});
      }
    }
  }

  /// Removes a purchase and its stock completely. Refused if the goods were already used or
  /// moved on (the WH would go below zero).
  Future<void> deletePurchase(int purchaseId) => db.transaction((tx) async {
        final pairs = await _removePurchaseTx(tx, purchaseId);
        await _requireNotNegative(tx, pairs);
      });

  Future<Set<(int, String)>> _removePurchaseTx(DatabaseExecutor tx, int purchaseId) async {
    final pu = await tx.query('k_purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    if (pu.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    final rows = await tx.query('k_ledger',
        where: "event_type = 'purchase' AND ref_id = ?", whereArgs: [purchaseId]);
    final pairs = {for (final r in rows) (r['item_id'] as int, r['location'] as String)};
    await tx.delete('k_ledger',
        where: "event_type = 'purchase' AND ref_id = ?", whereArgs: [purchaseId]);
    await tx.delete('k_purchase_items', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    await tx.delete('k_purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    return pairs;
  }

  /// Replaces a purchase with new lines, keeping its number. Refused if the change would leave
  /// the WH with less than zero of any item.
  Future<void> updatePurchase({
    required int purchaseId,
    required DateTime date,
    required List<KPurchaseLine> lines,
    int? supplierId,
    String? note,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      if (l.buyQtyMilli < 1) throw const RuleException(RuleCode.invalidQuantity);
      if (l.unitPrice < 0) throw const RuleException(RuleCode.invalidPrice);
    }
    await db.transaction((tx) async {
      final old = await _removePurchaseTx(tx, purchaseId);
      await _recordPurchaseTx(tx,
          date: date, lines: lines, supplierId: supplierId, note: note, forceId: purchaseId);
      await _requireNotNegative(tx, [...old, for (final l in lines) (l.itemId, 'wh')]);
    });
  }

  /// Takes the purchase back out of the WH. Refused if part of it was already used or moved
  /// (WH would go below zero).
  Future<void> voidPurchase(int purchaseId) async {
    await db.transaction((tx) async {
      final pu = await tx.query('k_purchases',
          where: "purchase_id = ? AND status = 'completed'", whereArgs: [purchaseId]);
      if (pu.isEmpty) throw const RuleException(RuleCode.alreadyVoided);
      final rows = await tx.query('k_ledger',
          where: "event_type = 'purchase' AND ref_id = ? AND voided = 0", whereArgs: [purchaseId]);

      final delta = <int, int>{};
      for (final r in rows) {
        final id = r['item_id'] as int;
        delta[id] = (delta[id] ?? 0) - (r['qty_milli'] as int);
      }
      for (final e in delta.entries) {
        final have = (await tx.rawQuery(
                'SELECT COALESCE(SUM(qty_milli), 0) AS s FROM k_ledger '
                "WHERE item_id = ? AND location = 'wh' AND voided = 0",
                [e.key]))
            .first['s'] as int;
        if (have + e.value < 0) {
          final name = (await tx.query('k_items',
                  columns: ['item_name'], where: 'item_id = ?', whereArgs: [e.key]))
              .first['item_name'];
          throw RuleException(RuleCode.wouldGoNegative,
              {'product': '$name', 'have': fmtMilli(have), 'location': 'wh'});
        }
      }
      for (final r in rows) {
        await tx.update('k_ledger', {'voided': 1},
            where: 'ledger_id = ?', whereArgs: [r['ledger_id']]);
      }
      await tx.update('k_purchases', {'status': 'voided'},
          where: 'purchase_id = ?', whereArgs: [purchaseId]);
    });
  }

  /// Permanently removes a voided purchase (and its already-reversed ledger rows).
  Future<void> deleteVoidedPurchase(int purchaseId) async {
    await db.transaction((tx) async {
      final p = await tx.query('k_purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
      if (p.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      if (p.first['status'] != 'voided') throw const RuleException(RuleCode.notVoided);
      await tx.delete('k_ledger',
          where: "event_type = 'purchase' AND ref_id = ? AND voided = 1", whereArgs: [purchaseId]);
      await tx.delete('k_purchase_items', where: 'purchase_id = ?', whereArgs: [purchaseId]);
      await tx.delete('k_purchases', where: 'purchase_id = ?', whereArgs: [purchaseId]);
    });
  }
}