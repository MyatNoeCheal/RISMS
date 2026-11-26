import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_my.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('my')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FL Bar Inventory'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navWh.
  ///
  /// In en, this message translates to:
  /// **'WH'**
  String get navWh;

  /// No description provided for @navSale.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get navSale;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @locWh.
  ///
  /// In en, this message translates to:
  /// **'WH'**
  String get locWh;

  /// No description provided for @locSale.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get locSale;

  /// No description provided for @ruleInvalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity must be a whole number of 1 or more.'**
  String get ruleInvalidQuantity;

  /// No description provided for @ruleInvalidPrice.
  ///
  /// In en, this message translates to:
  /// **'Price must be 0 or more.'**
  String get ruleInvalidPrice;

  /// No description provided for @ruleNoItems.
  ///
  /// In en, this message translates to:
  /// **'Add at least one product.'**
  String get ruleNoItems;

  /// No description provided for @ruleProductNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found.'**
  String get ruleProductNotFound;

  /// No description provided for @ruleNotEnoughStock.
  ///
  /// In en, this message translates to:
  /// **'{product}: only {have} in {location} stock (you entered {wanted}).'**
  String ruleNotEnoughStock(
      Object product, Object have, Object location, Object wanted);

  /// No description provided for @ruleDayClosed.
  ///
  /// In en, this message translates to:
  /// **'{product}: already counted on {countDate}, so that date is closed. Use a later date.'**
  String ruleDayClosed(Object product, Object countDate);

  /// No description provided for @ruleWouldGoNegative.
  ///
  /// In en, this message translates to:
  /// **'{product}: only {have} in {location} stock, so undoing this would make stock negative.'**
  String ruleWouldGoNegative(Object product, Object have, Object location);

  /// No description provided for @ruleRecordNotFound.
  ///
  /// In en, this message translates to:
  /// **'Record not found (already deleted?).'**
  String get ruleRecordNotFound;

  /// No description provided for @ruleAlreadyVoided.
  ///
  /// In en, this message translates to:
  /// **'Not found or already voided.'**
  String get ruleAlreadyVoided;

  /// No description provided for @ruleReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please give a reason for a Correction / Other adjustment.'**
  String get ruleReasonRequired;

  /// No description provided for @ruleDuplicateName.
  ///
  /// In en, this message translates to:
  /// **'That name already exists.'**
  String get ruleDuplicateName;

  /// No description provided for @ruleWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN.'**
  String get ruleWrongPin;

  /// No description provided for @rulePinTooShort.
  ///
  /// In en, this message translates to:
  /// **'The PIN must be 4 to 8 digits.'**
  String get rulePinTooShort;

  /// No description provided for @saleTabNew.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get saleTabNew;

  /// No description provided for @saleTabCount.
  ///
  /// In en, this message translates to:
  /// **'Daily count'**
  String get saleTabCount;

  /// No description provided for @countTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily count'**
  String get countTitle;

  /// No description provided for @searchProduct.
  ///
  /// In en, this message translates to:
  /// **'Search product'**
  String get searchProduct;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @cartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap a product to add it'**
  String get cartEmpty;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @saveSale.
  ///
  /// In en, this message translates to:
  /// **'Save sale'**
  String get saveSale;

  /// No description provided for @saleSaved.
  ///
  /// In en, this message translates to:
  /// **'Sale saved'**
  String get saleSaved;

  /// No description provided for @stockLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock {n}'**
  String stockLabel(Object n);

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @countSummary.
  ///
  /// In en, this message translates to:
  /// **'{date} · {counted} of {total} counted · {diffs, plural, =0{no differences} =1{1 difference} other{{diffs} differences}}'**
  String countSummary(Object date, Object counted, Object total, int diffs);

  /// No description provided for @colProduct.
  ///
  /// In en, this message translates to:
  /// **'PRODUCT'**
  String get colProduct;

  /// No description provided for @colExpected.
  ///
  /// In en, this message translates to:
  /// **'EXPECTED'**
  String get colExpected;

  /// No description provided for @colPhysical.
  ///
  /// In en, this message translates to:
  /// **'PHYSICAL'**
  String get colPhysical;

  /// No description provided for @colDiff.
  ///
  /// In en, this message translates to:
  /// **'DIFF'**
  String get colDiff;

  /// No description provided for @countingNow.
  ///
  /// In en, this message translates to:
  /// **'COUNTING NOW'**
  String get countingNow;

  /// No description provided for @pickProduct.
  ///
  /// In en, this message translates to:
  /// **'Select a product'**
  String get pickProduct;

  /// No description provided for @countFormula.
  ///
  /// In en, this message translates to:
  /// **'Opening {opening} · Movements {moves} = Expected {expected}'**
  String countFormula(Object opening, Object moves, Object expected);

  /// No description provided for @keyDel.
  ///
  /// In en, this message translates to:
  /// **'Del'**
  String get keyDel;

  /// No description provided for @keyNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get keyNext;

  /// No description provided for @saveCount.
  ///
  /// In en, this message translates to:
  /// **'Save count'**
  String get saveCount;

  /// No description provided for @countSaved.
  ///
  /// In en, this message translates to:
  /// **'Count saved: {saved} products, {diffs} with a difference.'**
  String countSaved(Object saved, Object diffs);

  /// No description provided for @countStale.
  ///
  /// In en, this message translates to:
  /// **'Records changed after this count. Count again.'**
  String get countStale;

  /// No description provided for @whTitle.
  ///
  /// In en, this message translates to:
  /// **'WH (Warehouse)'**
  String get whTitle;

  /// No description provided for @whSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stock coming in and going out to Sale'**
  String get whSubtitle;

  /// No description provided for @unitsInWh.
  ///
  /// In en, this message translates to:
  /// **'UNITS IN WH'**
  String get unitsInWh;

  /// No description provided for @lowOrEmpty.
  ///
  /// In en, this message translates to:
  /// **'LOW OR EMPTY IN WH'**
  String get lowOrEmpty;

  /// No description provided for @lastWhCount.
  ///
  /// In en, this message translates to:
  /// **'LAST WH COUNT'**
  String get lastWhCount;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @whTabStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get whTabStock;

  /// No description provided for @whTabPurchase.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get whTabPurchase;

  /// No description provided for @whTabTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer to Sale'**
  String get whTabTransfer;

  /// No description provided for @whTabCount.
  ///
  /// In en, this message translates to:
  /// **'WH Count'**
  String get whTabCount;

  /// No description provided for @statusOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get statusOk;

  /// No description provided for @statusLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get statusLow;

  /// No description provided for @statusEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get statusEmpty;

  /// No description provided for @newPurchase.
  ///
  /// In en, this message translates to:
  /// **'New purchase'**
  String get newPurchase;

  /// No description provided for @stockGoesIntoWh.
  ///
  /// In en, this message translates to:
  /// **'Stock goes into WH'**
  String get stockGoesIntoWh;

  /// No description provided for @supplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplier;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get optional;

  /// No description provided for @colQty.
  ///
  /// In en, this message translates to:
  /// **'QTY'**
  String get colQty;

  /// No description provided for @colUnitCost.
  ///
  /// In en, this message translates to:
  /// **'UNIT COST'**
  String get colUnitCost;

  /// No description provided for @colLineTotal.
  ///
  /// In en, this message translates to:
  /// **'LINE TOTAL'**
  String get colLineTotal;

  /// No description provided for @lastCost.
  ///
  /// In en, this message translates to:
  /// **'Last cost {cost}'**
  String lastCost(Object cost);

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'+ Add product'**
  String get addProduct;

  /// No description provided for @pickAProduct.
  ///
  /// In en, this message translates to:
  /// **'Choose a product'**
  String get pickAProduct;

  /// No description provided for @purchaseSummary.
  ///
  /// In en, this message translates to:
  /// **'{products} products · {units} units into WH'**
  String purchaseSummary(Object products, Object units);

  /// No description provided for @savePurchase.
  ///
  /// In en, this message translates to:
  /// **'Save purchase'**
  String get savePurchase;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @purchaseSaved.
  ///
  /// In en, this message translates to:
  /// **'Purchase saved'**
  String get purchaseSaved;

  /// No description provided for @transferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer WH → Sale'**
  String get transferTitle;

  /// No description provided for @transferHint.
  ///
  /// In en, this message translates to:
  /// **'Enter only the quantity Sale needs'**
  String get transferHint;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'SUMMARY'**
  String get summary;

  /// No description provided for @totalUnits.
  ///
  /// In en, this message translates to:
  /// **'TOTAL UNITS'**
  String get totalUnits;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Evening top-up'**
  String get noteHint;

  /// No description provided for @moveToSale.
  ///
  /// In en, this message translates to:
  /// **'Move to Sale'**
  String get moveToSale;

  /// No description provided for @noWhStock.
  ///
  /// In en, this message translates to:
  /// **'No WH stock'**
  String get noWhStock;

  /// No description provided for @whToSale.
  ///
  /// In en, this message translates to:
  /// **'WH {wh} → Sale {sale}'**
  String whToSale(Object wh, Object sale);

  /// No description provided for @transferSaved.
  ///
  /// In en, this message translates to:
  /// **'Moved {units} units to Sale'**
  String transferSaved(Object units);

  /// No description provided for @whCountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Count what is physically in the warehouse'**
  String get whCountSubtitle;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'CATEGORIES'**
  String get categories;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategories;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Products, categories and app options'**
  String get settingsSubtitle;

  /// No description provided for @tabProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get tabProducts;

  /// No description provided for @tabCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get tabCategories;

  /// No description provided for @tabSizes.
  ///
  /// In en, this message translates to:
  /// **'Sizes'**
  String get tabSizes;

  /// No description provided for @tabGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get tabGeneral;

  /// No description provided for @newProduct.
  ///
  /// In en, this message translates to:
  /// **'New product'**
  String get newProduct;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProduct;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productName;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @noSize.
  ///
  /// In en, this message translates to:
  /// **'No size'**
  String get noSize;

  /// No description provided for @sellPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price (Ks)'**
  String get sellPrice;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @addCategoryBtn.
  ///
  /// In en, this message translates to:
  /// **'+ New category'**
  String get addCategoryBtn;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoryName;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @addSizeBtn.
  ///
  /// In en, this message translates to:
  /// **'+ New size'**
  String get addSizeBtn;

  /// No description provided for @sizeName.
  ///
  /// In en, this message translates to:
  /// **'Size name'**
  String get sizeName;

  /// No description provided for @newSize.
  ///
  /// In en, this message translates to:
  /// **'New size'**
  String get newSize;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @productsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} products'**
  String productsCount(Object n);

  /// No description provided for @addCategoryFirst.
  ///
  /// In en, this message translates to:
  /// **'Add a category first (Categories tab).'**
  String get addCategoryFirst;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @pinTitle.
  ///
  /// In en, this message translates to:
  /// **'PIN lock'**
  String get pinTitle;

  /// No description provided for @pinOffHint.
  ///
  /// In en, this message translates to:
  /// **'No PIN is set. Anyone who picks up this device can open the app.'**
  String get pinOffHint;

  /// No description provided for @pinOnHint.
  ///
  /// In en, this message translates to:
  /// **'The app asks for the PIN when it is opened and after it was in the background.'**
  String get pinOnHint;

  /// No description provided for @setPin.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get setPin;

  /// No description provided for @changePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get changePin;

  /// No description provided for @removePin.
  ///
  /// In en, this message translates to:
  /// **'Remove PIN'**
  String get removePin;

  /// No description provided for @currentPin.
  ///
  /// In en, this message translates to:
  /// **'Current PIN'**
  String get currentPin;

  /// No description provided for @newPin.
  ///
  /// In en, this message translates to:
  /// **'New PIN (4 to 8 digits)'**
  String get newPin;

  /// No description provided for @repeatPin.
  ///
  /// In en, this message translates to:
  /// **'Repeat new PIN'**
  String get repeatPin;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two PINs are different.'**
  String get pinMismatch;

  /// No description provided for @pinSaved.
  ///
  /// In en, this message translates to:
  /// **'PIN saved'**
  String get pinSaved;

  /// No description provided for @pinRemoved.
  ///
  /// In en, this message translates to:
  /// **'PIN removed'**
  String get pinRemoved;

  /// No description provided for @lockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get lockNow;

  /// No description provided for @enterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN'**
  String get enterPin;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @pinWarning.
  ///
  /// In en, this message translates to:
  /// **'Keep your PIN safe. If it is forgotten, the app cannot be opened.'**
  String get pinWarning;

  /// No description provided for @ruleNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name.'**
  String get ruleNameRequired;

  /// No description provided for @ruleStillInStock.
  ///
  /// In en, this message translates to:
  /// **'{product} still has {have} in stock. Bring it to 0 before hiding it.'**
  String ruleStillInStock(Object product, Object have);

  /// No description provided for @ruleInUse.
  ///
  /// In en, this message translates to:
  /// **'{name} is still used by active products. Hide or change those first.'**
  String ruleInUse(Object name);

  /// No description provided for @repTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get repTitle;

  /// No description provided for @repSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sales, profit and stock over a period'**
  String get repSubtitle;

  /// No description provided for @repDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get repDaily;

  /// No description provided for @repPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get repPurchases;

  /// No description provided for @repSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get repSales;

  /// No description provided for @repTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get repTransfers;

  /// No description provided for @repStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get repStock;

  /// No description provided for @repFoc.
  ///
  /// In en, this message translates to:
  /// **'FOC'**
  String get repFoc;

  /// No description provided for @repDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged / Lost'**
  String get repDamaged;

  /// No description provided for @repProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get repProfit;

  /// No description provided for @repMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get repMonthly;

  /// No description provided for @rangeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get rangeThisMonth;

  /// No description provided for @rangeLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get rangeLastMonth;

  /// No description provided for @rangeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get rangeCustom;

  /// No description provided for @colSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get colSales;

  /// No description provided for @colUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get colUnits;

  /// No description provided for @colPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get colPurchases;

  /// No description provided for @colRevenue.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get colRevenue;

  /// No description provided for @colCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get colCost;

  /// No description provided for @colProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get colProfit;

  /// No description provided for @colMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get colMargin;

  /// No description provided for @colLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get colLocation;

  /// No description provided for @colKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get colKind;

  /// No description provided for @colDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get colDirection;

  /// No description provided for @colMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get colMonth;

  /// No description provided for @colStockTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get colStockTotal;

  /// No description provided for @colStockValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get colStockValue;

  /// No description provided for @adjDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get adjDamaged;

  /// No description provided for @adjLost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get adjLost;

  /// No description provided for @adjFound.
  ///
  /// In en, this message translates to:
  /// **'Found'**
  String get adjFound;

  /// No description provided for @adjCorrection.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get adjCorrection;

  /// No description provided for @adjOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get adjOther;

  /// No description provided for @dirReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get dirReceived;

  /// No description provided for @dirGiven.
  ///
  /// In en, this message translates to:
  /// **'Given'**
  String get dirGiven;

  /// No description provided for @repSalesPerDay.
  ///
  /// In en, this message translates to:
  /// **'Sales per day'**
  String get repSalesPerDay;

  /// No description provided for @repTopProducts.
  ///
  /// In en, this message translates to:
  /// **'Top products'**
  String get repTopProducts;

  /// No description provided for @repNoData.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show for this period.'**
  String get repNoData;

  /// No description provided for @repStockNow.
  ///
  /// In en, this message translates to:
  /// **'Stock right now, valued at the latest purchase cost. The date range does not apply.'**
  String get repStockNow;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdf;

  /// No description provided for @printReport.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printReport;

  /// No description provided for @savedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String savedTo(String path);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export: {error}'**
  String exportFailed(String error);

  /// No description provided for @pdfFontMissing.
  ///
  /// In en, this message translates to:
  /// **'Burmese text needs a font file in assets/fonts (see README there); the PDF used a basic font.'**
  String get pdfFontMissing;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteTitle(String name);

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteConfirm;

  /// No description provided for @ruleHasHistory.
  ///
  /// In en, this message translates to:
  /// **'{name} has stock, sales or purchase history, so it cannot be deleted. Turn off Active to hide it instead.'**
  String ruleHasHistory(String name);

  /// No description provided for @ruleHasProducts.
  ///
  /// In en, this message translates to:
  /// **'{name} still has products (including hidden ones). Delete or move those products first.'**
  String ruleHasProducts(String name);

  /// No description provided for @tabSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get tabSuppliers;

  /// No description provided for @addSupplierBtn.
  ///
  /// In en, this message translates to:
  /// **'+ New supplier'**
  String get addSupplierBtn;

  /// No description provided for @supplierName.
  ///
  /// In en, this message translates to:
  /// **'Supplier name'**
  String get supplierName;

  /// No description provided for @newSupplier.
  ///
  /// In en, this message translates to:
  /// **'New supplier'**
  String get newSupplier;

  /// No description provided for @purchasesCount.
  ///
  /// In en, this message translates to:
  /// **'{n} purchases'**
  String purchasesCount(int n);

  /// No description provided for @tabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get tabHistory;

  /// No description provided for @purchaseHistory.
  ///
  /// In en, this message translates to:
  /// **'Purchase history'**
  String get purchaseHistory;

  /// No description provided for @purchaseHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Past purchases. Open one to void it.'**
  String get purchaseHistoryHint;

  /// No description provided for @noRecords.
  ///
  /// In en, this message translates to:
  /// **'No records yet.'**
  String get noRecords;

  /// No description provided for @saleNo.
  ///
  /// In en, this message translates to:
  /// **'Sale #{id}'**
  String saleNo(int id);

  /// No description provided for @purchaseNo.
  ///
  /// In en, this message translates to:
  /// **'Purchase #{id}'**
  String purchaseNo(int id);

  /// No description provided for @voidedLabel.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get voidedLabel;

  /// No description provided for @voidBtn.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get voidBtn;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @voidTitle.
  ///
  /// In en, this message translates to:
  /// **'Void this record?'**
  String get voidTitle;

  /// No description provided for @voidConfirm.
  ///
  /// In en, this message translates to:
  /// **'The stock it changed is reversed. The record stays in history marked Voided, and you can delete it afterwards.'**
  String get voidConfirm;

  /// No description provided for @recordVoided.
  ///
  /// In en, this message translates to:
  /// **'Record voided'**
  String get recordVoided;

  /// No description provided for @recordDeleted.
  ///
  /// In en, this message translates to:
  /// **'Record deleted'**
  String get recordDeleted;

  /// No description provided for @ruleNotVoided.
  ///
  /// In en, this message translates to:
  /// **'Only a voided record can be deleted. Void it first.'**
  String get ruleNotVoided;

  /// No description provided for @homeTodaySales.
  ///
  /// In en, this message translates to:
  /// **'TODAY\'S SALES'**
  String get homeTodaySales;

  /// No description provided for @homeTodayProfit.
  ///
  /// In en, this message translates to:
  /// **'TODAY\'S PROFIT'**
  String get homeTodayProfit;

  /// No description provided for @homeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'SALES THIS MONTH'**
  String get homeThisMonth;

  /// No description provided for @homeSalesCount.
  ///
  /// In en, this message translates to:
  /// **'{n} sales'**
  String homeSalesCount(int n);

  /// No description provided for @homeYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday {amount}'**
  String homeYesterday(String amount);

  /// No description provided for @homeLowTitle.
  ///
  /// In en, this message translates to:
  /// **'Running low in WH'**
  String get homeLowTitle;

  /// No description provided for @homeNothingLow.
  ///
  /// In en, this message translates to:
  /// **'Nothing is running low.'**
  String get homeNothingLow;

  /// No description provided for @homeRecentSales.
  ///
  /// In en, this message translates to:
  /// **'Recent sales'**
  String get homeRecentSales;

  /// No description provided for @homeCountDone.
  ///
  /// In en, this message translates to:
  /// **'Sale stock has been counted today.'**
  String get homeCountDone;

  /// No description provided for @homeCountPending.
  ///
  /// In en, this message translates to:
  /// **'Sale stock has not been counted today.'**
  String get homeCountPending;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} items'**
  String itemsCount(int n);

  /// No description provided for @viewCart.
  ///
  /// In en, this message translates to:
  /// **'View cart'**
  String get viewCart;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupTitle;

  /// No description provided for @backupHint.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of all your data, or load a copy made on another device. Restoring replaces everything on this device, including the PIN.'**
  String get backupHint;

  /// No description provided for @backupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// No description provided for @restoreBtn.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreBtn;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved: {path}'**
  String backupSaved(String path);

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed: {error}'**
  String backupFailed(String error);

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreTitle;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'All data on this device will be replaced by the backup. A safety copy of the current data is saved first.'**
  String get restoreConfirm;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Restore finished'**
  String get restoreDone;

  /// No description provided for @restoreDoneBody.
  ///
  /// In en, this message translates to:
  /// **'The data was restored. The app will close now. Open it again to continue.'**
  String get restoreDoneBody;

  /// No description provided for @closeApp.
  ///
  /// In en, this message translates to:
  /// **'Close app'**
  String get closeApp;

  /// No description provided for @ruleBadBackup.
  ///
  /// In en, this message translates to:
  /// **'This is not a valid FL Bar Inventory backup, or it comes from a newer version of the app.'**
  String get ruleBadBackup;

  /// No description provided for @modeBar.
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get modeBar;

  /// No description provided for @modeKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get modeKitchen;

  /// No description provided for @tabKitchenItems.
  ///
  /// In en, this message translates to:
  /// **'Kitchen items'**
  String get tabKitchenItems;

  /// No description provided for @kitchenSoon.
  ///
  /// In en, this message translates to:
  /// **'This part comes in the next step.'**
  String get kitchenSoon;

  /// No description provided for @kitchenWhSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Main warehouse for Kitchen, BBQ and Staff'**
  String get kitchenWhSubtitle;

  /// No description provided for @kitchenPurchaseHint.
  ///
  /// In en, this message translates to:
  /// **'Bought goods go into the kitchen main WH'**
  String get kitchenPurchaseHint;

  /// No description provided for @itemNew.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get itemNew;

  /// No description provided for @itemEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get itemEdit;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemName;

  /// No description provided for @itemKindWet.
  ///
  /// In en, this message translates to:
  /// **'Wet'**
  String get itemKindWet;

  /// No description provided for @itemKindDry.
  ///
  /// In en, this message translates to:
  /// **'Dry'**
  String get itemKindDry;

  /// No description provided for @itemBuyUnit.
  ///
  /// In en, this message translates to:
  /// **'Buying unit'**
  String get itemBuyUnit;

  /// No description provided for @itemUseUnit.
  ///
  /// In en, this message translates to:
  /// **'Stock / use unit'**
  String get itemUseUnit;

  /// No description provided for @itemFactor.
  ///
  /// In en, this message translates to:
  /// **'1 {buy} equals how many {use}?'**
  String itemFactor(String buy, String use);

  /// No description provided for @itemUnitHint.
  ///
  /// In en, this message translates to:
  /// **'Pick or type a unit'**
  String get itemUnitHint;

  /// No description provided for @addItemBtn.
  ///
  /// In en, this message translates to:
  /// **'+ Add item'**
  String get addItemBtn;

  /// No description provided for @itemConversion.
  ///
  /// In en, this message translates to:
  /// **'1 {buy} = {n} {use}'**
  String itemConversion(String buy, String use, String n);

  /// No description provided for @kitchenItemsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items yet. Add them in Main WH > Manage > Items.'**
  String get kitchenItemsEmpty;

  /// No description provided for @pickAnItem.
  ///
  /// In en, this message translates to:
  /// **'Choose an item'**
  String get pickAnItem;

  /// No description provided for @addItemLine.
  ///
  /// In en, this message translates to:
  /// **'+ Add item'**
  String get addItemLine;

  /// No description provided for @qtyIn.
  ///
  /// In en, this message translates to:
  /// **'Quantity ({unit})'**
  String qtyIn(String unit);

  /// No description provided for @pricePer.
  ///
  /// In en, this message translates to:
  /// **'Price per {unit} (Ks)'**
  String pricePer(String unit);

  /// No description provided for @intoStock.
  ///
  /// In en, this message translates to:
  /// **'= {qty} {unit} into WH'**
  String intoStock(String qty, String unit);

  /// No description provided for @stockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock value'**
  String get stockValue;

  /// No description provided for @itemsInStock.
  ///
  /// In en, this message translates to:
  /// **'Items in stock'**
  String get itemsInStock;

  /// No description provided for @homePurchasesMonth.
  ///
  /// In en, this message translates to:
  /// **'Purchases this month'**
  String get homePurchasesMonth;

  /// No description provided for @homeRecentPurchases.
  ///
  /// In en, this message translates to:
  /// **'Recent purchases'**
  String get homeRecentPurchases;

  /// No description provided for @ruleUnitRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter both the buying unit and the use unit.'**
  String get ruleUnitRequired;

  /// No description provided for @locKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get locKitchen;

  /// No description provided for @locBbq.
  ///
  /// In en, this message translates to:
  /// **'BBQ'**
  String get locBbq;

  /// No description provided for @locStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get locStaff;

  /// No description provided for @kTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer WH → Kitchen / BBQ'**
  String get kTransferTitle;

  /// No description provided for @kTransferHint.
  ///
  /// In en, this message translates to:
  /// **'Enter only what the section needs'**
  String get kTransferHint;

  /// No description provided for @kMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {loc}'**
  String kMoveTo(String loc);

  /// No description provided for @kTransferSaved.
  ///
  /// In en, this message translates to:
  /// **'Moved {n} items to {loc}'**
  String kTransferSaved(int n, String loc);

  /// No description provided for @searchItem.
  ///
  /// In en, this message translates to:
  /// **'Search item'**
  String get searchItem;

  /// No description provided for @tabTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get tabTransfers;

  /// No description provided for @kTransfersHint.
  ///
  /// In en, this message translates to:
  /// **'Past moves. Tap one to edit or delete it.'**
  String get kTransfersHint;

  /// No description provided for @tabMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu & recipes'**
  String get tabMenu;

  /// No description provided for @addMenuBtn.
  ///
  /// In en, this message translates to:
  /// **'+ Add menu item'**
  String get addMenuBtn;

  /// No description provided for @menuNew.
  ///
  /// In en, this message translates to:
  /// **'New menu item'**
  String get menuNew;

  /// No description provided for @menuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit menu item'**
  String get menuEdit;

  /// No description provided for @menuName.
  ///
  /// In en, this message translates to:
  /// **'Dish name'**
  String get menuName;

  /// No description provided for @menuPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price (Ks)'**
  String get menuPrice;

  /// No description provided for @recipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Recipe (used by ONE serving)'**
  String get recipeTitle;

  /// No description provided for @recipeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No ingredients yet. Selling this dish will not use any stock.'**
  String get recipeEmpty;

  /// No description provided for @recipeAdd.
  ///
  /// In en, this message translates to:
  /// **'+ Add ingredient'**
  String get recipeAdd;

  /// No description provided for @recipeCost.
  ///
  /// In en, this message translates to:
  /// **'Ingredient cost per serving: {cost} Ks'**
  String recipeCost(String cost);

  /// No description provided for @recipeMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin per serving: {margin} Ks'**
  String recipeMargin(String margin);

  /// No description provided for @ingredientsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} ingredients'**
  String ingredientsCount(int n);

  /// No description provided for @servingsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} servings'**
  String servingsCount(int n);

  /// No description provided for @menuEmpty.
  ///
  /// In en, this message translates to:
  /// **'No dishes here yet. Add them in Manage > Menu & recipes.'**
  String get menuEmpty;

  /// No description provided for @ruleInRecipe.
  ///
  /// In en, this message translates to:
  /// **'{name} is used in a recipe. Remove it from the recipe first.'**
  String ruleInRecipe(String name);

  /// No description provided for @repKSales.
  ///
  /// In en, this message translates to:
  /// **'Sales by dish'**
  String get repKSales;

  /// No description provided for @repKBalance.
  ///
  /// In en, this message translates to:
  /// **'Section stock'**
  String get repKBalance;

  /// No description provided for @colDish.
  ///
  /// In en, this message translates to:
  /// **'Dish'**
  String get colDish;

  /// No description provided for @colItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get colItem;

  /// No description provided for @colReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get colReceived;

  /// No description provided for @colUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get colUsed;

  /// No description provided for @colRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get colRemaining;

  /// No description provided for @navStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get navStaff;

  /// No description provided for @staffTabEmployees.
  ///
  /// In en, this message translates to:
  /// **'Employees'**
  String get staffTabEmployees;

  /// No description provided for @staffTabAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get staffTabAttendance;

  /// No description provided for @staffTabSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get staffTabSalary;

  /// No description provided for @staffTabFood.
  ///
  /// In en, this message translates to:
  /// **'Staff food'**
  String get staffTabFood;

  /// No description provided for @addEmployeeBtn.
  ///
  /// In en, this message translates to:
  /// **'+ Add employee'**
  String get addEmployeeBtn;

  /// No description provided for @empNew.
  ///
  /// In en, this message translates to:
  /// **'New employee'**
  String get empNew;

  /// No description provided for @empEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit employee'**
  String get empEdit;

  /// No description provided for @empName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get empName;

  /// No description provided for @empPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get empPosition;

  /// No description provided for @empPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get empPhone;

  /// No description provided for @empSalary.
  ///
  /// In en, this message translates to:
  /// **'Monthly salary (Ks)'**
  String get empSalary;

  /// No description provided for @empNone.
  ///
  /// In en, this message translates to:
  /// **'No employees yet. Add them in the Employees tab.'**
  String get empNone;

  /// No description provided for @attPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get attPresent;

  /// No description provided for @attLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get attLate;

  /// No description provided for @attLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get attLeave;

  /// No description provided for @attAbsent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get attAbsent;

  /// No description provided for @attDayView.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get attDayView;

  /// No description provided for @attMonthView.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get attMonthView;

  /// No description provided for @salPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get salPaid;

  /// No description provided for @salNotPaid.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet'**
  String get salNotPaid;

  /// No description provided for @salPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get salPay;

  /// No description provided for @salBase.
  ///
  /// In en, this message translates to:
  /// **'Base salary (Ks)'**
  String get salBase;

  /// No description provided for @salBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus (Ks)'**
  String get salBonus;

  /// No description provided for @salDeduction.
  ///
  /// In en, this message translates to:
  /// **'Deduction (Ks)'**
  String get salDeduction;

  /// No description provided for @salNet.
  ///
  /// In en, this message translates to:
  /// **'Net: {net} Ks'**
  String salNet(String net);

  /// No description provided for @salPaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on {date}'**
  String salPaidOn(String date);

  /// No description provided for @salPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay salary: {name}'**
  String salPayTitle(String name);

  /// No description provided for @salSaved.
  ///
  /// In en, this message translates to:
  /// **'Salary recorded'**
  String get salSaved;

  /// No description provided for @salPaidHeader.
  ///
  /// In en, this message translates to:
  /// **'Paid this month'**
  String get salPaidHeader;

  /// No description provided for @salUnpaidHeader.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet'**
  String get salUnpaidHeader;

  /// No description provided for @foodFromWh.
  ///
  /// In en, this message translates to:
  /// **'From WH'**
  String get foodFromWh;

  /// No description provided for @foodExternal.
  ///
  /// In en, this message translates to:
  /// **'Bought outside'**
  String get foodExternal;

  /// No description provided for @foodIssueTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff food from Staff stock and shared items'**
  String get foodIssueTitle;

  /// No description provided for @foodExtTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff food bought outside'**
  String get foodExtTitle;

  /// No description provided for @foodDesc.
  ///
  /// In en, this message translates to:
  /// **'What was bought'**
  String get foodDesc;

  /// No description provided for @foodAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (Ks)'**
  String get foodAmount;

  /// No description provided for @foodSaved.
  ///
  /// In en, this message translates to:
  /// **'Staff food recorded'**
  String get foodSaved;

  /// No description provided for @foodMonthWh.
  ///
  /// In en, this message translates to:
  /// **'From WH'**
  String get foodMonthWh;

  /// No description provided for @foodMonthExt.
  ///
  /// In en, this message translates to:
  /// **'Bought outside'**
  String get foodMonthExt;

  /// No description provided for @foodMonthTotal.
  ///
  /// In en, this message translates to:
  /// **'Total this month'**
  String get foodMonthTotal;

  /// No description provided for @foodAddItem.
  ///
  /// In en, this message translates to:
  /// **'+ Add item'**
  String get foodAddItem;

  /// No description provided for @foodNoStock.
  ///
  /// In en, this message translates to:
  /// **'Nothing to take. Transfer items from the Main WH to Staff first.'**
  String get foodNoStock;

  /// No description provided for @foodAvail.
  ///
  /// In en, this message translates to:
  /// **'Available: {qty} {unit}'**
  String foodAvail(String qty, String unit);

  /// No description provided for @ruleSalaryExists.
  ///
  /// In en, this message translates to:
  /// **'This month is already paid for this employee. Void that payment first.'**
  String get ruleSalaryExists;

  /// No description provided for @repSPayroll.
  ///
  /// In en, this message translates to:
  /// **'Salaries paid'**
  String get repSPayroll;

  /// No description provided for @repSFood.
  ///
  /// In en, this message translates to:
  /// **'Staff food'**
  String get repSFood;

  /// No description provided for @colEmployee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get colEmployee;

  /// No description provided for @colNet.
  ///
  /// In en, this message translates to:
  /// **'Net paid'**
  String get colNet;

  /// No description provided for @colSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get colSource;

  /// No description provided for @bbqStockHint.
  ///
  /// In en, this message translates to:
  /// **'What is in BBQ now'**
  String get bbqStockHint;

  /// No description provided for @bbqReceivedHint.
  ///
  /// In en, this message translates to:
  /// **'Moved in from the Kitchen main WH. Tap one to edit or delete it.'**
  String get bbqReceivedHint;

  /// No description provided for @bbqNoStock.
  ///
  /// In en, this message translates to:
  /// **'Nothing in BBQ yet. Transfer items from Kitchen > WH.'**
  String get bbqNoStock;

  /// No description provided for @sampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get sampleTitle;

  /// No description provided for @sampleBody.
  ///
  /// In en, this message translates to:
  /// **'Fills Bar, Kitchen, BBQ and Staff with a few days of example records so you can see how everything works. Back up first: sample records are real records and can only be removed one by one (void, then delete) or by restoring a backup.'**
  String get sampleBody;

  /// No description provided for @sampleBtn.
  ///
  /// In en, this message translates to:
  /// **'Load sample data'**
  String get sampleBtn;

  /// No description provided for @sampleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add sample records to this device?'**
  String get sampleConfirm;

  /// No description provided for @sampleDone.
  ///
  /// In en, this message translates to:
  /// **'Sample data added. Open Bar, Kitchen, BBQ and Staff from the main menu to look around.'**
  String get sampleDone;

  /// No description provided for @sampleAlready.
  ///
  /// In en, this message translates to:
  /// **'Sample data was not added: the Kitchen already has items.'**
  String get sampleAlready;

  /// No description provided for @modeJuice.
  ///
  /// In en, this message translates to:
  /// **'Juice'**
  String get modeJuice;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @juiceSoon.
  ///
  /// In en, this message translates to:
  /// **'The Juice module is not built yet.'**
  String get juiceSoon;

  /// No description provided for @landingMenu.
  ///
  /// In en, this message translates to:
  /// **'Main menu'**
  String get landingMenu;

  /// No description provided for @whPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Which warehouse?'**
  String get whPickTitle;

  /// No description provided for @whBarLabel.
  ///
  /// In en, this message translates to:
  /// **'Bar warehouse'**
  String get whBarLabel;

  /// No description provided for @whKitchenLabel.
  ///
  /// In en, this message translates to:
  /// **'Kitchen main warehouse'**
  String get whKitchenLabel;

  /// No description provided for @navManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get navManage;

  /// No description provided for @manageTitle.
  ///
  /// In en, this message translates to:
  /// **'Product management'**
  String get manageTitle;

  /// No description provided for @manageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add, edit and remove products and setup'**
  String get manageSubtitle;

  /// No description provided for @modeMainWh.
  ///
  /// In en, this message translates to:
  /// **'Main WH'**
  String get modeMainWh;

  /// No description provided for @tabWhItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get tabWhItems;

  /// No description provided for @deptStockHint.
  ///
  /// In en, this message translates to:
  /// **'What is in {dept} now'**
  String deptStockHint(String dept);

  /// No description provided for @deptReceivedHint.
  ///
  /// In en, this message translates to:
  /// **'Moved in from the Main WH. Tap one to edit or delete it.'**
  String get deptReceivedHint;

  /// No description provided for @deptNoStock.
  ///
  /// In en, this message translates to:
  /// **'Nothing in {dept} yet. Transfer items from the Main WH.'**
  String deptNoStock(String dept);

  /// No description provided for @itemShared.
  ///
  /// In en, this message translates to:
  /// **'Shared by all'**
  String get itemShared;

  /// No description provided for @itemSharedHint.
  ///
  /// In en, this message translates to:
  /// **'Used by every department (Kitchen, BBQ and Staff). Transfer it to each one from the Main WH.'**
  String get itemSharedHint;

  /// No description provided for @menuPacking.
  ///
  /// In en, this message translates to:
  /// **'Packing charge per serving (Ks)'**
  String get menuPacking;

  /// No description provided for @menuPackingHint.
  ///
  /// In en, this message translates to:
  /// **'Added as a service charge when the bill is Take away.'**
  String get menuPackingHint;

  /// No description provided for @orderEatIn.
  ///
  /// In en, this message translates to:
  /// **'Eat in'**
  String get orderEatIn;

  /// No description provided for @orderTakeAway.
  ///
  /// In en, this message translates to:
  /// **'Take away'**
  String get orderTakeAway;

  /// No description provided for @packingCharge.
  ///
  /// In en, this message translates to:
  /// **'Packing (service charge)'**
  String get packingCharge;

  /// No description provided for @packingShort.
  ///
  /// In en, this message translates to:
  /// **'Packing {amount} Ks'**
  String packingShort(String amount);

  /// No description provided for @transferSharedNote.
  ///
  /// In en, this message translates to:
  /// **'Shared items not listed here: {n}. They are used straight from the Main WH and never transferred.'**
  String transferSharedNote(int n);

  /// No description provided for @editBtn.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editBtn;

  /// No description provided for @editTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editTitle(String name);

  /// No description provided for @editQty.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get editQty;

  /// No description provided for @editPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get editPrice;

  /// No description provided for @editRemoveLine.
  ///
  /// In en, this message translates to:
  /// **'Remove this line'**
  String get editRemoveLine;

  /// No description provided for @editSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get editSaveChanges;

  /// No description provided for @recordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get recordUpdated;

  /// No description provided for @deleteRecordConfirm.
  ///
  /// In en, this message translates to:
  /// **'The record is removed and the stock goes back as if it never happened. This cannot be undone.'**
  String get deleteRecordConfirm;

  /// No description provided for @editDestination.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get editDestination;

  /// No description provided for @editOrderType.
  ///
  /// In en, this message translates to:
  /// **'Order type'**
  String get editOrderType;

  /// No description provided for @locJuice.
  ///
  /// In en, this message translates to:
  /// **'Juice'**
  String get locJuice;

  /// No description provided for @locPounded.
  ///
  /// In en, this message translates to:
  /// **'Pounded'**
  String get locPounded;

  /// No description provided for @itemGroupJuice.
  ///
  /// In en, this message translates to:
  /// **'Juice'**
  String get itemGroupJuice;

  /// No description provided for @itemGroupVegetable.
  ///
  /// In en, this message translates to:
  /// **'Vegetable'**
  String get itemGroupVegetable;

  /// No description provided for @landingWarehouses.
  ///
  /// In en, this message translates to:
  /// **'Warehouse management'**
  String get landingWarehouses;

  /// No description provided for @landingDepartments.
  ///
  /// In en, this message translates to:
  /// **'Departments'**
  String get landingDepartments;

  /// No description provided for @landingMainWhSub.
  ///
  /// In en, this message translates to:
  /// **'Central warehouse'**
  String get landingMainWhSub;

  /// No description provided for @landingBarSub.
  ///
  /// In en, this message translates to:
  /// **'Independent bar WH'**
  String get landingBarSub;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'my'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'my':
      return AppLocalizationsMy();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
