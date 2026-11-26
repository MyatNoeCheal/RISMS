import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../app_settings.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';

/// Covers the app with a PIN pad when a PIN is set: at start, after the app was in the
/// background, and when the owner taps "Lock now". The app underneath keeps its state.
class LockGate extends StatefulWidget {
  final AppSettings settings;
  final Widget child;
  const LockGate({super.key, required this.settings, required this.child});

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  late bool _locked = widget.settings.pinEnabled.value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.pinEnabled.addListener(_pinChanged);
    widget.settings.lockRequests.addListener(_lockRequested);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.settings.pinEnabled.removeListener(_pinChanged);
    widget.settings.lockRequests.removeListener(_lockRequested);
    super.dispose();
  }

  void _pinChanged() {
    if (!widget.settings.pinEnabled.value && _locked) setState(() => _locked = false);
  }

  void _lockRequested() {
    if (widget.settings.pinEnabled.value) setState(() => _locked = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused || state == AppLifecycleState.hidden) &&
        widget.settings.pinEnabled.value) {
      setState(() => _locked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ExcludeFocus(excluding: _locked, child: widget.child),
        if (_locked)
          Positioned.fill(child: _PinPad(onUnlocked: () => setState(() => _locked = false))),
      ],
    );
  }
}

class _PinPad extends StatefulWidget {
  final VoidCallback onUnlocked;
  const _PinPad({required this.onUnlocked});

  @override
  State<_PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<_PinPad> {
  String _entry = '';
  bool _wrong = false;
  bool _busy = false;

  void _digit(String d) {
    if (_entry.length >= 8) return;
    setState(() {
      _entry += d;
      _wrong = false;
    });
  }

  void _delete() {
    if (_entry.isEmpty) return;
    setState(() {
      _entry = _entry.substring(0, _entry.length - 1);
      _wrong = false;
    });
  }

  Future<void> _submit() async {
    if (_entry.isEmpty || _busy) return;
    _busy = true;
    final ok = await AppScope.of(context).pin.verify(_entry);
    _busy = false;
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
    } else {
      setState(() {
        _entry = '';
        _wrong = true;
      });
    }
  }

  Widget _key(String label, VoidCallback onTap, {bool primary = false}) {
    // digits are big; words (Del, Unlock) are smaller and always stay on one line
    final style = TextStyle(
        fontSize: label.length > 1 ? 15 : 22,
        fontWeight: FontWeight.w800,
        color: primary ? Colors.white : AppColors.navy);
    final text = FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: style, maxLines: 1));
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 62,
          child: primary
              ? FilledButton(onPressed: onTap, child: text)
              : OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    side: const BorderSide(color: AppColors.borderStrong),
                  ),
                  child: text,
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: AppColors.cream,
      child: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 40, color: AppColors.navy),
                  const SizedBox(height: 10),
                  Text(l.enterPin,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 24,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _entry.length; i++)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: CircleAvatar(radius: 7, backgroundColor: AppColors.navy),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 28,
                    child: _wrong
                        ? Text(l.ruleWrongPin, style: const TextStyle(color: AppColors.bad))
                        : null,
                  ),
                  for (final keys in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ])
                    Row(children: [for (final k in keys) _key(k, () => _digit(k))]),
                  Row(children: [
                    _key(l.keyDel, _delete),
                    _key('0', () => _digit('0')),
                    _key(l.unlock, _submit, primary: true),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}