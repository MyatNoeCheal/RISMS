// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Burmese (`my`).
class AppLocalizationsMy extends AppLocalizations {
  AppLocalizationsMy([String locale = 'my']) : super(locale);

  @override
  String get appTitle => 'FL Bar Inventory';

  @override
  String get navHome => 'ပင်မ';

  @override
  String get navWh => 'ဂိုဒေါင်';

  @override
  String get navSale => 'ရောင်းချမှု';

  @override
  String get navReports => 'အစီရင်ခံစာ';

  @override
  String get navSettings => 'ဆက်တင်';

  @override
  String get locWh => 'ဂိုဒေါင်';

  @override
  String get locSale => 'ရောင်းချမှု';

  @override
  String get ruleInvalidQuantity =>
      'အရေအတွက်သည် ၁ နှင့်အထက် ကိန်းပြည့်ဖြစ်ရပါမည်။';

  @override
  String get ruleInvalidPrice => 'ဈေးနှုန်းသည် ၀ နှင့်အထက် ဖြစ်ရပါမည်။';

  @override
  String get ruleNoItems => 'ပစ္စည်း အနည်းဆုံး ၁ ခု ထည့်ပါ။';

  @override
  String get ruleProductNotFound => 'ပစ္စည်း မတွေ့ပါ။';

  @override
  String ruleNotEnoughStock(
      Object product, Object have, Object location, Object wanted) {
    return '$product: $location တွင် $have ခုသာ ကျန်ပါသည် ($wanted ခု ထည့်ထားသည်)။';
  }

  @override
  String ruleDayClosed(Object product, Object countDate) {
    return '$product: $countDate တွင် စာရင်းရေပြီးဖြစ်၍ ထိုရက်ကို ပိတ်ထားပါသည်။ နောက်ရက်ကို သုံးပါ။';
  }

  @override
  String ruleWouldGoNegative(Object product, Object have, Object location) {
    return '$product: $location တွင် $have ခုသာရှိ၍ ဖျက်ပါက လက်ကျန် အနုတ်ဖြစ်သွားမည်။';
  }

  @override
  String get ruleRecordNotFound =>
      'မှတ်တမ်း မတွေ့ပါ (ဖျက်ပြီးသား ဖြစ်နိုင်သည်)။';

  @override
  String get ruleAlreadyVoided => 'မတွေ့ပါ သို့မဟုတ် ပယ်ဖျက်ပြီးသား ဖြစ်သည်။';

  @override
  String get ruleReasonRequired =>
      'ပြင်ဆင်ချက် / အခြား အတွက် အကြောင်းရင်း ရေးပါ။';

  @override
  String get ruleDuplicateName => 'ထိုအမည် ရှိပြီးသား ဖြစ်သည်။';

  @override
  String get ruleWrongPin => 'PIN မှားနေပါသည်။';

  @override
  String get rulePinTooShort => 'PIN သည် ဂဏန်း ၄ လုံးမှ ၈ လုံးအထိ ဖြစ်ရပါမည်။';

  @override
  String get saleTabNew => 'ရောင်းချမှုအသစ်';

  @override
  String get saleTabCount => 'နေ့စဉ် စာရင်းရေတွက်ခြင်း';

  @override
  String get countTitle => 'နေ့စဉ် စာရင်းရေတွက်ခြင်း';

  @override
  String get searchProduct => 'ပစ္စည်း ရှာရန်';

  @override
  String get cart => 'ခြင်းတော်';

  @override
  String get cartEmpty => 'ပစ္စည်းကို နှိပ်၍ ထည့်ပါ';

  @override
  String get total => 'စုစုပေါင်း';

  @override
  String get saveSale => 'ရောင်းချမှု သိမ်းမည်';

  @override
  String get saleSaved => 'ရောင်းချမှု သိမ်းပြီးပါပြီ';

  @override
  String stockLabel(Object n) {
    return 'လက်ကျန် $n';
  }

  @override
  String get outOfStock => 'ကုန်နေပါသည်';

  @override
  String countSummary(Object date, Object counted, Object total, int diffs) {
    String _temp0 = intl.Intl.pluralLogic(
      diffs,
      locale: localeName,
      other: 'ကွာခြားမှု $diffs ခု',
    );
    return '$date · $total ခုအနက် $counted ခု ရေပြီး · $_temp0';
  }

  @override
  String get colProduct => 'ပစ္စည်း';

  @override
  String get colExpected => 'ရှိသင့်သည်';

  @override
  String get colPhysical => 'အမှန်ရေ';

  @override
  String get colDiff => 'ကွာခြားမှု';

  @override
  String get countingNow => 'ယခု ရေတွက်နေသည်';

  @override
  String get pickProduct => 'ပစ္စည်း ရွေးပါ';

  @override
  String countFormula(Object opening, Object moves, Object expected) {
    return 'အဖွင့် $opening · ရွေ့လျားမှု $moves = ရှိသင့်သည် $expected';
  }

  @override
  String get keyDel => 'ဖျက်';

  @override
  String get keyNext => 'ရှေ့သို့';

  @override
  String get saveCount => 'စာရင်း သိမ်းမည်';

  @override
  String countSaved(Object saved, Object diffs) {
    return 'စာရင်း သိမ်းပြီး - ပစ္စည်း $saved ခု၊ ကွာခြားမှုရှိသည် $diffs ခု။';
  }

