import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets.dart';
import 'kitchen_history_view.dart';
import 'kitchen_purchase_view.dart';
import 'kitchen_stock_view.dart';
import 'kitchen_transfer_history_view.dart';
import 'kitchen_transfer_view.dart';

/// Kitchen main warehouse: stock, new purchase, purchase history.
class KitchenWhPage extends StatefulWidget {
  const KitchenWhPage({super.key});

  @override
  State<KitchenWhPage> createState() => _KitchenWhPageState();
}

class _KitchenWhPageState extends State<KitchenWhPage> {
  int _tab = 0;
  int _version = 0;

  void _goToStock() => setState(() {
        _tab = 0;
        _version++;
      });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final titles = [
      (l.whTitle, l.kitchenWhSubtitle),
      (l.newPurchase, l.kitchenPurchaseHint),
      (l.kTransferTitle, l.kTransferHint),
      (l.purchaseHistory, l.purchaseHistoryHint),
      (l.tabTransfers, l.kTransfersHint),
    ];
    final Widget body = switch (_tab) {
      0 => KitchenStockView(key: ValueKey('kstock$_version')),
      1 => KitchenPurchaseView(onDone: _goToStock),
      2 => KitchenTransferView(onDone: _goToStock),
      3 => KitchenHistoryView(key: ValueKey('khist$_version')),
      _ => const KitchenTransferHistoryView(),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titles[_tab].$1, style: Theme.of(context).textTheme.headlineMedium),
          Text(titles[_tab].$2, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          const SizedBox(height: 12),
          ChipBar(children: [
            PillChip(label: l.whTabStock, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
            PillChip(label: l.whTabPurchase, selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
            PillChip(label: l.whTabTransfer, selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
            PillChip(label: l.purchaseHistory, selected: _tab == 3, onTap: () => setState(() => _tab = 3)),
            PillChip(label: l.tabTransfers, selected: _tab == 4, onTap: () => setState(() => _tab = 4)),
          ]),
          const SizedBox(height: 12),
          Expanded(child: body),
        ],
      ),
    );
  }
}