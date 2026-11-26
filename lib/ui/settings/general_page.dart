import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'general_view.dart';

/// App-wide settings (language, PIN lock, backup, sample data). Opened from the main menu;
/// it is shared by every department, so it no longer lives inside Bar, Kitchen or BBQ.
class GeneralSettingsPage extends StatelessWidget {
  final VoidCallback onBack;
  const GeneralSettingsPage({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                IconButton(
                  tooltip: l.landingMenu,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: onBack,
                ),
                Text(l.navSettings, style: Theme.of(context).textTheme.headlineMedium),
              ]),
              const SizedBox(height: 8),
              const Expanded(
                child: Padding(padding: EdgeInsets.only(left: 12), child: GeneralView()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}