import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../theme.dart';
import '../widgets.dart';
import 'backup_card.dart';
import 'sample_data_card.dart';

/// Language and PIN lock.
class GeneralView extends StatelessWidget {
  const GeneralView({super.key});

  Future<void> _pinFlow(BuildContext context, _PinMode mode) async {
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final labels = switch (mode) {
      _PinMode.create => [l.newPin, l.repeatPin],
      _PinMode.change => [l.currentPin, l.newPin, l.repeatPin],
      _PinMode.remove => [l.currentPin],
    };
    final title = switch (mode) {
      _PinMode.create => l.setPin,
      _PinMode.change => l.changePin,
      _PinMode.remove => l.removePin,
    };
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => _PinDialog(title: title, labels: labels),
    );
    if (values == null) return;

    try {
      switch (mode) {
        case _PinMode.create:
          if (values[0] != values[1]) {
            messenger.showSnackBar(SnackBar(content: Text(l.pinMismatch)));
            return;
          }
          await app.pin.setPin(values[0]);
          app.settings.pinEnabled.value = true;
          messenger.showSnackBar(SnackBar(content: Text(l.pinSaved)));
        case _PinMode.change:
          if (values[1] != values[2]) {
            messenger.showSnackBar(SnackBar(content: Text(l.pinMismatch)));
            return;
          }
          await app.pin.changePin(values[0], values[1]);
          messenger.showSnackBar(SnackBar(content: Text(l.pinSaved)));
        case _PinMode.remove:
          await app.pin.removePin(values[0]);
          app.settings.pinEnabled.value = false;
          messenger.showSnackBar(SnackBar(content: Text(l.pinRemoved)));
      }
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final label = Theme.of(context).textTheme.labelSmall;

    final language = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.language.toUpperCase(), style: label),
            const SizedBox(height: 10),
            ValueListenableBuilder<Locale?>(
              valueListenable: app.settings.locale,
              builder: (context, locale, _) {
                final code = locale?.languageCode ?? Localizations.localeOf(context).languageCode;
                return Wrap(spacing: 8, runSpacing: 8, children: [
                  PillChip(
                      label: 'English',
                      selected: code == 'en',
                      onTap: () => app.settings.setLocale('en')),
                  PillChip(
                      label: 'မြန်မာ',
                      selected: code == 'my',
                      onTap: () => app.settings.setLocale('my')),
                ]);
              },
            ),
          ],
        ),
      ),
    );

    final pin = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: ValueListenableBuilder<bool>(
          valueListenable: app.settings.pinEnabled,
          builder: (context, enabled, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.pinTitle.toUpperCase(), style: label),
              const SizedBox(height: 8),
              Text(enabled ? l.pinOnHint : l.pinOffHint,
                  style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 12),
              // buttons sit in one row and share the width equally
              Row(children: [
                if (!enabled)
                  Expanded(
                    child: _PinButton(
                        label: l.setPin,
                        filled: true,
                        onPressed: () => _pinFlow(context, _PinMode.create)),
                  )
                else ...[
                  Expanded(
                      child: _PinButton(
                          label: l.lockNow, filled: true, onPressed: app.settings.lockNow)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _PinButton(
                          label: l.changePin,
                          onPressed: () => _pinFlow(context, _PinMode.change))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _PinButton(
                          label: l.removePin,
                          onPressed: () => _pinFlow(context, _PinMode.remove))),
                ],
              ]),
              const SizedBox(height: 12),
              Text(l.pinWarning, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ],
          ),
        ),
      ),
    );

    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            language,
            const SizedBox(height: 14),
            pin,
            const SizedBox(height: 14),
            const BackupCard(),
            const SizedBox(height: 14),
            const SampleDataCard(),
          ],
        ),
      ),
    );
  }
}

enum _PinMode { create, change, remove }

class _PinDialog extends StatefulWidget {
  final String title;
  final List<String> labels;
  const _PinDialog({required this.title, required this.labels});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  late final List<TextEditingController> _ctrls =
      [for (final _ in widget.labels) TextEditingController()];

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _ctrls.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                TextField(
                  controller: _ctrls[i],
                  autofocus: i == 0,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: InputDecoration(labelText: widget.labels[i], counterText: ''),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, [for (final c in _ctrls) c.text]),
          child: Text(l.ok),
        ),
      ],
    );
  }
}

/// Same-size button for the PIN row; long (Burmese) labels shrink instead of wrapping.
class _PinButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onPressed;
  const _PinButton({required this.label, required this.onPressed, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final text = FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1));
    const size = Size.fromHeight(52);
    const pad = EdgeInsets.symmetric(horizontal: 8);
    return filled
        ? FilledButton(
            style: FilledButton.styleFrom(minimumSize: size, padding: pad),
            onPressed: onPressed,
            child: text)
        : OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: size, padding: pad),
            onPressed: onPressed,
            child: text);
  }
}