import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'kitchen_transfer_history_view.dart';
import 'loc_names.dart';

String _deptName(AppLocalizations l, KLoc loc) => locName(l, loc);

/// Stock of one department (Kitchen, BBQ, Juice, Pounded or Staff): what is there now, and what was transferred in
/// from the Main WH. Items shared by all stay in the Main WH, so they are not listed here.
class DeptStockPage extends StatefulWidget {
  final KLoc loc; // any department, or KLoc.staff
  const DeptStockPage({super.key, required this.loc});

  @override
  State<DeptStockPage> createState() => _DeptStockPageState();
}

class _DeptStockPageState extends State<DeptStockPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dept = _deptName(l, widget.loc);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$dept · ${_tab == 0 ? l.whTabStock : l.tabTransfers}',
            style: Theme.of(context).textTheme.headlineMedium),
        Text(_tab == 0 ? l.deptStockHint(dept) : l.deptReceivedHint,
            style: const TextStyle(color: AppColors.muted, fontSize: 15)),
        const SizedBox(height: 12),
        ChipBar(children: [
          PillChip(label: l.whTabStock, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
          PillChip(label: l.tabTransfers, selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
        ]),
        const SizedBox(height: 12),
        Expanded(
          child: _tab == 0
              ? _DeptStockView(loc: widget.loc)
              : KitchenTransferHistoryView(to: widget.loc),
        ),
      ]),
    );
  }
}

class _DeptStockView extends StatefulWidget {
  final KLoc loc;
  const _DeptStockView({required this.loc});

  @override
  State<_DeptStockView> createState() => _DeptStockViewState();
}

class _DeptStockViewState extends State<_DeptStockView> {
  List<KStockRow>? _rows;
  bool _started = false;

  int _milli(KStockRow r) => r.milliAt(widget.loc);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      AppScope.of(context).kitchenRepo.stockRows().then((r) {
        if (mounted) setState(() => _rows = [for (final x in r) if (_milli(x) != 0) x]);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dept = _deptName(l, widget.loc);
    final rows = _rows;
    if (rows == null) return const Center(child: CircularProgressIndicator());
    final value = rows.fold<int>(0, (s, r) => s + r.valueOf(_milli(r)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.stockValue.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${ks(value)} Ks',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.itemsInStock.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                Text('${rows.where((r) => _milli(r) > 0).length}',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      ]),
      Expanded(
        child: rows.isEmpty
            ? Center(
                child: Text(l.deptNoStock(dept),
                    textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)))
            : Card(
                child: ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: rows.length,
                  separatorBuilder: (context, i) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final m = _milli(r);
                    final empty = m <= 0;
                    return ListTile(
                      title: Text(r.item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${fmtMilli(m)} ${r.item.useUnit}',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: empty ? AppColors.bad : AppColors.navy)),
                          Text('${ks(r.valueOf(m))} Ks',
                              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    ]);
  }
}