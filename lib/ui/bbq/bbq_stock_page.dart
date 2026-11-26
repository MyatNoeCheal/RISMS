import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../kitchen/kitchen_transfer_history_view.dart';
import '../theme.dart';
import '../widgets.dart';

/// BBQ stock: what is in BBQ now, and what was transferred in from the Kitchen main WH.
class BbqStockPage extends StatefulWidget {
  const BbqStockPage({super.key});

  @override
  State<BbqStockPage> createState() => _BbqStockPageState();
}

class _BbqStockPageState extends State<BbqStockPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${l.locBbq} · ${_tab == 0 ? l.whTabStock : l.tabTransfers}',
            style: Theme.of(context).textTheme.headlineMedium),
        Text(_tab == 0 ? l.bbqStockHint : l.bbqReceivedHint,
            style: const TextStyle(color: AppColors.muted, fontSize: 15)),
        const SizedBox(height: 12),
        ChipBar(children: [
          PillChip(label: l.whTabStock, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
          PillChip(label: l.tabTransfers, selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
        ]),
        const SizedBox(height: 12),
        Expanded(
          child: _tab == 0 ? const _BbqStockView() : const KitchenTransferHistoryView(to: KLoc.bbq),
        ),
      ]),
    );
  }
}

class _BbqStockView extends StatefulWidget {
  const _BbqStockView();

  @override
  State<_BbqStockView> createState() => _BbqStockViewState();
}

class _BbqStockViewState extends State<_BbqStockView> {
  List<KStockRow>? _rows;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      AppScope.of(context).kitchenRepo.stockRows().then((r) {
        if (mounted) setState(() => _rows = [for (final x in r) if (x.bbqMilli != 0) x]);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = _rows;
    if (rows == null) return const Center(child: CircularProgressIndicator());
    final value = rows.fold<int>(0, (s, r) => s + r.valueOf(r.bbqMilli));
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
                Text('${rows.where((r) => r.bbqMilli > 0).length}',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      ]),
      Expanded(
        child: rows.isEmpty
            ? Center(child: Text(l.bbqNoStock, style: const TextStyle(color: AppColors.muted)))
            : Card(
                child: ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: rows.length,
                  separatorBuilder: (context, i) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final empty = r.bbqMilli <= 0;
                    return ListTile(
                      title: Text(r.item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${fmtMilli(r.bbqMilli)} ${r.item.useUnit}',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: empty ? AppColors.bad : AppColors.navy)),
                          Text('${ks(r.valueOf(r.bbqMilli))} Ks',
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