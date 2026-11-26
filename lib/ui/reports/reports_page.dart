import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../app_settings.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/ledger/ledger.dart';
import '../../core/reports/report_models.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../kitchen/loc_names.dart';
import '../theme.dart';
import '../widgets.dart';
import 'report_export.dart';
import 'report_labels.dart';

/// Reports: pick a report and a period, see cards, a sales-per-day chart and a table,
/// then export to CSV / PDF or print.
class ReportsPage extends StatefulWidget {
  /// Which module's reports to show.
  final AppMode mode;
  const ReportsPage({super.key, this.mode = AppMode.bar});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

enum _Preset { thisMonth, lastMonth, custom }

class _ReportsPageState extends State<ReportsPage> {
  late ReportType _type = switch (widget.mode) {
    AppMode.bar => ReportType.sales,
    AppMode.kitchen || AppMode.bbq || AppMode.juice || AppMode.pounded => ReportType.kSales,
    AppMode.wh => ReportType.kPurchases,
    AppMode.staff => ReportType.sPayroll,
  };
  _Preset _preset = _Preset.thisMonth;
  DateRange? _custom;
  ReportResult? _result;
  bool _started = false;
  bool _busy = false;
  int _ticket = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  DateRange get _range {
    final now = DateTime.now();
    return switch (_preset) {
      _Preset.thisMonth => DateRange.thisMonth(now),
      _Preset.lastMonth => DateRange.lastMonth(now),
      _Preset.custom => _custom ?? DateRange.thisMonth(now),
    };
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final ticket = ++_ticket;
    final result = switch (widget.mode) {
      AppMode.bar => await app.reports.run(_type, _range),
      AppMode.kitchen || AppMode.bbq || AppMode.juice || AppMode.pounded =>
        await app.kitchenReports.run(_type, _range, section: widget.mode.dept),
      AppMode.wh => await app.kitchenReports.run(_type, _range),
      AppMode.staff => await app.staffReports.run(_type, _range),
    };
    if (!mounted || ticket != _ticket) return; // a newer choice is already loading
    setState(() => _result = result);
  }

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(
        start: DateTime.parse(_range.from),
        end: DateTime.parse(_range.to),
      ),
    );
    if (picked == null) return;
    setState(() {
      _preset = _Preset.custom;
      _custom = DateRange(ymd(picked.start), ymd(picked.end));
    });
    _load();
  }

  void _setType(ReportType t) {
    setState(() => _type = t);
    _load();
  }

  void _setPreset(_Preset p) {
    if (p == _Preset.custom) {
      _pickCustom();
      return;
    }
    setState(() => _preset = p);
    _load();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _export(Future<String> Function(AppLocalizations l, ReportResult r) job) async {
    final r = _result;
    if (r == null || _busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final path = await job(l, r);
      if (mounted) _toast(l.savedTo(path));
    } catch (e) {
      if (mounted) _toast(l.exportFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pdf({required bool print}) async {
    final r = _result;
    if (r == null || _busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final pdf = await buildPdf(l, r);
      String? saved;
      if (print) {
        await printPdf(pdf, r);
      } else {
        saved = await exportPdf(l, r, pdf);
      }
      if (!mounted) return;
      if (pdf.fontMissing && AppLocalizations.of(context).localeName == 'my') {
        _toast(l.pdfFontMissing);
      } else if (saved != null) {
        _toast(l.savedTo(saved));
      }
    } catch (e) {
      if (mounted) _toast(l.exportFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = _result;
    final canExport = r != null && !_busy;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              switch (widget.mode) {
                AppMode.bar => l.repTitle,
                AppMode.kitchen || AppMode.bbq || AppMode.juice || AppMode.pounded =>
                  '${locName(l, widget.mode.dept!)} · ${l.repTitle}',
                AppMode.wh => '${l.modeMainWh} · ${l.repTitle}',
                AppMode.staff => '${l.navStaff} · ${l.repTitle}',
              },
              style: Theme.of(context).textTheme.headlineMedium),
          Text(l.repSubtitle, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          const SizedBox(height: 12),
          ChipBar(children: [
            for (final t in switch (widget.mode) {
              AppMode.bar => ReportType.barTypes,
              AppMode.kitchen || AppMode.bbq || AppMode.juice || AppMode.pounded =>
                ReportType.kitchenTypes,
              AppMode.wh => ReportType.whTypes,
              AppMode.staff => ReportType.staffTypes,
            })
              PillChip(label: typeLabel(l, t), selected: _type == t, onTap: () => _setType(t)),
          ]),
          const SizedBox(height: 10),
          ChipBar(children: [
            if (_type != ReportType.stock) ...[
              PillChip(
                  label: l.rangeThisMonth,
                  selected: _preset == _Preset.thisMonth,
                  onTap: () => _setPreset(_Preset.thisMonth)),
              PillChip(
                  label: l.rangeLastMonth,
                  selected: _preset == _Preset.lastMonth,
                  onTap: () => _setPreset(_Preset.lastMonth)),
              PillChip(
                  label: _preset == _Preset.custom && _custom != null
                      ? '${_custom!.from} → ${_custom!.to}'
                      : l.rangeCustom,
                  selected: _preset == _Preset.custom,
                  onTap: () => _setPreset(_Preset.custom)),
            ],
            OutlinedButton.icon(
              onPressed: canExport ? () => _export(exportCsv) : null,
              icon: const Icon(Icons.table_chart_outlined),
              label: Text(l.exportCsv),
            ),
            OutlinedButton.icon(
              onPressed: canExport ? () => _pdf(print: false) : null,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(l.exportPdf),
            ),
            OutlinedButton.icon(
              onPressed: canExport ? () => _pdf(print: true) : null,
              icon: const Icon(Icons.print_outlined),
              label: Text(l.printReport),
            ),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: r == null
                ? const Center(child: CircularProgressIndicator())
                : _ReportBody(result: r),
          ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  final ReportResult result;
  const _ReportBody({required this.result});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = result;

    final cards = [
      for (final t in r.totals)
        _StatCard(
          label: colLabel(l, t.key),
          value: t.value is double ? percent(t.value.toDouble()) : ks(t.value.toInt()),
          color: t.key == ReportCol.profit && t.value < 0 ? AppColors.bad : AppColors.navy,
        ),
    ];

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 700;
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r.type == ReportType.stock)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(l.repStockNow, style: const TextStyle(color: AppColors.muted)),
              ),
            if (cards.isNotEmpty)
              wide
                  ? Row(children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(width: 14),
                        Expanded(child: cards[i]),
                      ],
                    ])
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (final card in cards) ...[card, const SizedBox(height: 10)],
                    ]),
            if (r.series.isNotEmpty) ...[
              const SizedBox(height: 14),
              _BarChart(series: r.series),
            ],
            const SizedBox(height: 14),
            _ResultTable(result: r),
          ],
        ),
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.label, required this.value, this.color = AppColors.navy});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple bar chart: one bar per day, drawn with plain widgets.
class _BarChart extends StatelessWidget {
  final List<DayValue> series;
  const _BarChart({required this.series});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final max = series.fold<int>(0, (m, d) => d.value > m ? d.value : m);
    const height = 150.0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(l.repSalesPerDay, style: Theme.of(context).textTheme.titleMedium)),
              Text(ks(max), style: const TextStyle(color: AppColors.muted)),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              height: height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final d in series)
                    Expanded(
                      child: Tooltip(
                        message: '${d.day}: ${ks(d.value)}',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: Container(
                            height: max == 0 ? 2 : (d.value / max * height).clamp(2.0, height),
                            decoration: BoxDecoration(
                              color: d.value == 0 ? AppColors.border : AppColors.teal,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(series.first.day.substring(5), style: const TextStyle(color: AppColors.muted)),
              Text(series.last.day.substring(5), style: const TextStyle(color: AppColors.muted)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _ResultTable extends StatelessWidget {
  final ReportResult result;
  const _ResultTable({required this.result});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = result;
    final title = r.type == ReportType.sales ? l.repTopProducts : typeLabel(l, r.type);

    if (r.rows.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: Text(l.repNoData, style: const TextStyle(color: AppColors.muted))),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingTextStyle: Theme.of(context).textTheme.labelSmall,
                dataTextStyle: const TextStyle(fontSize: 15, color: AppColors.navy),
                columnSpacing: 28,
                columns: [
                  for (final c in r.columns)
                    DataColumn(label: Text(colLabel(l, c)), numeric: c.numeric),
                ],
                rows: [
                  for (final row in r.rows)
                    DataRow(cells: [
                      for (var i = 0; i < r.columns.length; i++)
                        DataCell(Text(
                          cellText(l, row[i]),
                          style: _cellStyle(r.columns[i], row[i]),
                        )),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle? _cellStyle(ReportCol col, Object? v) {
    if (col == ReportCol.product) return const TextStyle(fontWeight: FontWeight.w700);
    if ((col == ReportCol.profit || col == ReportCol.countDiff) && v is int && v < 0) {
      return const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w700);
    }
    return null;
  }
}