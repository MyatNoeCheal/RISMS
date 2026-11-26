import 'package:sqflite_common/sqlite_api.dart';

import '../errors.dart';
import '../ledger/ledger.dart' show ymd, ymdHms;
import 'kitchen_models.dart';
import 'qty.dart';

/// Kitchen menu, recipes and sales. Selling a dish uses up its recipe's ingredients from the
/// section that sells it (Kitchen or BBQ). Screens only call these methods.
class KitchenSalesService {
  final Database db;
  const KitchenSalesService(this.db);

  // --------------------------------------------------------------------- menu

  Future<List<KMenuItem>> menu() async {
    final rows = await db.rawQuery(
        'SELECT m.*, (SELECT COUNT(*) FROM k_recipe r WHERE r.menu_id = m.menu_id) AS n '
        'FROM k_menu m ORDER BY m.is_active DESC, m.section, m.menu_name COLLATE NOCASE');
    return [
      for (final r in rows)
        KMenuItem(r['menu_id'] as int, r['menu_name'] as String, KLoc.fromDb(r['section'] as String),
            r['price'] as int, r['is_active'] == 1, r['n'] as int,
            packing: r['packing_price'] as int),
    ];
  }

  (String, String) _cleanMenu(String name, KLoc section, int price, int packing) {
    final n = name.trim();
    if (n.isEmpty) throw const RuleException(RuleCode.nameRequired);
    if (section == KLoc.wh || section == KLoc.staff) {
      throw const RuleException(RuleCode.invalidQuantity);
    }
    if (price < 0 || packing < 0) throw const RuleException(RuleCode.invalidPrice);
    return (n, section.db);
  }

  Future<void> _checkMenuDuplicate(String name, int exceptId) async {
    final rows = await db.rawQuery(
        'SELECT 1 FROM k_menu WHERE menu_name = ? COLLATE NOCASE AND menu_id != ? LIMIT 1',
        [name, exceptId]);
    if (rows.isNotEmpty) throw const RuleException(RuleCode.duplicateName);
  }

  /// [packing] is the service charge per serving added when a bill is take away.
  Future<int> addMenu(
      {required String name, required KLoc section, required int price, int packing = 0}) async {
    final (n, sec) = _cleanMenu(name, section, price, packing);
    await _checkMenuDuplicate(n, -1);
    return db.insert(
        'k_menu', {'menu_name': n, 'section': sec, 'price': price, 'packing_price': packing});
  }

  /// A new price or section only affects sales made afterwards; past sales keep their price.
  Future<void> updateMenu(
      {required int id,
      required String name,
      required KLoc section,
      required int price,
      int packing = 0}) async {
    final (n, sec) = _cleanMenu(name, section, price, packing);
    await _checkMenuDuplicate(n, id);
    await db.update(
        'k_menu', {'menu_name': n, 'section': sec, 'price': price, 'packing_price': packing},
        where: 'menu_id = ?', whereArgs: [id]);
  }

  Future<void> setMenuActive(int id, bool active) => db.update(
      'k_menu', {'is_active': active ? 1 : 0}, where: 'menu_id = ?', whereArgs: [id]);

