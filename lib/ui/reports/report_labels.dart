import '../../core/reports/report_models.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';

String typeLabel(AppLocalizations l, ReportType t) => switch (t) {
      ReportType.daily => l.repDaily,
      ReportType.purchases => l.repPurchases,
      ReportType.sales => l.repSales,
      ReportType.transfers => l.repTransfers,
      ReportType.stock => l.repStock,
      ReportType.profit => l.repProfit,
      ReportType.monthly => l.repMonthly,
      ReportType.kSales => l.repKSales,
      ReportType.kPurchases => l.repPurchases,
      ReportType.kBalance => l.repKBalance,
      ReportType.sPayroll => l.repSPayroll,
      ReportType.sFood => l.repSFood,
    };

String colLabel(AppLocalizations l, ReportCol c) => switch (c) {
      ReportCol.date => l.date,
      ReportCol.supplier => l.supplier,
      ReportCol.product => l.colProduct,
      ReportCol.qty => l.colQty,
      ReportCol.unitCost => l.colUnitCost,
      ReportCol.lineTotal => l.colLineTotal,
      ReportCol.sales => l.colSales,
      ReportCol.units => l.colUnits,
      ReportCol.purchases => l.colPurchases,
      ReportCol.countDiff => l.colDiff,
      ReportCol.revenue => l.colRevenue,
      ReportCol.cost => l.colCost,
      ReportCol.profit => l.colProfit,
      ReportCol.margin => l.colMargin,
      ReportCol.location => l.colLocation,
      ReportCol.kind => l.colKind,
      ReportCol.note => l.note,
      ReportCol.direction => l.colDirection,
      ReportCol.wh => l.locWh,
      ReportCol.saleStock => l.locSale,
      ReportCol.stockTotal => l.colStockTotal,
      ReportCol.stockValue => l.colStockValue,
      ReportCol.month => l.colMonth,
      ReportCol.dish => l.colDish,
      ReportCol.item => l.colItem,
      ReportCol.received => l.colReceived,
      ReportCol.used => l.colUsed,
      ReportCol.remaining => l.colRemaining,
      ReportCol.employee => l.colEmployee,
      ReportCol.base => l.salBase,
      ReportCol.bonus => l.salBonus,
      ReportCol.deduction => l.salDeduction,
      ReportCol.net => l.colNet,
      ReportCol.source => l.colSource,
      ReportCol.whFood => l.foodMonthWh,
      ReportCol.extFood => l.foodMonthExt,
      ReportCol.total => l.total,
    };

String codeLabel(AppLocalizations l, Code c) {
  switch (c.group) {
    case 'loc':
      return switch (c.value) {
        'wh' => l.locWh,
        'kitchen' => l.locKitchen,
        'bbq' => l.locBbq,
        'staff' => l.locStaff,
        'juice' => l.locJuice,
        'pounded' => l.locPounded,
        _ => l.locSale,
      };
    case 'src':
      return c.value == 'wh' ? l.foodFromWh : l.foodExternal;
    case 'dir':
      return c.value == 'received' ? l.dirReceived : l.dirGiven;
    default:
      return switch (c.value) {
        'damaged' => l.adjDamaged,
        'lost' => l.adjLost,
        'found' => l.adjFound,
        'correction' => l.adjCorrection,
        _ => l.adjOther,
      };
  }
}

String percent(double v) => '${v.toStringAsFixed(1)}%';

/// Text of one table cell or card value, as shown on screen and written to CSV / PDF.
String cellText(AppLocalizations l, Object? v) {
  if (v == null) return '';
  if (v is int) return ks(v);
  if (v is double) return percent(v);
  if (v is Code) return codeLabel(l, v);
  return '$v';
}