  @override
  String get countStale =>
      'ဤစာရင်းရေပြီးနောက် မှတ်တမ်းများ ပြောင်းသွားသည်။ ထပ်ရေပါ။';

  @override
  String get whTitle => 'ဂိုဒေါင်';

  @override
  String get whSubtitle =>
      'ဂိုဒေါင်သို့ ဝင်သည့်နှင့် ရောင်းချမှုသို့ ထွက်သည့် ပစ္စည်းများ';

  @override
  String get unitsInWh => 'ဂိုဒေါင်ရှိ အရေအတွက်';

  @override
  String get lowOrEmpty => 'ဂိုဒေါင်တွင် နည်း/ကုန်နေသည်';

  @override
  String get lastWhCount => 'နောက်ဆုံး ဂိုဒေါင်စာရင်းရေ';

  @override
  String get never => 'မရေရသေးပါ';

  @override
  String get whTabStock => 'လက်ကျန်';

  @override
  String get whTabPurchase => 'ဝယ်ယူမှု';

  @override
  String get whTabTransfer => 'ရောင်းချမှုသို့ ရွှေ့မည်';

  @override
  String get whTabCount => 'ဂိုဒေါင် စာရင်းရေ';

  @override
  String get statusOk => 'ကောင်း';

  @override
  String get statusLow => 'နည်း';

  @override
  String get statusEmpty => 'ကုန်';

  @override
  String get newPurchase => 'ဝယ်ယူမှုအသစ်';

  @override
  String get stockGoesIntoWh => 'ပစ္စည်းများ ဂိုဒေါင်သို့ ဝင်မည်';

  @override
  String get supplier => 'ပေးသွင်းသူ';

  @override
  String get date => 'ရက်စွဲ';

  @override
  String get note => 'မှတ်ချက်';

  @override
  String get optional => 'မဖြည့်လည်းရ';

  @override
  String get colQty => 'အရေအတွက်';

  @override
  String get colUnitCost => 'ယူနစ်ဈေး';

  @override
  String get colLineTotal => 'ကျသင့်ငွေ';

  @override
  String lastCost(Object cost) {
    return 'နောက်ဆုံးဈေး $cost';
  }

  @override
  String get addProduct => '+ ပစ္စည်း ထည့်ရန်';

  @override
  String get pickAProduct => 'ပစ္စည်း ရွေးပါ';

  @override
  String purchaseSummary(Object products, Object units) {
    return 'ပစ္စည်း $products မျိုး · ဂိုဒေါင်သို့ $units ခု';
  }

  @override
  String get savePurchase => 'ဝယ်ယူမှု သိမ်းမည်';

  @override
  String get cancel => 'မလုပ်တော့ပါ';

  @override
  String get purchaseSaved => 'ဝယ်ယူမှု သိမ်းပြီးပါပြီ';

  @override
  String get transferTitle => 'ဂိုဒေါင် → ရောင်းချမှု ရွှေ့ခြင်း';

  @override
  String get transferHint => 'ရောင်းချမှုနေရာ လိုအပ်သော အရေအတွက်ကိုသာ ထည့်ပါ';

  @override
  String get summary => 'အနှစ်ချုပ်';

  @override
  String get totalUnits => 'စုစုပေါင်း ယူနစ်';

  @override
  String get noteOptional => 'မှတ်ချက် (မဖြည့်လည်းရ)';

  @override
  String get noteHint => 'ဥပမာ - ညနေပိုင်း ဖြည့်ခြင်း';

  @override
  String get moveToSale => 'ရောင်းချမှုသို့ ရွှေ့မည်';

  @override
  String get noWhStock => 'ဂိုဒေါင်တွင် မရှိပါ';

  @override
  String whToSale(Object wh, Object sale) {
    return 'ဂိုဒေါင် $wh → ရောင်းချမှု $sale';
  }

  @override
  String transferSaved(Object units) {
    return 'ရောင်းချမှုသို့ $units ခု ရွှေ့ပြီးပါပြီ';
  }

  @override
  String get whCountSubtitle => 'ဂိုဒေါင်တွင် အမှန်တကယ်ရှိသည်ကို ရေပါ';

  @override
  String get categories => 'အမျိုးအစားများ';

  @override
  String get allCategories => 'အားလုံး';

  @override
  String get quantity => 'အရေအတွက်';

  @override
  String get ok => 'ကောင်းပါပြီ';

  @override
  String get settingsSubtitle =>
      'ပစ္စည်းများ၊ အမျိုးအစားများနှင့် အက်ပ်ရွေးချယ်စရာများ';

  @override
  String get tabProducts => 'ပစ္စည်းများ';

  @override
  String get tabCategories => 'အမျိုးအစားများ';

  @override
  String get tabSizes => 'အရွယ်အစားများ';

  @override
  String get tabGeneral => 'အထွေထွေ';

  @override
  String get newProduct => 'ပစ္စည်းအသစ်';

  @override
  String get editProduct => 'ပစ္စည်း ပြင်ရန်';

  @override
  String get productName => 'ပစ္စည်းအမည်';

  @override
  String get category => 'အမျိုးအစား';

  @override
  String get size => 'အရွယ်အစား';

  @override
  String get noSize => 'အရွယ်အစား မရှိ';

  @override
  String get sellPrice => 'ရောင်းဈေး (ကျပ်)';

  @override
  String get active => 'အသုံးပြုနေသည်';