  /// Only a dish that was never sold can be deleted; otherwise hide it.
  Future<void> deleteMenu(int id) async {
    final rows = await db.query('k_menu', columns: ['menu_name'], where: 'menu_id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    final sold = (await db.rawQuery('SELECT COUNT(*) AS c FROM k_sale_items WHERE menu_id = ?', [id]))
        .first['c'] as int;
    if (sold > 0) throw RuleException(RuleCode.hasHistory, {'name': '${rows.first['menu_name']}'});
    await db.transaction((tx) async {
      await tx.delete('k_recipe', where: 'menu_id = ?', whereArgs: [id]);
      await tx.delete('k_menu', where: 'menu_id = ?', whereArgs: [id]);
    });
  }

  // ------------------------------------------------------------------ recipes

  Future<List<KRecipeLine>> recipe(int menuId) async {
    final rows = await db.query('k_recipe', where: 'menu_id = ?', whereArgs: [menuId], orderBy: 'recipe_id');
    return [for (final r in rows) KRecipeLine(r['item_id'] as int, r['qty_milli'] as int)];
  }

  /// Replaces the whole recipe of a dish. Each line is the amount of one item used by ONE serving.
  Future<void> setRecipe(int menuId, List<KRecipeLine> lines) async {
    final seen = <int>{};
    for (final l in lines) {
      if (l.qtyMilli < 1) throw const RuleException(RuleCode.invalidQuantity);
      if (!seen.add(l.itemId)) throw const RuleException(RuleCode.duplicateName);
    }
    await db.transaction((tx) async {
      final m = await tx.query('k_menu', where: 'menu_id = ?', whereArgs: [menuId]);
      if (m.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      for (final l in lines) {
        final i = await tx.query('k_items', where: 'item_id = ?', whereArgs: [l.itemId]);
        if (i.isEmpty) throw const RuleException(RuleCode.productNotFound);
      }
      await tx.delete('k_recipe', where: 'menu_id = ?', whereArgs: [menuId]);
      for (final l in lines) {
        await tx.insert('k_recipe', {'menu_id': menuId, 'item_id': l.itemId, 'qty_milli': l.qtyMilli});
      }
    });
  }

  // -------------------------------------------------------------------- sales

  /// Records a sale and uses up the ingredients of every dish from the section selling it.
  /// Refused if a section does not have enough of an ingredient (stock never goes negative).
  /// A [takeAway] bill adds each dish's packing price per serving as a service charge.
  Future<int> recordSale({
    required DateTime date,
    required List<KSaleLine> lines,
    String? note,
    bool takeAway = false,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      if (l.qty < 1) throw const RuleException(RuleCode.invalidQuantity);
    }
    return db.transaction((tx) => _recordSaleTx(tx,
        date: date, lines: lines, note: note, takeAway: takeAway));
  }

  /// [forceId] keeps the bill number when an edit replaces a sale.
  Future<int> _recordSaleTx(
    DatabaseExecutor tx, {
    required DateTime date,
    required List<KSaleLine> lines,
    String? note,
    bool takeAway = false,
    int? forceId,
  }) async {
    {
      final menu = <int, Map<String, Object?>>{};
      for (final l in lines) {
        final rows = await tx.query('k_menu', where: 'menu_id = ?', whereArgs: [l.menuId]);
        if (rows.isEmpty) throw const RuleException(RuleCode.productNotFound);
        menu[l.menuId] = rows.first;
      }

      // ingredient needs per (item, section)
      final need = <(int, String), int>{};
      for (final l in lines) {
        final section = menu[l.menuId]!['section'] as String;
        final recipe = await tx.query('k_recipe', where: 'menu_id = ?', whereArgs: [l.menuId]);
        for (final r in recipe) {
          final itemId = r['item_id'] as int;
          final k = (itemId, section);
          need[k] = (need[k] ?? 0) + (r['qty_milli'] as int) * l.qty;
        }
      }
      for (final e in need.entries) {
        final have = (await tx.rawQuery(
                'SELECT COALESCE(SUM(qty_milli), 0) AS s FROM k_ledger '
                'WHERE item_id = ? AND location = ? AND voided = 0',
                [e.key.$1, e.key.$2]))
            .first['s'] as int;
        if (have < e.value) {
          final name = (await tx.query('k_items',
                  columns: ['item_name'], where: 'item_id = ?', whereArgs: [e.key.$1]))
              .first['item_name'];
          throw RuleException(RuleCode.notEnoughStock, {
            'product': '$name',
            'have': fmtMilli(have),
            'wanted': fmtMilli(e.value),
            'location': e.key.$2,
          });
        }
      }

      int packingOf(KSaleLine l) => takeAway ? menu[l.menuId]!['packing_price'] as int : 0;
      final total = lines.fold<int>(
          0, (s, l) => s + l.qty * ((menu[l.menuId]!['price'] as int) + packingOf(l)));
      final id = await tx.insert('k_sales', {
        if (forceId != null) 'sale_id': forceId,
        'sale_date': ymdHms(date),
        'total_amount': total,
        'order_type': takeAway ? 'take' : 'eat',
        'note': note,
      });
      for (final l in lines) {
        final m = menu[l.menuId]!;
        await tx.insert('k_sale_items', {
          'sale_id': id,
          'menu_id': l.menuId,
          'section': m['section'],
          'qty': l.qty,
          'unit_price': m['price'],
          'packing_price': packingOf(l),
        });
      }
      for (final e in need.entries) {
        await tx.insert('k_ledger', {
          'item_id': e.key.$1,
          'location': e.key.$2,
          'qty_milli': -e.value,
          'event_type': 'sale_use',
          'event_date': ymdHms(date),
          'event_day': ymd(date),
          'ref_id': id,
        });
      }
      return id;
    }
  }

  /// Gives the ingredients back to the sections and marks the sale voided.
  Future<void> voidSale(int saleId) async {
    await db.transaction((tx) async {
      final s = await tx.query('k_sales',
          where: "sale_id = ? AND status = 'completed'", whereArgs: [saleId]);
      if (s.isEmpty) throw const RuleException(RuleCode.alreadyVoided);
      await tx.update('k_ledger', {'voided': 1},
          where: "event_type = 'sale_use' AND ref_id = ? AND voided = 0", whereArgs: [saleId]);
      await tx.update('k_sales', {'status': 'voided'}, where: 'sale_id = ?', whereArgs: [saleId]);
    });
  }

  Future<void> deleteVoidedSale(int saleId) async {
    await db.transaction((tx) async {
      final s = await tx.query('k_sales', where: 'sale_id = ?', whereArgs: [saleId]);
      if (s.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      if (s.first['status'] != 'voided') throw const RuleException(RuleCode.notVoided);
      await tx.delete('k_ledger',
          where: "event_type = 'sale_use' AND ref_id = ?", whereArgs: [saleId]);
      await tx.delete('k_sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      await tx.delete('k_sales', where: 'sale_id = ?', whereArgs: [saleId]);
    });
  }

  /// Removes a bill completely and gives its ingredients back to the sections.
  Future<void> deleteSale(int saleId) => db.transaction((tx) => _removeSaleTx(tx, saleId));

  Future<void> _removeSaleTx(DatabaseExecutor tx, int saleId) async {
    final s = await tx.query('k_sales', where: 'sale_id = ?', whereArgs: [saleId]);
    if (s.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    await tx.delete('k_ledger', where: "event_type = 'sale_use' AND ref_id = ?", whereArgs: [saleId]);
    await tx.delete('k_sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
    await tx.delete('k_sales', where: 'sale_id = ?', whereArgs: [saleId]);
  }

  /// Replaces a bill with new dishes, keeping its number. The old ingredients go back first, so
  /// the new bill is checked against the stock as it would be without the old one.
  Future<void> updateSale({
    required int saleId,
    required DateTime date,
    required List<KSaleLine> lines,
    String? note,
    bool takeAway = false,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      if (l.qty < 1) throw const RuleException(RuleCode.invalidQuantity);
    }
    await db.transaction((tx) async {
      await _removeSaleTx(tx, saleId);
      await _recordSaleTx(tx,
          date: date, lines: lines, note: note, takeAway: takeAway, forceId: saleId);
    });
  }
}