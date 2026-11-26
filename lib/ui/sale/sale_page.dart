import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../widgets.dart';
import '../history/history_view.dart';
import 'daily_count_view.dart';
import 'new_sale_view.dart';

/// The "Sale" section: selling at the bar, and counting Sale stock at the end of the day.
class SalePage extends StatefulWidget {
  const SalePage({super.key});

  @override
  State<SalePage> createState() => _SalePageState();
}

class _SalePageState extends State<SalePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (MediaQuery.sizeOf(context).width >= 700) ...[
            Text([l.saleTabNew, l.countTitle, l.tabHistory][_tab],
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
          ],
          ChipBar(children: [
            PillChip(label: l.saleTabNew, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
            PillChip(label: l.saleTabCount, selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
            PillChip(label: l.tabHistory, selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: switch (_tab) {
              0 => const NewSaleView(),
              1 => const DailyCountView(),
              _ => const HistoryView(key: ValueKey('sales-history'), sales: true),
            },
          ),
        ],
      ),
    );
  }
}