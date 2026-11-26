import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../app_settings.dart';
import '../l10n/app_localizations.dart';
import '../core/kitchen/kitchen_models.dart';
import 'kitchen/dept_stock_page.dart';
import 'kitchen/kitchen_home_page.dart';
import 'kitchen/loc_names.dart';
import 'kitchen/kitchen_sale_page.dart';
import 'kitchen/staff/staff_page.dart';
import 'kitchen/kitchen_wh_page.dart';
import 'home/home_page.dart';
import 'landing_page.dart';
import 'reports/reports_page.dart';
import 'sale/sale_page.dart';
import 'settings/general_page.dart';
import 'settings/settings_page.dart';
import 'wh/wh_page.dart';
import 'theme.dart';

/// Navigation frame. Wide screens (tablet) get the dark side rail from the mockups;
/// narrow screens (phone) get a bottom navigation bar. Pages are placeholders for now.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _landing = true; // the logo and tiles page that follows the PIN
  bool _general = false; // app-wide settings, opened from the main menu

  void _open(AppMode mode, int index) {
    setState(() {
      _index = index;
      _landing = false;
      _general = false;
    });
    AppScope.of(context).settings.setMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    if (_general) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _general = false);
        },
        child: GeneralSettingsPage(onBack: () => setState(() => _general = false)),
      );
    }
    if (_landing) {
      return LandingPage(onOpen: _open, onSettings: () => setState(() => _general = true));
    }
    return PopScope(
      canPop: false, // Back returns to the tiles page instead of leaving the app
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _landing = true);
      },
      child: ValueListenableBuilder<AppMode>(
        valueListenable: settings.mode,
        builder: (context, mode, _) => _frame(context, mode, settings),
      ),
    );
  }

  Widget _frame(BuildContext context, AppMode mode, AppSettings settings) {
    final l = AppLocalizations.of(context);
    final staff = mode == AppMode.staff;
    final wh = mode == AppMode.wh;
    String modeName(AppMode m) => switch (m) {
          AppMode.bar => l.modeBar,
          AppMode.kitchen => l.modeKitchen,
          AppMode.bbq => l.locBbq,
          AppMode.juice => l.locJuice,
          AppMode.pounded => l.locPounded,
          AppMode.staff => l.navStaff,
          AppMode.wh => l.modeMainWh,
        };
    // Bar, Kitchen, BBQ: Home, stock, Sale, Reports, Manage. Main WH and Staff are shorter.
    final items = staff
        ? [l.navStaff, l.navReports]
        : wh
            ? [l.navWh, l.navReports, l.navManage]
            : [
                l.navHome,
                mode == AppMode.bar ? l.navWh : l.whTabStock, // Bar keeps its own WH
                l.navSale,
                l.navReports,
                l.navManage,
              ];
    final icons = staff
        ? [Icons.groups_outlined, Icons.bar_chart_outlined]
        : wh
            ? [Icons.warehouse_outlined, Icons.bar_chart_outlined, Icons.inventory_2_outlined]
            : [
                Icons.dashboard_outlined,
                Icons.warehouse_outlined,
                Icons.shopping_bag_outlined,
                Icons.bar_chart_outlined,
                Icons.inventory_2_outlined,
              ];
    final Widget page = switch (mode) {
      AppMode.staff => switch (_index) {
          0 => const StaffPage(),
          _ => const ReportsPage(mode: AppMode.staff),
        },
      AppMode.wh => switch (_index) {
          0 => const KitchenWhPage(),
          1 => const ReportsPage(mode: AppMode.wh),
          _ => const SettingsPage(),
        },
      AppMode.kitchen || AppMode.bbq || AppMode.juice || AppMode.pounded => switch (_index) {
          0 => KitchenHomePage(section: mode.dept!, onGo: (i) => setState(() => _index = i)),
          1 => DeptStockPage(loc: mode.dept!),
          2 => KitchenSalePage(section: mode.dept!),
          3 => ReportsPage(mode: mode),
          _ => const SettingsPage(),
        },
      AppMode.bar => switch (_index) {
          0 => HomePage(onGo: (i) => setState(() => _index = i)),
          1 => const WhPage(),
          2 => const SalePage(),
          3 => const ReportsPage(),
          _ => const SettingsPage(),
        },
    };
    // A different key per mode so Bar and Kitchen screens never share state.
    final Widget body = KeyedSubtree(key: ValueKey('${mode.name}$_index'), child: page);

    // Inside a department only that department is shown; the apps button goes back to the
    // main menu to pick another one.
    final railSwitcher = Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: l.landingMenu,
          icon: const Icon(Icons.apps_rounded, color: AppColors.accent),
          onPressed: () => setState(() => _landing = true),
        ),
        SizedBox(
          width: 88,
          child: Text(modeName(mode),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      ]),
    );

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 700;
      if (wide) {
        return Scaffold(
          body: Row(children: [
            NavigationRail(
              backgroundColor: AppColors.navy,
              leading: railSwitcher,
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelType: NavigationRailLabelType.all,
              minWidth: 96,
              indicatorColor: AppColors.accent,
              selectedLabelTextStyle:
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              unselectedLabelTextStyle: const TextStyle(color: Color(0xFFD9C6D6)),
              selectedIconTheme: const IconThemeData(color: AppColors.navy),
              unselectedIconTheme: const IconThemeData(color: Color(0xFFD9C6D6)),
              destinations: [
                for (var i = 0; i < items.length; i++)
                  NavigationRailDestination(icon: Icon(icons[i]), label: Text(items[i])),
              ],
            ),
            Expanded(child: body),
          ]),
        );
      }
      return Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                IconButton(
                  tooltip: l.landingMenu,
                  icon: const Icon(Icons.apps_rounded),
                  onPressed: () => setState(() => _landing = true),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(modeName(mode),
                      overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                ),
              ]),
            ),
            Expanded(child: body),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (var i = 0; i < items.length; i++)
              NavigationDestination(icon: Icon(icons[i]), label: items[i]),
          ],
        ),
      );
    });
  }
}