  @override
  String get inactive => 'ဖျောက်ထားသည်';

  @override
  String get save => 'သိမ်းမည်';

  @override
  String get addCategoryBtn => '+ အမျိုးအစားအသစ်';

  @override
  String get categoryName => 'အမျိုးအစားအမည်';

  @override
  String get newCategory => 'အမျိုးအစားအသစ်';

  @override
  String get addSizeBtn => '+ အရွယ်အစားအသစ်';

  @override
  String get sizeName => 'အရွယ်အစားအမည်';

  @override
  String get newSize => 'အရွယ်အစားအသစ်';

  @override
  String get rename => 'အမည်ပြောင်းရန်';

  @override
  String productsCount(Object n) {
    return 'ပစ္စည်း $n မျိုး';
  }

  @override
  String get addCategoryFirst => 'အမျိုးအစား အရင်ထည့်ပါ (အမျိုးအစားများ tab)။';

  @override
  String get language => 'ဘာသာစကား';

  @override
  String get pinTitle => 'PIN လော့ခ်';

  @override
  String get pinOffHint =>
      'PIN မသတ်မှတ်ရသေးပါ။ ဤစက်ကို ကိုင်မိသူ မည်သူမဆို အက်ပ်ကို ဖွင့်နိုင်ပါသည်။';

  @override
  String get pinOnHint =>
      'အက်ပ်ကို ဖွင့်သောအခါနှင့် နောက်ခံသို့ ရောက်ပြီးနောက် PIN တောင်းပါမည်။';

  @override
  String get setPin => 'PIN သတ်မှတ်ရန်';

  @override
  String get changePin => 'PIN ပြောင်းရန်';

  @override
  String get removePin => 'PIN ဖယ်ရှားရန်';

  @override
  String get currentPin => 'လက်ရှိ PIN';

  @override
  String get newPin => 'PIN အသစ် (ဂဏန်း ၄ လုံးမှ ၈ လုံး)';

  @override
  String get repeatPin => 'PIN အသစ် ထပ်ရိုက်ပါ';

  @override
  String get pinMismatch => 'PIN နှစ်ခု မတူပါ။';

  @override
  String get pinSaved => 'PIN သိမ်းပြီးပါပြီ';

  @override
  String get pinRemoved => 'PIN ဖယ်ရှားပြီးပါပြီ';

  @override
  String get lockNow => 'ယခု လော့ခ်ချမည်';

  @override
  String get enterPin => 'PIN ရိုက်ထည့်ပါ';

  @override
  String get unlock => 'ဖွင့်မည်';

  @override
  String get pinWarning =>
      'PIN ကို လုံခြုံစွာ သိမ်းထားပါ။ မေ့သွားပါက အက်ပ်ကို ဖွင့်၍ မရတော့ပါ။';

  @override
  String get ruleNameRequired => 'အမည် ရိုက်ထည့်ပါ။';

  @override
  String ruleStillInStock(Object product, Object have) {
    return '$product တွင် လက်ကျန် $have ခု ရှိနေသေးသည်။ ဖျောက်ရန် ၀ ခု ဖြစ်အောင် အရင်လုပ်ပါ။';
  }

  @override
  String ruleInUse(Object name) {
    return '$name ကို အသုံးပြုနေသော ပစ္စည်းများ ရှိနေသေးသည်။ ထိုပစ္စည်းများကို အရင်ဖျောက်ပါ သို့မဟုတ် ပြောင်းပါ။';
  }

  @override
  String get repTitle => 'အစီရင်ခံစာ';

  @override
  String get repSubtitle => 'ကာလတစ်ခု၏ ရောင်းချမှု၊ အမြတ်နှင့် လက်ကျန်';

  @override
  String get repDaily => 'နေ့စဉ်';

  @override
  String get repPurchases => 'ဝယ်ယူမှု';

  @override
  String get repSales => 'ရောင်းချမှု';

  @override
  String get repTransfers => 'ရွှေ့ပြောင်းမှု';

  @override
  String get repStock => 'လက်ကျန်';

  @override
  String get repFoc => 'အခမဲ့ (FOC)';

  @override
  String get repDamaged => 'ပျက်စီး / ပျောက်ဆုံး';

  @override
  String get repProfit => 'အမြတ်';

  @override
  String get repMonthly => 'လစဉ်';

  @override
  String get rangeThisMonth => 'ဤလ';

  @override
  String get rangeLastMonth => 'ပြီးခဲ့သောလ';

  @override
  String get rangeCustom => 'ရက်ကာလ ရွေးရန်';

  @override
  String get colSales => 'ရောင်းချမှု';

  @override
  String get colUnits => 'ယူနစ်';

  @override
  String get colPurchases => 'ဝယ်ယူမှု';

  @override
  String get colRevenue => 'ရောင်းရငွေ';

  @override
  String get colCost => 'ကုန်ကျစရိတ်';

  @override
  String get colProfit => 'အမြတ်';

  @override
  String get colMargin => 'အမြတ်ရာခိုင်နှုန်း';

  @override
  String get colLocation => 'နေရာ';

  @override
  String get colKind => 'အမျိုးအစား';

  @override
  String get colDirection => 'ဦးတည်ရာ';

  @override
  String get colMonth => 'လ';

  @override
  String get colStockTotal => 'စုစုပေါင်း';

  @override
  String get colStockValue => 'တန်ဖိုး';

