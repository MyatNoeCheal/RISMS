/// Where kitchen stock can be. Only the main warehouse is used so far.
enum KLoc {
  wh,
  kitchen,
  bbq,
  staff,
  juice,
  pounded;

  String get db => name;

  static KLoc fromDb(String v) =>
      KLoc.values.firstWhere((l) => l.name == v, orElse: () => KLoc.wh);
}

/// A kitchen ingredient or supply. Bought in [buyUnit], stocked and used in [useUnit];
/// 1 [buyUnit] = [factorMilli] / 1000 [useUnit].
class KItem {
  final int id;
  final String name;
  final String kind; // 'wet' (ကုန်စို) or 'dry' (ကုန်ခြောက်)
  final String buyUnit;
  final String useUnit;
  final int factorMilli;
  final bool active;

  /// Shared by all departments: used straight from the main WH, never transferred.
  final bool general;

  /// 'wet', 'dry', 'juice' or 'vegetable' ('' on items saved before groups existed).
  final String grp;
  const KItem(this.id, this.name, this.kind, this.buyUnit, this.useUnit, this.factorMilli, this.active,
      {this.general = false, this.grp = ''});

  /// The group shown to the user.
  String get group => grp.isEmpty ? kind : grp;
  bool get isWet => kind == 'wet';
  bool get sameUnit => buyUnit.toLowerCase() == useUnit.toLowerCase();
}

class KPurchaseLine {
  final int itemId;
  final int buyQtyMilli; // in the buying unit
  final int unitPrice; // Ks per buying unit
  const KPurchaseLine(this.itemId, this.buyQtyMilli, this.unitPrice);
}

/// One row of the warehouse stock list.
class KStockRow {
  final KItem item;
  final int whMilli; // in the stock unit
  final int value; // Ks, at the latest purchase price
  final int kitchenMilli; // in the Kitchen section
  final int bbqMilli; // in the BBQ section
  final int staffMilli; // with the Staff
  final int juiceMilli; // in the Juice department
  final int poundedMilli; // in the Pounded department
  final int price; // Ks per buying unit at the latest purchase (0 if never bought)
  const KStockRow(this.item, this.whMilli, this.value,
      {this.kitchenMilli = 0,
      this.bbqMilli = 0,
      this.staffMilli = 0,
      this.juiceMilli = 0,
      this.poundedMilli = 0,
      this.price = 0});

  /// Stock held at a department / place, in the stock unit.
  int milliAt(KLoc loc) => switch (loc) {
        KLoc.wh => whMilli,
        KLoc.kitchen => kitchenMilli,
        KLoc.bbq => bbqMilli,
        KLoc.staff => staffMilli,
        KLoc.juice => juiceMilli,
        KLoc.pounded => poundedMilli,
      };

  /// Ks value of a quantity (in the stock unit) at the latest buying price.
  int valueOf(int milli) => (milli * price + item.factorMilli ~/ 2) ~/ item.factorMilli;
}

class KPurchaseItem {
  final String name;
  final String unit;
  final int buyQtyMilli;
  final int unitPrice;
  final int itemId;
  const KPurchaseItem(this.name, this.unit, this.buyQtyMilli, this.unitPrice, {this.itemId = 0});
}

class KPurchaseRecord {
  final int id;
  final String date; // 'YYYY-MM-DD HH:MM:SS'
  final int total;
  final bool voided;
  final String? supplier;
  final List<KPurchaseItem> items;
  final int? supplierId;
  final String? note;
  const KPurchaseRecord(this.id, this.date, this.total, this.voided, this.supplier, this.items,
      {this.supplierId, this.note});
}

class KTransferLine {
  final int itemId;
  final int qtyMilli; // in the use (stock) unit
  const KTransferLine(this.itemId, this.qtyMilli);
}

/// One moved item (a transfer line) as shown in the transfer history.
class KTransferRecord {
  final int groupId;
  final String date; // 'YYYY-MM-DD HH:MM:SS'
  final String itemName;
  final String unit;
  final int qtyMilli;
  final KLoc to;
  final bool voided;
  final String? note;
  final int itemId;
  const KTransferRecord(
      this.groupId, this.date, this.itemName, this.unit, this.qtyMilli, this.to, this.voided, this.note,
      {this.itemId = 0});
}

/// A dish on the kitchen menu. Sold from one section; its recipe is used up from that section.
class KMenuItem {
  final int id;
  final String name;
  final KLoc section; // kitchen or bbq
  final int price; // Ks per serving
  final bool active;
  final int ingredients; // lines in the recipe
  final int packing; // Ks per serving added as service charge on a take-away bill
  const KMenuItem(this.id, this.name, this.section, this.price, this.active, this.ingredients,
      {this.packing = 0});
}

/// One ingredient of a recipe: [qtyMilli] of the item's stock unit for ONE serving.
class KRecipeLine {
  final int itemId;
  final int qtyMilli;
  const KRecipeLine(this.itemId, this.qtyMilli);
}

class KSaleLine {
  final int menuId;
  final int qty; // servings
  const KSaleLine(this.menuId, this.qty);
}

class KSaleItem {
  final String name;
  final int qty;
  final int price;
  final String section; // 'kitchen' | 'bbq' | 'juice' | 'pounded'
  final int packing; // Ks per serving charged for packing (0 when eat in)
  final int menuId;
  const KSaleItem(this.name, this.qty, this.price, [this.section = 'kitchen', this.packing = 0, this.menuId = 0]);
}

class KSaleRecord {
  final int id;
  final String date;
  final int total; // dishes + packing service charge
  final bool voided;
  final String? note;
  final List<KSaleItem> items;
  final bool takeAway;
  const KSaleRecord(this.id, this.date, this.total, this.voided, this.note, this.items,
      {this.takeAway = false});

  /// The packing service charge on this bill.
  int get serviceCharge => items.fold(0, (s, i) => s + i.qty * i.packing);
}