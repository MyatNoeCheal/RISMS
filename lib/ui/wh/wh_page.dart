import 'package:flutter/material.dart';

import '../../core/ledger/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../history/history_view.dart';
import '../sale/daily_count_view.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bar_transfer_history_view.dart';
import 'purchase_view.dart';
import 'transfer_view.dart';
import 'wh_stock_view.dart';

/// The "WH" (warehouse) section: stock overview, purchases, transfers to Sale, WH count.
class WhPage extends StatefulWidget {
  const WhPage({super.key});

  @override
  State<WhPage> createState() => _WhPageState();
}

class _WhPageState extends State<WhPage> {
  int _tab = 0;
  int _version = 0; // bumped after a change so the stock overview reloads

  void _goToStock() => setState(() {
        _tab = 0;
        _version++;
      });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final titles = [
      (l.whTitle, l.whSubtitle),
      (l.newPurchase, l.stockGoesIntoWh),
      (l.transferTitle, l.transferHint),
      (l.whTabCount, l.whCountSubtitle),
      (l.purchaseHistory, l.purchaseHistoryHint),
      (l.tabTransfers, l.kTransfersHint),
    ];
    final Widget body = switch (_tab) {
      0 => WhStockView(key: ValueKey('stock$_version')),
      1 => PurchaseView(onDone: _goToStock),
      2 => TransferView(onDone: _goToStock),
      3 => const DailyCountView(initialLoc: Loc.wh, showLocationChips: false),
      4 => HistoryView(key: ValueKey('purchase-history$_version'), sales: false),
      _ => const BarTransferHistoryView(),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titles[_tab].$1, style: Theme.of(context).textTheme.headlineMedium),
          Text(titles[_tab].$2, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          const SizedBox(height: 12),
          ChipBar(
            children: [
              PillChip(label: l.whTabStock, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
              PillChip(label: l.whTabPurchase, selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
              PillChip(label: l.whTabTransfer, selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
              PillChip(label: l.whTabCount, selected: _tab == 3, onTap: () => setState(() => _tab = 3)),
              PillChip(label: l.purchaseHistory, selected: _tab == 4, onTap: () => setState(() => _tab = 4)),
              PillChip(label: l.tabTransfers, selected: _tab == 5, onTap: () => setState(() => _tab = 5)),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: body),
        ],
      ),
    );
  }
}