  @override
  String get adjDamaged => 'ပျက်စီး';

  @override
  String get adjLost => 'ပျောက်ဆုံး';

  @override
  String get adjFound => 'ပြန်တွေ့';

  @override
  String get adjCorrection => 'ပြင်ဆင်ချက်';

  @override
  String get adjOther => 'အခြား';

  @override
  String get dirReceived => 'လက်ခံရရှိ';

  @override
  String get dirGiven => 'ပေးလိုက်သည်';

  @override
  String get repSalesPerDay => 'တစ်ရက်ချင်း ရောင်းချမှု';

  @override
  String get repTopProducts => 'အရောင်းရဆုံး ပစ္စည်းများ';

  @override
  String get repNoData => 'ဤကာလအတွက် ဘာမျှ မရှိပါ။';

  @override
  String get repStockNow =>
      'ယခု လက်ကျန်ကို နောက်ဆုံးဝယ်ဈေးဖြင့် တန်ဖိုးထားသည်။ ရက်ကာလ မသက်ဆိုင်ပါ။';

  @override
  String get exportCsv => 'CSV ထုတ်မည်';

  @override
  String get exportPdf => 'PDF ထုတ်မည်';

  @override
  String get printReport => 'ပရင့်ထုတ်မည်';

  @override
  String savedTo(String path) {
    return '$path တွင် သိမ်းပြီး';
  }

  @override
  String exportFailed(String error) {
    return 'ထုတ်၍ မရပါ - $error';
  }

  @override
  String get pdfFontMissing =>
      'မြန်မာစာအတွက် assets/fonts ထဲတွင် font ဖိုင် လိုအပ်သည်။ PDF တွင် ရိုးရိုး font သုံးခဲ့သည်။';

  @override
  String get delete => 'ဖျက်မည်';

  @override
  String deleteTitle(String name) {
    return '$name ကို ဖျက်မလား။';
  }

  @override
  String get deleteConfirm => 'ဖျက်ပြီးပါက ပြန်မရနိုင်ပါ။';

  @override
  String ruleHasHistory(String name) {
    return '$name တွင် လက်ကျန်၊ ရောင်းချမှု သို့မဟုတ် ဝယ်ယူမှု မှတ်တမ်း ရှိ၍ ဖျက်၍ မရပါ။ ယင်းအစား \'အသုံးပြုနေသည်\' ကို ပိတ်၍ ဖျောက်ထားပါ။';
  }

  @override
  String ruleHasProducts(String name) {
    return '$name တွင် ပစ္စည်းများ (ဖျောက်ထားသည်များ အပါအဝင်) ရှိနေသေးသည်။ ထိုပစ္စည်းများကို အရင်ဖျက်ပါ သို့မဟုတ် ပြောင်းပါ။';
  }

  @override
  String get tabSuppliers => 'ပေးသွင်းသူများ';

  @override
  String get addSupplierBtn => '+ ပေးသွင်းသူအသစ်';

  @override
  String get supplierName => 'ပေးသွင်းသူအမည်';

  @override
  String get newSupplier => 'ပေးသွင်းသူအသစ်';

  @override
  String purchasesCount(int n) {
    return 'ဝယ်ယူမှု $n ကြိမ်';
  }

  @override
  String get tabHistory => 'မှတ်တမ်း';

  @override
  String get purchaseHistory => 'ဝယ်ယူမှု မှတ်တမ်း';

  @override
  String get purchaseHistoryHint =>
      'ဝယ်ယူပြီးသော မှတ်တမ်းများ။ ပယ်ဖျက်ရန် ဖွင့်ပါ။';

  @override
  String get noRecords => 'မှတ်တမ်း မရှိသေးပါ။';

  @override
  String saleNo(int id) {
    return 'ရောင်းချမှု #$id';
  }

  @override
  String purchaseNo(int id) {
    return 'ဝယ်ယူမှု #$id';
  }

  @override
  String get voidedLabel => 'ပယ်ဖျက်ပြီး';

  @override
  String get voidBtn => 'ပယ်ဖျက်မည်';

  @override
  String get close => 'ပိတ်မည်';

  @override
  String get voidTitle => 'ဤမှတ်တမ်းကို ပယ်ဖျက်မလား။';

  @override
  String get voidConfirm =>
      'ပြောင်းလဲခဲ့သော လက်ကျန်ကို ပြန်ညှိပေးမည်။ မှတ်တမ်းသည် \'ပယ်ဖျက်ပြီး\' အဖြစ် ကျန်ရှိမည်ဖြစ်ပြီး နောက်မှ ဖျက်နိုင်သည်။';

  @override
  String get recordVoided => 'ပယ်ဖျက်ပြီးပါပြီ';

  @override
  String get recordDeleted => 'မှတ်တမ်း ဖျက်ပြီးပါပြီ';

  @override
  String get ruleNotVoided =>
      'ပယ်ဖျက်ပြီးသော မှတ်တမ်းကိုသာ ဖျက်နိုင်သည်။ အရင်ပယ်ဖျက်ပါ။';

  @override
  String get homeTodaySales => 'ယနေ့ ရောင်းချမှု';

  @override
  String get homeTodayProfit => 'ယနေ့ အမြတ်';

  @override
  String get homeThisMonth => 'ဤလ ရောင်းချမှု';

  @override
  String homeSalesCount(int n) {
    return 'ရောင်းချမှု $n ကြိမ်';
  }

