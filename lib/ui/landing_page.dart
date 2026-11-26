import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';

/// The first screen after the PIN: the RISMS logo and the tiles, in three groups:
/// warehouses (Main WH, Bar), departments (Kitchen, BBQ, Juice, Pounded), then Staff and
/// Settings. A tile opens the matching module.
class LandingPage extends StatelessWidget {
  /// Open a module (mode) on one of its pages (0 = home / first page).
  final void Function(AppMode mode, int index) onOpen;

  /// Open the app-wide settings (language, PIN, backup, sample data).
  final VoidCallback onSettings;
  const LandingPage({super.key, required this.onOpen, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    final warehouses = <_TileData>[
      _TileData(l.modeMainWh, Icons.warehouse_outlined, () => onOpen(AppMode.wh, 0),
          subtitle: l.landingMainWhSub, filled: true),
      _TileData(l.modeBar, Icons.local_bar_outlined, () => onOpen(AppMode.bar, 0),
          subtitle: l.landingBarSub, filled: true),
    ];
    final departments = <_TileData>[
      _TileData(l.modeKitchen, Icons.restaurant_outlined, () => onOpen(AppMode.kitchen, 0)),
      _TileData(l.locBbq, Icons.outdoor_grill_outlined, () => onOpen(AppMode.bbq, 0)),
      _TileData(l.locJuice, Icons.local_drink_outlined, () => onOpen(AppMode.juice, 0)),
      _TileData(l.locPounded, Icons.blender_outlined, () => onOpen(AppMode.pounded, 0)),
    ];
    final others = <_TileData>[
      _TileData(l.navStaff, Icons.groups_outlined, () => onOpen(AppMode.staff, 0)),
      _TileData(l.navSettings, Icons.settings_outlined, onSettings),
    ];

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 700;
          final h = wide ? 120.0 : 104.0;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Center(
                    child: Image.asset(
                      'assets/images/risms_logo.png',
                      height: wide ? 200 : 140,
                      fit: BoxFit.contain,
                      semanticLabel: 'RISMS',
                      errorBuilder: (_, __, ___) => const Text('RISMS',
                          style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.navy)),
                    ),
                  ),
                  SizedBox(height: wide ? 16 : 8),
                  _Heading(l.landingWarehouses),
                  _Grid(warehouses, height: h),
                  const _Rule(),
                  _Heading(l.landingDepartments),
                  _Grid(departments, height: h),
                  const _Rule(),
                  _Grid(others, height: h),
                ]),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text.toUpperCase(),
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .6, color: AppColors.muted)),
      );
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) =>
      const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(height: 1));
}

class _Grid extends StatelessWidget {
  final List<_TileData> tiles;
  final double height;
  const _Grid(this.tiles, {required this.height});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var i = 0; i < tiles.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            Expanded(child: _Tile(tiles[i], height: height)),
            const SizedBox(width: 12),
            Expanded(
                child: i + 1 < tiles.length
                    ? _Tile(tiles[i + 1], height: height)
                    : const SizedBox.shrink()),
          ]),
        ),
    ]);
  }
}

class _TileData {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final String? subtitle;
  final bool filled;
  const _TileData(this.label, this.icon, this.onTap, {this.subtitle, this.filled = false});
}

class _Tile extends StatelessWidget {
  final _TileData data;
  final double height;
  const _Tile(this.data, {required this.height});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: data.filled ? AppColors.tealSoft : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: data.onTap,
        child: SizedBox(
          height: height,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: data.filled ? Colors.transparent : AppColors.tealSoft, shape: BoxShape.circle),
              child: Icon(data.icon, color: AppColors.teal, size: 26),
            ),
            const SizedBox(height: 8),
            Text(data.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
            if (data.subtitle != null)
              Text(data.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.teal)),
          ]),
        ),
      ),
    );
  }
}