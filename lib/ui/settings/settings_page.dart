import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../kitchen/loc_names.dart';
import '../theme.dart';
import '../widgets.dart';
import 'kitchen_items_view.dart';
import '../../core/kitchen/kitchen_models.dart';
import 'kitchen_menu_view.dart';
import 'named_list_view.dart';
import 'products_view.dart';

/// Product management of one department: add, edit and remove its products, items,
/// menu and suppliers. App-wide settings (language, PIN, backup) are on the main menu.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mode = AppScope.of(context).settings.mode.value;
    final staff = mode == AppMode.staff;

    Widget suppliers() => NamedListView(
          key: const ValueKey('suppliers'),
          load: (s) => s.supplierRows(),
          add: (s, name) => s.addSupplier(name),
          rename: (s, id, name) => s.renameSupplier(id, name),
          setActive: (s, id, active) => s.setSupplierActive(id, active),
          delete: (s, id) => s.deleteSupplier(id),
          addLabel: l.addSupplierBtn,
          nameLabel: l.supplierName,
          newTitle: l.newSupplier,
          countText: (l, n) => l.purchasesCount(n),
        );

    final tabs = <(String, Widget Function())>[
      if (staff) ...[
        // Staff has nothing to manage here: employees live on the Staff page itself
      ] else if (mode == AppMode.wh) ...[
        // The Main WH owns the items every department draws from, and the suppliers.
        (l.tabWhItems, () => const KitchenItemsView()),
        (l.tabSuppliers, suppliers),
      ] else if (mode.dept != null) ...[
        // Kitchen, BBQ, Juice, Pounded: each manages its own menu and recipes
        (l.tabMenu, () => KitchenMenuView(section: mode.dept)),
      ] else ...[
        (l.tabProducts, () => const ProductsView()),
        (
          l.tabCategories,
          () => NamedListView(
                key: const ValueKey('categories'),
                load: (s) => s.categoryRows(),
                add: (s, name) => s.addCategory(name),
                rename: (s, id, name) => s.renameCategory(id, name),
                setActive: (s, id, active) => s.setCategoryActive(id, active),
                delete: (s, id) => s.deleteCategory(id),
                addLabel: l.addCategoryBtn,
                nameLabel: l.categoryName,
                newTitle: l.newCategory,
              )
        ),
        (
          l.tabSizes,
          () => NamedListView(
                key: const ValueKey('sizes'),
                load: (s) => s.sizeRows(),
                add: (s, name) => s.addSize(name),
                rename: (s, id, name) => s.renameSize(id, name),
                setActive: (s, id, active) => s.setSizeActive(id, active),
                delete: (s, id) => s.deleteSize(id),
                addLabel: l.addSizeBtn,
                nameLabel: l.sizeName,
                newTitle: l.newSize,
              )
        ),
        (l.tabSuppliers, suppliers),
      ],
    ];
    if (tabs.isEmpty) return const SizedBox.shrink();
    final tab = _tab < tabs.length ? _tab : 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${staff ? l.navStaff : mode == AppMode.wh ? l.modeMainWh : mode.dept != null ? locName(l, mode.dept!) : l.modeBar} · ${l.manageTitle}',
              style: Theme.of(context).textTheme.headlineMedium),
          Text(l.manageSubtitle, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          const SizedBox(height: 12),
          if (tabs.length > 1) ...[
            ChipBar(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  PillChip(label: tabs[i].$1, selected: tab == i, onTap: () => setState(() => _tab = i)),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Expanded(child: tabs[tab].$2()),
        ],
      ),
    );
  }
}