  @override
  String homeYesterday(String amount) {
    return 'မနေ့က $amount';
  }

  @override
  String get homeLowTitle => 'ဂိုဒေါင်တွင် နည်းနေသည်';

  @override
  String get homeNothingLow => 'နည်းနေသော ပစ္စည်း မရှိပါ။';

  @override
  String get homeRecentSales => 'လတ်တလော ရောင်းချမှုများ';

  @override
  String get homeCountDone => 'ယနေ့ ရောင်းချမှုနေရာ စာရင်းရေပြီးပါပြီ။';

  @override
  String get homeCountPending => 'ယနေ့ ရောင်းချမှုနေရာ စာရင်း မရေရသေးပါ။';

  @override
  String itemsCount(int n) {
    return 'ပစ္စည်း $n ခု';
  }

  @override
  String get viewCart => 'ခြင်းတော် ကြည့်ရန်';

  @override
  String get backupTitle => 'အရန်ကူးခြင်းနှင့် ပြန်ယူခြင်း';

  @override
  String get backupHint =>
      'ဒေတာအားလုံး၏ မိတ္တူကို သိမ်းပါ၊ သို့မဟုတ် အခြားစက်တွင် ပြုလုပ်ထားသော မိတ္တူကို ထည့်သွင်းပါ။ ပြန်ယူပါက ဤစက်ရှိ PIN အပါအဝင် အားလုံးကို အစားထိုးပါမည်။';

  @override
  String get backupNow => 'ယခု အရန်ကူးမည်';

  @override
  String get restoreBtn => 'ပြန်ယူမည်';

  @override
  String backupSaved(String path) {
    return 'အရန်ကူးပြီး - $path';
  }

  @override
  String backupFailed(String error) {
    return 'အရန်ကူး၍ မရပါ - $error';
  }

  @override
  String get restoreTitle => 'ဤအရန်ကို ပြန်ယူမလား။';

  @override
  String get restoreConfirm =>
      'ဤစက်ရှိ ဒေတာအားလုံးကို အရန်ဖိုင်ဖြင့် အစားထိုးပါမည်။ လက်ရှိဒေတာ၏ ကာကွယ်မိတ္တူကို အရင်သိမ်းပေးပါမည်။';

  @override
  String get restoreDone => 'ပြန်ယူပြီးပါပြီ';

  @override
  String get restoreDoneBody =>
      'ဒေတာ ပြန်ယူပြီးပါပြီ။ အက်ပ်ကို ယခု ပိတ်ပါမည်။ ဆက်လုပ်ရန် ပြန်ဖွင့်ပါ။';

  @override
  String get closeApp => 'အက်ပ် ပိတ်မည်';

  @override
  String get ruleBadBackup =>
      'ဤဖိုင်သည် မှန်ကန်သော FL Bar Inventory အရန်ဖိုင် မဟုတ်ပါ၊ သို့မဟုတ် အက်ပ်၏ ပိုသစ်သော ဗားရှင်းမှ ဖြစ်သည်။';

  @override
  String get modeBar => 'ဘား';

  @override
  String get modeKitchen => 'မီးဖိုချောင်';

  @override
  String get tabKitchenItems => 'ပစ္စည်းများ';

  @override
  String get kitchenSoon => 'ဤအပိုင်းကို နောက်အဆင့်တွင် ထည့်ပေးပါမည်။';

  @override
  String get kitchenWhSubtitle =>
      'မီးဖိုချောင်၊ ကင်ဆိုင်၊ ဝန်ထမ်းအတွက် ပင်မဂိုဒေါင်';

  @override
  String get kitchenPurchaseHint =>
      'ဝယ်ယူသောပစ္စည်းများ မီးဖိုချောင် ပင်မဂိုဒေါင်သို့ ဝင်ပါမည်';

  @override
  String get itemNew => 'ပစ္စည်းအသစ်';

  @override
  String get itemEdit => 'ပစ္စည်း ပြင်ရန်';

  @override
  String get itemName => 'ပစ္စည်းအမည်';

  @override
  String get itemKindWet => 'ကုန်စို';

  @override
  String get itemKindDry => 'ကုန်ခြောက်';

  @override
  String get itemBuyUnit => 'ဝယ်သည့်ယူနစ်';

  @override
  String get itemUseUnit => 'သိုလှောင် / သုံးသည့်ယူနစ်';

  @override
  String itemFactor(String buy, String use) {
    return '$buy ၁ ခုသည် $use မည်မျှနှင့် ညီသနည်း။';
  }

  @override
  String get itemUnitHint => 'ယူနစ်ရွေးပါ သို့မဟုတ် ရိုက်ထည့်ပါ';

  @override
  String get addItemBtn => '+ ပစ္စည်းထည့်မည်';

  @override
  String itemConversion(String buy, String use, String n) {
    return '$buy ၁ = $use $n';
  }

  @override
  String get kitchenItemsEmpty =>
      'ပစ္စည်း မရှိသေးပါ။ ပင်မဂိုဒေါင် > စီမံရန် > ပစ္စည်းများတွင် အရင်ထည့်ပါ။';

  @override
  String get pickAnItem => 'ပစ္စည်းရွေးပါ';

  @override
  String get addItemLine => '+ ပစ္စည်းထည့်မည်';

  @override
  String qtyIn(String unit) {
    return 'ပမာဏ ($unit)';
  }

