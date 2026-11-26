// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FL Bar Inventory';

  @override
  String get navHome => 'Home';

  @override
  String get navWh => 'WH';

  @override
  String get navSale => 'Sale';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get locWh => 'WH';

  @override
  String get locSale => 'Sale';

  @override
  String get ruleInvalidQuantity =>
      'Quantity must be a whole number of 1 or more.';

  @override
  String get ruleInvalidPrice => 'Price must be 0 or more.';

  @override
  String get ruleNoItems => 'Add at least one product.';

  @override
  String get ruleProductNotFound => 'Product not found.';

  @override
  String ruleNotEnoughStock(
      Object product, Object have, Object location, Object wanted) {
    return '$product: only $have in $location stock (you entered $wanted).';
  }

  @override
  String ruleDayClosed(Object product, Object countDate) {
    return '$product: already counted on $countDate, so that date is closed. Use a later date.';
  }

  @override
  String ruleWouldGoNegative(Object product, Object have, Object location) {
    return '$product: only $have in $location stock, so undoing this would make stock negative.';
  }

  @override
  String get ruleRecordNotFound => 'Record not found (already deleted?).';

  @override
  String get ruleAlreadyVoided => 'Not found or already voided.';

  @override
  String get ruleReasonRequired =>
      'Please give a reason for a Correction / Other adjustment.';

  @override
  String get ruleDuplicateName => 'That name already exists.';

  @override
  String get ruleWrongPin => 'Wrong PIN.';

  @override
  String get rulePinTooShort => 'The PIN must be 4 to 8 digits.';

  @override
  String get saleTabNew => 'New sale';

  @override
  String get saleTabCount => 'Daily count';

  @override
  String get countTitle => 'Daily count';

  @override
  String get searchProduct => 'Search product';

  @override
  String get cart => 'Cart';

  @override
  String get cartEmpty => 'Tap a product to add it';

  @override
  String get total => 'Total';

  @override
  String get saveSale => 'Save sale';

  @override
  String get saleSaved => 'Sale saved';

  @override
  String stockLabel(Object n) {
    return 'Stock $n';
  }

  @override
  String get outOfStock => 'Out of stock';

  @override
  String countSummary(Object date, Object counted, Object total, int diffs) {
    String _temp0 = intl.Intl.pluralLogic(
      diffs,
      locale: localeName,
      other: '$diffs differences',
      one: '1 difference',
      zero: 'no differences',
    );
    return '$date · $counted of $total counted · $_temp0';
  }

  @override
  String get colProduct => 'PRODUCT';

  @override
  String get colExpected => 'EXPECTED';

  @override
  String get colPhysical => 'PHYSICAL';

  @override
  String get colDiff => 'DIFF';

  @override
  String get countingNow => 'COUNTING NOW';

  @override
  String get pickProduct => 'Select a product';

  @override
  String countFormula(Object opening, Object moves, Object expected) {
    return 'Opening $opening · Movements $moves = Expected $expected';
  }

  @override
  String get keyDel => 'Del';

  @override
  String get keyNext => 'Next';

  @override
  String get saveCount => 'Save count';

  @override
  String countSaved(Object saved, Object diffs) {
    return 'Count saved: $saved products, $diffs with a difference.';
  }

  @override
  String get countStale => 'Records changed after this count. Count again.';

  @override
  String get whTitle => 'WH (Warehouse)';

  @override
  String get whSubtitle => 'Stock coming in and going out to Sale';

  @override
  String get unitsInWh => 'UNITS IN WH';

  @override
  String get lowOrEmpty => 'LOW OR EMPTY IN WH';

  @override
  String get lastWhCount => 'LAST WH COUNT';

  @override
  String get never => 'Never';

  @override
  String get whTabStock => 'Stock';

  @override
  String get whTabPurchase => 'Purchases';

  @override
  String get whTabTransfer => 'Transfer to Sale';

  @override
  String get whTabCount => 'WH Count';

  @override
  String get statusOk => 'OK';

  @override
  String get statusLow => 'Low';

  @override
  String get statusEmpty => 'Empty';

  @override
  String get newPurchase => 'New purchase';

  @override
  String get stockGoesIntoWh => 'Stock goes into WH';

  @override
  String get supplier => 'Supplier';

  @override
  String get date => 'Date';

  @override
  String get note => 'Note';

  @override
  String get optional => 'optional';

  @override
  String get colQty => 'QTY';

  @override
  String get colUnitCost => 'UNIT COST';

  @override
  String get colLineTotal => 'LINE TOTAL';

  @override
  String lastCost(Object cost) {
    return 'Last cost $cost';
  }

  @override
  String get addProduct => '+ Add product';

  @override
  String get pickAProduct => 'Choose a product';

  @override
  String purchaseSummary(Object products, Object units) {
    return '$products products · $units units into WH';
  }

  @override
  String get savePurchase => 'Save purchase';

  @override
  String get cancel => 'Cancel';

  @override
  String get purchaseSaved => 'Purchase saved';

  @override
  String get transferTitle => 'Transfer WH → Sale';

  @override
  String get transferHint => 'Enter only the quantity Sale needs';

  @override
  String get summary => 'SUMMARY';

  @override
  String get totalUnits => 'TOTAL UNITS';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get noteHint => 'e.g. Evening top-up';

  @override
  String get moveToSale => 'Move to Sale';

  @override
  String get noWhStock => 'No WH stock';

  @override
  String whToSale(Object wh, Object sale) {
    return 'WH $wh → Sale $sale';
  }

  @override
  String transferSaved(Object units) {
    return 'Moved $units units to Sale';
  }

  @override
  String get whCountSubtitle => 'Count what is physically in the warehouse';

  @override
  String get categories => 'CATEGORIES';

  @override
  String get allCategories => 'All';

  @override
  String get quantity => 'Quantity';

  @override
  String get ok => 'OK';

  @override
  String get settingsSubtitle => 'Products, categories and app options';

  @override
  String get tabProducts => 'Products';

  @override
  String get tabCategories => 'Categories';

  @override
  String get tabSizes => 'Sizes';

  @override
  String get tabGeneral => 'General';

  @override
  String get newProduct => 'New product';

  @override
  String get editProduct => 'Edit product';

  @override
  String get productName => 'Product name';

  @override
  String get category => 'Category';

  @override
  String get size => 'Size';

  @override
  String get noSize => 'No size';

  @override
  String get sellPrice => 'Selling price (Ks)';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get save => 'Save';

  @override
  String get addCategoryBtn => '+ New category';

  @override
  String get categoryName => 'Category name';

  @override
  String get newCategory => 'New category';

  @override
  String get addSizeBtn => '+ New size';

  @override
  String get sizeName => 'Size name';

  @override
  String get newSize => 'New size';

  @override
  String get rename => 'Rename';

  @override
  String productsCount(Object n) {
    return '$n products';
  }

  @override
  String get addCategoryFirst => 'Add a category first (Categories tab).';

  @override
  String get language => 'Language';

  @override
  String get pinTitle => 'PIN lock';

  @override
  String get pinOffHint =>
      'No PIN is set. Anyone who picks up this device can open the app.';

  @override
  String get pinOnHint =>
      'The app asks for the PIN when it is opened and after it was in the background.';

  @override
  String get setPin => 'Set PIN';

  @override
  String get changePin => 'Change PIN';

  @override
  String get removePin => 'Remove PIN';

  @override
  String get currentPin => 'Current PIN';

  @override
  String get newPin => 'New PIN (4 to 8 digits)';

  @override
  String get repeatPin => 'Repeat new PIN';

  @override
  String get pinMismatch => 'The two PINs are different.';

  @override
  String get pinSaved => 'PIN saved';

  @override
  String get pinRemoved => 'PIN removed';

  @override
  String get lockNow => 'Lock now';

  @override
  String get enterPin => 'Enter PIN';

  @override
  String get unlock => 'Unlock';

  @override
  String get pinWarning =>
      'Keep your PIN safe. If it is forgotten, the app cannot be opened.';

  @override
  String get ruleNameRequired => 'Please enter a name.';

  @override
  String ruleStillInStock(Object product, Object have) {
    return '$product still has $have in stock. Bring it to 0 before hiding it.';
  }

  @override
  String ruleInUse(Object name) {
    return '$name is still used by active products. Hide or change those first.';
  }

  @override
  String get repTitle => 'Reports';

  @override
  String get repSubtitle => 'Sales, profit and stock over a period';

  @override
  String get repDaily => 'Daily';

  @override
  String get repPurchases => 'Purchases';

  @override
  String get repSales => 'Sales';

  @override
  String get repTransfers => 'Transfers';

  @override
  String get repStock => 'Stock';

  @override
  String get repFoc => 'FOC';

  @override
  String get repDamaged => 'Damaged / Lost';

  @override
  String get repProfit => 'Profit';

  @override
  String get repMonthly => 'Monthly';

  @override
  String get rangeThisMonth => 'This month';

  @override
  String get rangeLastMonth => 'Last month';

  @override
  String get rangeCustom => 'Custom range';

  @override
  String get colSales => 'Sales';

  @override
  String get colUnits => 'Units';

  @override
  String get colPurchases => 'Purchases';

  @override
  String get colRevenue => 'Sales';

  @override
  String get colCost => 'Cost';

  @override
  String get colProfit => 'Profit';

  @override
  String get colMargin => 'Margin';

  @override
  String get colLocation => 'Location';

  @override
  String get colKind => 'Kind';

  @override
  String get colDirection => 'Direction';

  @override
  String get colMonth => 'Month';

  @override
  String get colStockTotal => 'Total';

  @override
  String get colStockValue => 'Value';

  @override
  String get adjDamaged => 'Damaged';

  @override
  String get adjLost => 'Lost';

  @override
  String get adjFound => 'Found';

  @override
  String get adjCorrection => 'Correction';

  @override
  String get adjOther => 'Other';

  @override
  String get dirReceived => 'Received';

  @override
  String get dirGiven => 'Given';

  @override
  String get repSalesPerDay => 'Sales per day';

  @override
  String get repTopProducts => 'Top products';

  @override
  String get repNoData => 'Nothing to show for this period.';

  @override
  String get repStockNow =>
      'Stock right now, valued at the latest purchase cost. The date range does not apply.';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get exportPdf => 'Export PDF';

  @override
  String get printReport => 'Print';

  @override
  String savedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String exportFailed(String error) {
    return 'Could not export: $error';
  }

  @override
  String get pdfFontMissing =>
      'Burmese text needs a font file in assets/fonts (see README there); the PDF used a basic font.';

  @override
  String get delete => 'Delete';

  @override
  String deleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteConfirm => 'This cannot be undone.';

  @override
  String ruleHasHistory(String name) {
    return '$name has stock, sales or purchase history, so it cannot be deleted. Turn off Active to hide it instead.';
  }

  @override
  String ruleHasProducts(String name) {
    return '$name still has products (including hidden ones). Delete or move those products first.';
  }

  @override
  String get tabSuppliers => 'Suppliers';

  @override
  String get addSupplierBtn => '+ New supplier';

  @override
  String get supplierName => 'Supplier name';

  @override
  String get newSupplier => 'New supplier';

  @override
  String purchasesCount(int n) {
    return '$n purchases';
  }

  @override
  String get tabHistory => 'History';

  @override
  String get purchaseHistory => 'Purchase history';

  @override
  String get purchaseHistoryHint => 'Past purchases. Open one to void it.';

  @override
  String get noRecords => 'No records yet.';

  @override
  String saleNo(int id) {
    return 'Sale #$id';
  }

  @override
  String purchaseNo(int id) {
    return 'Purchase #$id';
  }

  @override
  String get voidedLabel => 'Voided';

  @override
  String get voidBtn => 'Void';

  @override
  String get close => 'Close';

  @override
  String get voidTitle => 'Void this record?';

  @override
  String get voidConfirm =>
      'The stock it changed is reversed. The record stays in history marked Voided, and you can delete it afterwards.';

  @override
  String get recordVoided => 'Record voided';

  @override
  String get recordDeleted => 'Record deleted';

  @override
  String get ruleNotVoided =>
      'Only a voided record can be deleted. Void it first.';

  @override
  String get homeTodaySales => 'TODAY\'S SALES';

  @override
  String get homeTodayProfit => 'TODAY\'S PROFIT';

  @override
  String get homeThisMonth => 'SALES THIS MONTH';

  @override
  String homeSalesCount(int n) {
    return '$n sales';
  }

  @override
  String homeYesterday(String amount) {
    return 'yesterday $amount';
  }

  @override
  String get homeLowTitle => 'Running low in WH';

  @override
  String get homeNothingLow => 'Nothing is running low.';

  @override
  String get homeRecentSales => 'Recent sales';

  @override
  String get homeCountDone => 'Sale stock has been counted today.';

  @override
  String get homeCountPending => 'Sale stock has not been counted today.';

  @override
  String itemsCount(int n) {
    return '$n items';
  }

  @override
  String get viewCart => 'View cart';

  @override
  String get backupTitle => 'Backup and restore';

  @override
  String get backupHint =>
      'Save a copy of all your data, or load a copy made on another device. Restoring replaces everything on this device, including the PIN.';

  @override
  String get backupNow => 'Back up now';

  @override
  String get restoreBtn => 'Restore';

  @override
  String backupSaved(String path) {
    return 'Backup saved: $path';
  }

  @override
  String backupFailed(String error) {
    return 'Backup failed: $error';
  }

  @override
  String get restoreTitle => 'Restore this backup?';

  @override
  String get restoreConfirm =>
      'All data on this device will be replaced by the backup. A safety copy of the current data is saved first.';

  @override
  String get restoreDone => 'Restore finished';

  @override
  String get restoreDoneBody =>
      'The data was restored. The app will close now. Open it again to continue.';

  @override
  String get closeApp => 'Close app';

  @override
  String get ruleBadBackup =>
      'This is not a valid FL Bar Inventory backup, or it comes from a newer version of the app.';

  @override
  String get modeBar => 'Bar';

  @override
  String get modeKitchen => 'Kitchen';

  @override
  String get tabKitchenItems => 'Kitchen items';

  @override
  String get kitchenSoon => 'This part comes in the next step.';

  @override
  String get kitchenWhSubtitle => 'Main warehouse for Kitchen, BBQ and Staff';

  @override
  String get kitchenPurchaseHint => 'Bought goods go into the kitchen main WH';

  @override
  String get itemNew => 'New item';

  @override
  String get itemEdit => 'Edit item';

  @override
  String get itemName => 'Item name';

  @override
  String get itemKindWet => 'Wet';

  @override
  String get itemKindDry => 'Dry';

  @override
  String get itemBuyUnit => 'Buying unit';

  @override
  String get itemUseUnit => 'Stock / use unit';

  @override
  String itemFactor(String buy, String use) {
    return '1 $buy equals how many $use?';
  }

  @override
  String get itemUnitHint => 'Pick or type a unit';

  @override
  String get addItemBtn => '+ Add item';

  @override
  String itemConversion(String buy, String use, String n) {
    return '1 $buy = $n $use';
  }

  @override
  String get kitchenItemsEmpty =>
      'No items yet. Add them in Main WH > Manage > Items.';

  @override
  String get pickAnItem => 'Choose an item';

  @override
  String get addItemLine => '+ Add item';

  @override
  String qtyIn(String unit) {
    return 'Quantity ($unit)';
  }

  @override
  String pricePer(String unit) {
    return 'Price per $unit (Ks)';
  }

  @override
  String intoStock(String qty, String unit) {
    return '= $qty $unit into WH';
  }

  @override
  String get stockValue => 'Stock value';

  @override
  String get itemsInStock => 'Items in stock';

  @override
  String get homePurchasesMonth => 'Purchases this month';

  @override
  String get homeRecentPurchases => 'Recent purchases';

  @override
  String get ruleUnitRequired => 'Enter both the buying unit and the use unit.';

  @override
  String get locKitchen => 'Kitchen';

  @override
  String get locBbq => 'BBQ';

  @override
  String get locStaff => 'Staff';

  @override
  String get kTransferTitle => 'Transfer WH → Kitchen / BBQ';

  @override
  String get kTransferHint => 'Enter only what the section needs';

  @override
  String kMoveTo(String loc) {
    return 'Move to $loc';
  }

  @override
  String kTransferSaved(int n, String loc) {
    return 'Moved $n items to $loc';
  }

  @override
  String get searchItem => 'Search item';

  @override
  String get tabTransfers => 'Transfers';

  @override
  String get kTransfersHint => 'Past moves. Tap one to edit or delete it.';

  @override
  String get tabMenu => 'Menu & recipes';

  @override
  String get addMenuBtn => '+ Add menu item';

  @override
  String get menuNew => 'New menu item';

  @override
  String get menuEdit => 'Edit menu item';

  @override
  String get menuName => 'Dish name';

  @override
  String get menuPrice => 'Selling price (Ks)';

  @override
  String get recipeTitle => 'Recipe (used by ONE serving)';

  @override
  String get recipeEmpty =>
      'No ingredients yet. Selling this dish will not use any stock.';

  @override
  String get recipeAdd => '+ Add ingredient';

  @override
  String recipeCost(String cost) {
    return 'Ingredient cost per serving: $cost Ks';
  }

  @override
  String recipeMargin(String margin) {
    return 'Margin per serving: $margin Ks';
  }

  @override
  String ingredientsCount(int n) {
    return '$n ingredients';
  }

  @override
  String servingsCount(int n) {
    return '$n servings';
  }

  @override
  String get menuEmpty =>
      'No dishes here yet. Add them in Manage > Menu & recipes.';

  @override
  String ruleInRecipe(String name) {
    return '$name is used in a recipe. Remove it from the recipe first.';
  }

  @override
  String get repKSales => 'Sales by dish';

  @override
  String get repKBalance => 'Section stock';

  @override
  String get colDish => 'Dish';

  @override
  String get colItem => 'Item';

  @override
  String get colReceived => 'Received';

  @override
  String get colUsed => 'Used';

  @override
  String get colRemaining => 'Remaining';

  @override
  String get navStaff => 'Staff';

  @override
  String get staffTabEmployees => 'Employees';

  @override
  String get staffTabAttendance => 'Attendance';

  @override
  String get staffTabSalary => 'Salary';

  @override
  String get staffTabFood => 'Staff food';

  @override
  String get addEmployeeBtn => '+ Add employee';

  @override
  String get empNew => 'New employee';

  @override
  String get empEdit => 'Edit employee';

  @override
  String get empName => 'Name';

  @override
  String get empPosition => 'Position';

  @override
  String get empPhone => 'Phone';

  @override
  String get empSalary => 'Monthly salary (Ks)';

  @override
  String get empNone => 'No employees yet. Add them in the Employees tab.';

  @override
  String get attPresent => 'Present';

  @override
  String get attLate => 'Late';

  @override
  String get attLeave => 'Leave';

  @override
  String get attAbsent => 'Absent';

  @override
  String get attDayView => 'Day';

  @override
  String get attMonthView => 'Month';

  @override
  String get salPaid => 'Paid';

  @override
  String get salNotPaid => 'Not paid yet';

  @override
  String get salPay => 'Pay';

  @override
  String get salBase => 'Base salary (Ks)';

  @override
  String get salBonus => 'Bonus (Ks)';

  @override
  String get salDeduction => 'Deduction (Ks)';

  @override
  String salNet(String net) {
    return 'Net: $net Ks';
  }

  @override
  String salPaidOn(String date) {
    return 'Paid on $date';
  }

  @override
  String salPayTitle(String name) {
    return 'Pay salary: $name';
  }

  @override
  String get salSaved => 'Salary recorded';

  @override
  String get salPaidHeader => 'Paid this month';

  @override
  String get salUnpaidHeader => 'Not paid yet';

  @override
  String get foodFromWh => 'From WH';

  @override
  String get foodExternal => 'Bought outside';

  @override
  String get foodIssueTitle => 'Staff food from Staff stock and shared items';

  @override
  String get foodExtTitle => 'Staff food bought outside';

  @override
  String get foodDesc => 'What was bought';

  @override
  String get foodAmount => 'Amount (Ks)';

  @override
  String get foodSaved => 'Staff food recorded';

  @override
  String get foodMonthWh => 'From WH';

  @override
  String get foodMonthExt => 'Bought outside';

  @override
  String get foodMonthTotal => 'Total this month';

  @override
  String get foodAddItem => '+ Add item';

  @override
  String get foodNoStock =>
      'Nothing to take. Transfer items from the Main WH to Staff first.';

  @override
  String foodAvail(String qty, String unit) {
    return 'Available: $qty $unit';
  }

  @override
  String get ruleSalaryExists =>
      'This month is already paid for this employee. Void that payment first.';

  @override
  String get repSPayroll => 'Salaries paid';

  @override
  String get repSFood => 'Staff food';

  @override
  String get colEmployee => 'Employee';

  @override
  String get colNet => 'Net paid';

  @override
  String get colSource => 'Source';

  @override
  String get bbqStockHint => 'What is in BBQ now';

  @override
  String get bbqReceivedHint =>
      'Moved in from the Kitchen main WH. Tap one to edit or delete it.';

  @override
  String get bbqNoStock =>
      'Nothing in BBQ yet. Transfer items from Kitchen > WH.';

  @override
  String get sampleTitle => 'Sample data';

  @override
  String get sampleBody =>
      'Fills Bar, Kitchen, BBQ and Staff with a few days of example records so you can see how everything works. Back up first: sample records are real records and can only be removed one by one (void, then delete) or by restoring a backup.';

  @override
  String get sampleBtn => 'Load sample data';

  @override
  String get sampleConfirm => 'Add sample records to this device?';

  @override
  String get sampleDone =>
      'Sample data added. Open Bar, Kitchen, BBQ and Staff from the main menu to look around.';

  @override
  String get sampleAlready =>
      'Sample data was not added: the Kitchen already has items.';

  @override
  String get modeJuice => 'Juice';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get juiceSoon => 'The Juice module is not built yet.';

  @override
  String get landingMenu => 'Main menu';

  @override
  String get whPickTitle => 'Which warehouse?';

  @override
  String get whBarLabel => 'Bar warehouse';

  @override
  String get whKitchenLabel => 'Kitchen main warehouse';

  @override
  String get navManage => 'Manage';

  @override
  String get manageTitle => 'Product management';

  @override
  String get manageSubtitle => 'Add, edit and remove products and setup';

  @override
  String get modeMainWh => 'Main WH';

  @override
  String get tabWhItems => 'Items';

  @override
  String deptStockHint(String dept) {
    return 'What is in $dept now';
  }

  @override
  String get deptReceivedHint =>
      'Moved in from the Main WH. Tap one to edit or delete it.';

  @override
  String deptNoStock(String dept) {
    return 'Nothing in $dept yet. Transfer items from the Main WH.';
  }

  @override
  String get itemShared => 'Shared by all';

  @override
  String get itemSharedHint =>
      'Used by every department (Kitchen, BBQ and Staff). Transfer it to each one from the Main WH.';

  @override
  String get menuPacking => 'Packing charge per serving (Ks)';

  @override
  String get menuPackingHint =>
      'Added as a service charge when the bill is Take away.';

  @override
  String get orderEatIn => 'Eat in';

  @override
  String get orderTakeAway => 'Take away';

  @override
  String get packingCharge => 'Packing (service charge)';

  @override
  String packingShort(String amount) {
    return 'Packing $amount Ks';
  }

  @override
  String transferSharedNote(int n) {
    return 'Shared items not listed here: $n. They are used straight from the Main WH and never transferred.';
  }

  @override
  String get editBtn => 'Edit';

  @override
  String editTitle(String name) {
    return 'Edit $name';
  }

  @override
  String get editQty => 'Quantity';

  @override
  String get editPrice => 'Price';

  @override
  String get editRemoveLine => 'Remove this line';

  @override
  String get editSaveChanges => 'Save changes';

  @override
  String get recordUpdated => 'Changes saved';

  @override
  String get deleteRecordConfirm =>
      'The record is removed and the stock goes back as if it never happened. This cannot be undone.';

  @override
  String get editDestination => 'Move to';

  @override
  String get editOrderType => 'Order type';

  @override
  String get locJuice => 'Juice';

  @override
  String get locPounded => 'Pounded';

  @override
  String get itemGroupJuice => 'Juice';

  @override
  String get itemGroupVegetable => 'Vegetable';

  @override
  String get landingWarehouses => 'Warehouse management';

  @override
  String get landingDepartments => 'Departments';

  @override
  String get landingMainWhSub => 'Central warehouse';

  @override
  String get landingBarSub => 'Independent bar WH';
}
