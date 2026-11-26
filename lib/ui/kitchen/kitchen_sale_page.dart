import 'package:flutter/material.dart';

import '../../core/kitchen/kitchen_models.dart';
import '../../l10n/app_localizations.dart';
import '../widgets.dart';
import 'kitchen_new_sale_view.dart';
import 'kitchen_sale_history_view.dart';

/// Kitchen "Sale": sell dishes (their recipe is used up automatically) and look back.
class KitchenSalePage extends StatefulWidget {
  /// Fixes the section (BBQ mode); null = both sections.
  final KLoc? section;
  const KitchenSalePage({super.key, this.section});

  @override
  State<KitchenSalePage> createState() => _KitchenSalePageState();
}

class _KitchenSalePageState extends State<KitchenSalePage> {
  int _tab = 0;
  int _version = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (MediaQuery.sizeOf(context).width >= 700) ...[
          Text([l.saleTabNew, l.tabHistory][_tab], style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
        ],
        ChipBar(children: [
          PillChip(label: l.saleTabNew, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
          PillChip(label: l.tabHistory, selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
        ]),
        const SizedBox(height: 12),
        Expanded(
          child: _tab == 0
              ? KitchenNewSaleView(key: ValueKey('knew$_version'), only: widget.section, onSaved: () => setState(() => _version++))
              : KitchenSaleHistoryView(key: ValueKey('ksales$_version'), section: widget.section),
        ),
      ]),
    );
  }
}