  @override
  String pricePer(String unit) {
    return '$unit တစ်ခုလျှင် ဈေး (Ks)';
  }

  @override
  String intoStock(String qty, String unit) {
    return '= $unit $qty ဂိုဒေါင်သို့ ဝင်မည်';
  }

  @override
  String get stockValue => 'ကုန်ပစ္စည်းတန်ဖိုး';

  @override
  String get itemsInStock => 'လက်ကျန်ရှိသော ပစ္စည်း';

  @override
  String get homePurchasesMonth => 'ယခုလ ဝယ်ယူမှု';

  @override
  String get homeRecentPurchases => 'လတ်တလော ဝယ်ယူမှုများ';

  @override
  String get ruleUnitRequired =>
      'ဝယ်သည့်ယူနစ်နှင့် သုံးသည့်ယူနစ် နှစ်ခုလုံး ထည့်ပါ။';

  @override
  String get locKitchen => 'မီးဖိုချောင်';

  @override
  String get locBbq => 'ကင်ဆိုင်';

  @override
  String get locStaff => 'ဝန်ထမ်း';

  @override
  String get kTransferTitle =>
      'ဂိုဒေါင် → မီးဖိုချောင် / ကင်ဆိုင် ပြောင်းရွှေ့ရန်';

  @override
  String get kTransferHint => 'ထိုအပိုင်းလိုအပ်သည့် ပမာဏကိုသာ ထည့်ပါ';

  @override
  String kMoveTo(String loc) {
    return '$loc သို့ ရွှေ့မည်';
  }

  @override
  String kTransferSaved(int n, String loc) {
    return 'ပစ္စည်း $n မျိုးကို $loc သို့ ရွှေ့ပြီးပါပြီ';
  }

  @override
  String get searchItem => 'ပစ္စည်းရှာရန်';

  @override
  String get tabTransfers => 'ရွှေ့ပြောင်းမှုများ';

  @override
  String get kTransfersHint =>
      'ယခင်ရွှေ့ပြောင်းမှုများ။ ပြင်ရန် သို့မဟုတ် ဖျက်ရန် နှိပ်ပါ။';

  @override
  String get tabMenu => 'မီနူးနှင့် ချက်ပြုတ်နည်း';

  @override
  String get addMenuBtn => '+ မီနူးထည့်မည်';

  @override
  String get menuNew => 'မီနူးအသစ်';

  @override
  String get menuEdit => 'မီနူး ပြင်ရန်';

  @override
  String get menuName => 'ဟင်းလျာအမည်';

  @override
  String get menuPrice => 'ရောင်းဈေး (Ks)';

  @override
  String get recipeTitle => 'ချက်ပြုတ်နည်း (၁ ပွဲအတွက် သုံးသည့်ပမာဏ)';

  @override
  String get recipeEmpty =>
      'ပါဝင်ပစ္စည်း မရှိသေးပါ။ ဤဟင်းလျာကို ရောင်းလျှင် ကုန်ပစ္စည်း မနှုတ်ပါ။';

  @override
  String get recipeAdd => '+ ပါဝင်ပစ္စည်းထည့်မည်';

  @override
  String recipeCost(String cost) {
    return '၁ ပွဲလျှင် ပစ္စည်းကုန်ကျစရိတ် - $cost Ks';
  }

  @override
  String recipeMargin(String margin) {
    return '၁ ပွဲလျှင် အမြတ် - $margin Ks';
  }

  @override
  String ingredientsCount(int n) {
    return 'ပါဝင်ပစ္စည်း $n မျိုး';
  }

  @override
  String servingsCount(int n) {
    return '$n ပွဲ';
  }

  @override
  String get menuEmpty =>
      'ဤနေရာတွင် ဟင်းလျာ မရှိသေးပါ။ စီမံရန် > မီနူးနှင့် ချက်ပြုတ်နည်းတွင် ထည့်ပါ။';

  @override
  String ruleInRecipe(String name) {
    return '$name ကို ချက်ပြုတ်နည်းတွင် အသုံးပြုထားသည်။ ချက်ပြုတ်နည်းမှ အရင်ဖယ်ပါ။';
  }

  @override
  String get repKSales => 'ဟင်းလျာအလိုက် အရောင်း';

  @override
  String get repKBalance => 'ကဏ္ဍအလိုက် လက်ကျန်';

  @override
  String get colDish => 'ဟင်းလျာ';

  @override
  String get colItem => 'ပစ္စည်း';

  @override
  String get colReceived => 'လက်ခံရရှိ';

  @override
  String get colUsed => 'သုံးစွဲ';

  @override
  String get colRemaining => 'လက်ကျန်';

  @override
  String get navStaff => 'ဝန်ထမ်း';

  @override
  String get staffTabEmployees => 'ဝန်ထမ်းများ';

  @override
  String get staffTabAttendance => 'တက်ရောက်မှု';

  @override
  String get staffTabSalary => 'လစာ';

  @override
  String get staffTabFood => 'ဝန်ထမ်းအစားအစာ';

  @override
  String get addEmployeeBtn => '+ ဝန်ထမ်းထည့်မည်';

  @override
  String get empNew => 'ဝန်ထမ်းအသစ်';

  @override
  String get empEdit => 'ဝန်ထမ်း ပြင်ရန်';

  @override
  String get empName => 'အမည်';

  @override
  String get empPosition => 'ရာထူး';

