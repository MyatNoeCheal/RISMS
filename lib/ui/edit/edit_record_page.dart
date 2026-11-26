import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../format.dart';
import '../theme.dart';

/// One line of a record being edited. [qty] is in units, or thousandths when the page is
/// in [EditRecordPage.milli] mode.
class EditSeed {
  final int id;
  final String name;
  final String unit;
  final int qty;
  final int price;
  const EditSeed(this.id, this.name, this.unit, this.qty, [this.price = 0]);
}

/// An item that can be added to the record while editing.
class EditChoice {
  final int id;
  final String name;
  final String unit;
  final int price;
  const EditChoice(this.id, this.name, this.unit, [this.price = 0]);
}

class _Row {
  final int id;
  final String name;
  final String unit;
  final TextEditingController qty;
  final TextEditingController price;
  _Row(this.id, this.name, this.unit, String q, String p)
      : qty = TextEditingController(text: q),
        price = TextEditingController(text: p);
}

/// Edit a saved purchase, sale or transfer: change quantities and prices, remove lines, add
/// items. The caller's [onSave] does the real work and throws a [RuleException] when the
/// stock rules refuse; the message is shown here and nothing is changed.
class EditRecordPage extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<EditSeed> seeds;
  final bool milli;
  final bool showPrice;
  final String priceLabel;

  /// Only the first line can be changed in quantity; no lines can be added or removed
  /// (a transfer).
  final bool fixedLines;
  final String? initialNote;
  final bool showNote;
  final Widget? extra;
  final Future<List<EditChoice>> Function()? loadChoices;
  final Future<void> Function(List<EditSeed> lines, String? note) onSave;

  const EditRecordPage({
    super.key,
    required this.title,
    required this.seeds,
    required this.onSave,
    this.subtitle,
    this.milli = false,
    this.showPrice = false,
    this.priceLabel = '',
    this.fixedLines = false,
    this.initialNote,
    this.showNote = true,
    this.extra,
    this.loadChoices,
  });

  @override
  State<EditRecordPage> createState() => _EditRecordPageState();
}

class _EditRecordPageState extends State<EditRecordPage> {
  late final List<_Row> _rows = [
    for (final s in widget.seeds)
      _Row(s.id, s.name, s.unit, widget.milli ? editMilli(s.qty) : '${s.qty}', '${s.price}'),
  ];
  late final _note = TextEditingController(text: widget.initialNote ?? '');
  bool _saving = false;
  String? _error;

  int? _qtyOf(_Row r) =>
      widget.milli ? parseMilli(r.qty.text) : int.tryParse(r.qty.text.replaceAll(',', '').trim());

  int _priceOf(_Row r) => int.tryParse(r.price.text.replaceAll(',', '').trim()) ?? -1;

  int get _total {
    var t = 0;
    for (final r in _rows) {
      final q = _qtyOf(r) ?? 0;
      final p = _priceOf(r);
      if (p < 0) continue;
      t += widget.milli ? lineTotal(q, p) : q * p;
    }
    return t;
  }

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final load = widget.loadChoices;
    if (load == null) return;
    final all = await load();
    if (!mounted) return;
    final used = _rows.map((r) => r.id).toSet();
    final choices = [for (final c in all) if (!used.contains(c.id)) c];
    final picked = await showDialog<EditChoice>(
      context: context,
      builder: (ctx) => _PickDialog(title: l.pickAnItem, choices: choices),
    );
    if (picked == null) return;
    setState(() => _rows.add(_Row(picked.id, picked.name, picked.unit, '', '${picked.price}')));
  }

  Future<void> _save() async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    final lines = <EditSeed>[];
    for (final r in _rows) {
      final q = _qtyOf(r);
      final p = widget.showPrice ? _priceOf(r) : 0;
      if (q == null || q < 1) {
        setState(() => _error = l.ruleInvalidQuantity);
        return;
      }
      if (p < 0 && widget.showPrice) {
        setState(() => _error = l.ruleInvalidPrice);
        return;
      }
      lines.add(EditSeed(r.id, r.name, r.unit, q, p));
    }
    if (lines.isEmpty) {
      setState(() => _error = l.ruleNoItems);
      return;
    }
    final nav = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final note = _note.text.trim();
      await widget.onSave(lines, note.isEmpty ? null : note);
      if (!mounted) return;
      nav.pop(true);
    } on RuleException catch (e) {
      if (mounted) setState(() => _error = ruleMessage(l, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _note.dispose();
    for (final r in _rows) {
      r.qty.dispose();
      r.price.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (widget.subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(widget.subtitle!, style: const TextStyle(color: AppColors.muted)),
                ),
              for (final r in _rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        if (r.unit.isNotEmpty)
                          Text(r.unit, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                      ]),
                    ),
                    SizedBox(
                      width: 100,
                      child: TextField(
                        controller: r.qty,
                        textAlign: TextAlign.right,
                        keyboardType: TextInputType.numberWithOptions(decimal: widget.milli),
                        decoration: InputDecoration(labelText: l.editQty),
                        onChanged: (_) => setState(() => _error = null),
                      ),
                    ),
                    if (widget.showPrice) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: r.price,
                          textAlign: TextAlign.right,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                              labelText: widget.priceLabel.isEmpty ? l.editPrice : widget.priceLabel),
                          onChanged: (_) => setState(() => _error = null),
                        ),
                      ),
                    ],
                    if (!widget.fixedLines)
                      IconButton(
                        tooltip: l.editRemoveLine,
                        icon: const Icon(Icons.close),
                        onPressed: _rows.length <= 1 ? null : () => setState(() => _rows.remove(r)),
                      ),
                  ]),
                ),
              if (!widget.fixedLines && widget.loadChoices != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(onPressed: _add, child: Text(l.foodAddItem)),
                ),
              if (widget.extra != null) ...[const SizedBox(height: 12), widget.extra!],
              if (widget.showNote) ...[
                const SizedBox(height: 16),
                TextField(
                    controller: _note,
                    decoration: InputDecoration(labelText: l.note, hintText: l.optional)),
              ],
              if (widget.showPrice) ...[
                const Divider(height: 28),
                Row(children: [
                  Expanded(child: Text(l.total, style: const TextStyle(fontWeight: FontWeight.w800))),
                  Text('${ks(_total)} Ks', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                ]),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!, style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w600)),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _saving ? null : _save, child: Text(l.editSaveChanges)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PickDialog extends StatefulWidget {
  final String title;
  final List<EditChoice> choices;
  const _PickDialog({required this.title, required this.choices});

  @override
  State<_PickDialog> createState() => _PickDialogState();
}

class _PickDialogState extends State<_PickDialog> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = [
      for (final c in widget.choices)
        if (_q.isEmpty || c.name.toLowerCase().contains(_q.toLowerCase())) c
    ];
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        height: 420,
        child: Column(children: [
          TextField(
            decoration: InputDecoration(hintText: l.searchItem, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(children: [
              for (final c in shown)
                ListTile(
                  title: Text(c.name),
                  subtitle: c.unit.isEmpty ? null : Text(c.unit),
                  onTap: () => Navigator.pop(context, c),
                ),
            ]),
          ),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))],
    );
  }
}