  @override
  String get empPhone => 'ဖုန်း';

  @override
  String get empSalary => 'လစာ (Ks)';

  @override
  String get empNone => 'ဝန်ထမ်း မရှိသေးပါ။ ဝန်ထမ်းများ တက်ဘ်တွင် ထည့်ပါ။';

  @override
  String get attPresent => 'တက်';

  @override
  String get attLate => 'နောက်ကျ';

  @override
  String get attLeave => 'ခွင့်';

  @override
  String get attAbsent => 'ပျက်ကွက်';

  @override
  String get attDayView => 'နေ့';

  @override
  String get attMonthView => 'လ';

  @override
  String get salPaid => 'ပေးပြီး';

  @override
  String get salNotPaid => 'မပေးရသေးပါ';

  @override
  String get salPay => 'ပေးမည်';

  @override
  String get salBase => 'အခြေခံလစာ (Ks)';

  @override
  String get salBonus => 'ဘောနပ်စ် (Ks)';

  @override
  String get salDeduction => 'နှုတ်ငွေ (Ks)';

  @override
  String salNet(String net) {
    return 'ရရှိငွေ - $net Ks';
  }

  @override
  String salPaidOn(String date) {
    return '$date တွင် ပေးသည်';
  }

  @override
  String salPayTitle(String name) {
    return 'လစာပေးရန် - $name';
  }

  @override
  String get salSaved => 'လစာ မှတ်တမ်းတင်ပြီး';

  @override
  String get salPaidHeader => 'ယခုလ ပေးပြီး';

  @override
  String get salUnpaidHeader => 'မပေးရသေးသူများ';

  @override
  String get foodFromWh => 'ဂိုဒေါင်မှ';

  @override
  String get foodExternal => 'အပြင်မှ ဝယ်သည်';

  @override
  String get foodIssueTitle =>
      'ဝန်ထမ်းစတော့နှင့် အားလုံးသုံးပစ္စည်းမှ ဝန်ထမ်းအစားအစာ';

  @override
  String get foodExtTitle => 'အပြင်မှ ဝယ်သော ဝန်ထမ်းအစားအစာ';

  @override
  String get foodDesc => 'ဝယ်ထားသည့်အရာ';

  @override
  String get foodAmount => 'ငွေပမာဏ (Ks)';

  @override
  String get foodSaved => 'ဝန်ထမ်းအစားအစာ မှတ်တမ်းတင်ပြီး';

  @override
  String get foodMonthWh => 'ဂိုဒေါင်မှ';

  @override
  String get foodMonthExt => 'အပြင်မှ ဝယ်သည်';

  @override
  String get foodMonthTotal => 'ယခုလ စုစုပေါင်း';

  @override
  String get foodAddItem => '+ ပစ္စည်းထည့်မည်';

  @override
  String get foodNoStock =>
      'ထုတ်ယူစရာ မရှိပါ။ ပင်မဂိုဒေါင်မှ ဝန်ထမ်းထံ အရင်ရွှေ့ပါ။';

  @override
  String foodAvail(String qty, String unit) {
    return 'ရနိုင်သည် - $qty $unit';
  }

  @override
  String get ruleSalaryExists =>
      'ဤဝန်ထမ်း၏ ယခုလလစာကို ပေးပြီးသားဖြစ်သည်။ ထိုမှတ်တမ်းကို အရင် ပယ်ဖျက်ပါ။';

  @override
  String get repSPayroll => 'ပေးချေသော လစာများ';

  @override
  String get repSFood => 'ဝန်ထမ်းအစားအစာ';

  @override
  String get colEmployee => 'ဝန်ထမ်း';

  @override
  String get colNet => 'ရရှိငွေ';

  @override
  String get colSource => 'ရင်းမြစ်';

  @override
  String get bbqStockHint => 'ကင်ဆိုင်တွင် ယခုရှိသည့်ပစ္စည်းများ';

  @override
  String get bbqReceivedHint =>
      'မီးဖိုချောင် ပင်မဂိုဒေါင်မှ ရွှေ့ထားသည်များ။ ပြင်ရန် သို့မဟုတ် ဖျက်ရန် နှိပ်ပါ။';

  @override
  String get bbqNoStock =>
      'ကင်ဆိုင်တွင် ပစ္စည်း မရှိသေးပါ။ မီးဖိုချောင် > ဂိုဒေါင်မှ ရွှေ့ပါ။';

  @override
  String get sampleTitle => 'နမူနာဒေတာ';

  @override
  String get sampleBody =>
      'ဘား၊ မီးဖိုချောင်၊ ကင်ဆိုင်နှင့် ဝန်ထမ်းတို့တွင် ရက်အနည်းငယ်စာ နမူနာမှတ်တမ်းများ ထည့်ပေးပါမည်။ အရင် အရန်ကူးပါ - နမူနာမှတ်တမ်းများသည် အစစ်အမှန်မှတ်တမ်းများဖြစ်ပြီး တစ်ခုချင်း (ပယ်ဖျက်ပြီးမှ ဖျက်ခြင်း) သို့မဟုတ် အရန်ဖိုင်ပြန်ယူခြင်းဖြင့်သာ ဖယ်ရှားနိုင်ပါသည်။';

  @override
  String get sampleBtn => 'နမူနာဒေတာ ထည့်မည်';

  @override
  String get sampleConfirm => 'ဤစက်ထဲသို့ နမူနာမှတ်တမ်းများ ထည့်မလား။';

  @override
  String get sampleDone =>
      'နမူနာဒေတာ ထည့်ပြီးပါပြီ။ ပင်မမီနူးမှ ဘား၊ မီးဖိုချောင်၊ ကင်ဆိုင်၊ ဝန်ထမ်း ကို ဖွင့်၍ ကြည့်ပါ။';

  @override
  String get sampleAlready =>
      'နမူနာဒေတာ မထည့်ပါ - မီးဖိုချောင်တွင် ပစ္စည်းများ ရှိပြီးသားဖြစ်သည်။';

  @override
  String get modeJuice => 'ဖျော်ရည်';

  @override
  String get comingSoon => 'မကြာမီ လာမည်';

  @override
  String get juiceSoon => 'ဖျော်ရည် အပိုင်းကို မတည်ဆောက်ရသေးပါ။';

  @override
  String get landingMenu => 'ပင်မမီနူး';

  @override
  String get whPickTitle => 'မည်သည့်ဂိုဒေါင်လဲ။';

  @override
  String get whBarLabel => 'ဘား ဂိုဒေါင်';

  @override
  String get whKitchenLabel => 'မီးဖိုချောင် ပင်မဂိုဒေါင်';

  @override
  String get navManage => 'စီမံရန်';

  @override
  String get manageTitle => 'ပစ္စည်း စီမံခန့်ခွဲမှု';

  @override
  String get manageSubtitle =>
      'ပစ္စည်းများနှင့် စနစ်ကို ထည့်၊ ပြင်၊ ဖယ်ရှားရန်';

  @override
  String get modeMainWh => 'ပင်မဂိုဒေါင်';

  @override
  String get tabWhItems => 'ပစ္စည်းများ';

  @override
  String deptStockHint(String dept) {
    return '$dept တွင် ယခုရှိသည့်ပစ္စည်းများ';
  }

  @override
  String get deptReceivedHint =>
      'ပင်မဂိုဒေါင်မှ ရွှေ့ထားသည်များ။ ပြင်ရန် သို့မဟုတ် ဖျက်ရန် နှိပ်ပါ။';

  @override
  String deptNoStock(String dept) {
    return '$dept တွင် ပစ္စည်း မရှိသေးပါ။ ပင်မဂိုဒေါင်မှ ရွှေ့ပါ။';
  }

  @override
  String get itemShared => 'အားလုံးအတွက် ဘုံသုံး';

  @override
  String get itemSharedHint =>
      'ဌာနအားလုံး (မီးဖိုချောင်၊ ကင်၊ ဝန်ထမ်း) က သုံးသည်။ ပင်မဂိုဒေါင်မှ တစ်ခုချင်း ရွှေ့ပါ။';

  @override
  String get menuPacking => 'ထုပ်ပိုးခ တစ်ပွဲလျှင် (Ks)';

  @override
  String get menuPackingHint =>
      'Take away ဘီလ်တွင် ဝန်ဆောင်ခအဖြစ် ပေါင်းထည့်မည်။';

  @override
  String get orderEatIn => 'ဆိုင်တွင်စား';

  @override
  String get orderTakeAway => 'ပါဆယ်ယူ';

  @override
  String get packingCharge => 'ထုပ်ပိုးခ (ဝန်ဆောင်ခ)';

  @override
  String packingShort(String amount) {
    return 'ထုပ်ပိုးခ $amount Ks';
  }

  @override
  String transferSharedNote(int n) {
    return 'ဤနေရာတွင် မပြထားသော ဘုံသုံးပစ္စည်း - $n ခု။ ပင်မဂိုဒေါင်မှ တိုက်ရိုက်သုံးသည်။';
  }

  @override
  String get editBtn => 'ပြင်မည်';

  @override
  String editTitle(String name) {
    return '$name ကို ပြင်မည်';
  }

  @override
  String get editQty => 'အရေအတွက်';

  @override
  String get editPrice => 'ဈေးနှုန်း';

  @override
  String get editRemoveLine => 'ဤစာကြောင်းကို ဖယ်မည်';

  @override
  String get editSaveChanges => 'ပြင်ဆင်ချက် သိမ်းမည်';

  @override
  String get recordUpdated => 'ပြင်ဆင်ချက် သိမ်းပြီးပါပြီ';

  @override
  String get deleteRecordConfirm =>
      'မှတ်တမ်းကို ဖျက်ပြီး လက်ကျန်ကို မူလအတိုင်း ပြန်ထားပါမည်။ ပြန်မရနိုင်ပါ။';

  @override
  String get editDestination => 'ရွှေ့မည့်နေရာ';

  @override
  String get editOrderType => 'မှာယူပုံ';

  @override
  String get locJuice => 'ဖျော်ရည်';

  @override
  String get locPounded => 'ထောင်း';

  @override
  String get itemGroupJuice => 'ဖျော်ရည်';

  @override
  String get itemGroupVegetable => 'ဟင်းသီးဟင်းရွက်';

  @override
  String get landingWarehouses => 'ဂိုဒေါင်စီမံခန့်ခွဲမှု';

  @override
  String get landingDepartments => 'ဌာနများ';

  @override
  String get landingMainWhSub => 'ပင်မဂိုဒေါင်';

  @override
  String get landingBarSub => 'ဘားဂိုဒေါင် (သီးသန့်)';
}
