import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/ledger/ledger.dart';
import '../../core/services/inventory_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../theme.dart';
import '../widgets.dart';

/// End-of-day count: table of products on the left, number keypad on the right.
class DailyCountView extends StatefulWidget {
  final Loc initialLoc;
  final bool showLocationChips;
  const DailyCountView({super.key, this.initialLoc = Loc.sale, this.showLocationChips = true});

  @override
  State<DailyCountView> createState() => _DailyCountViewState();
}

class _DailyCountViewState extends State<DailyCountView> {
  late Loc _loc = widget.initialLoc;
  late final String _day = ymd(DateTime.now());
  List<CountRow> _rows = const [];
  final Map<int, String> _entry = {}; // product id -> digits typed so far
  int? _selected;
  bool _started = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final rows = await app.inventory.countSheet(_day, _loc);
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _entry.clear();
      for (final r in rows) {
        if (r.physical != null) _entry[r.productId] = '${r.physical}';
      }
      _selected = rows.isEmpty
          ? null
          : rows.firstWhere((r) => r.physical == null, orElse: () => rows.first).productId;
    });
  }

  void _setLoc(Loc loc) {
    if (loc == _loc) return;
    _loc = loc;
    _load();
  }

  CountRow? get _current {
    for (final r in _rows) {
      if (r.productId == _selected) return r;
    }
    return null;
  }

  void _digit(String d) {
    final id = _selected;
    if (id == null) return;
    final cur = _entry[id] ?? '';
    if (cur.length >= 5) return;
    setState(() => _entry[id] = cur == '0' ? d : '$cur$d');
  }

  void _delete() {
    final id = _selected;
    if (id == null) return;
    final cur = _entry[id] ?? '';
    if (cur.isEmpty) return;
    setState(() {
      final next = cur.substring(0, cur.length - 1);
      if (next.isEmpty) {
        _entry.remove(id);
      } else {
        _entry[id] = next;
      }
    });
  }

  void _next() {
    final i = _rows.indexWhere((r) => r.productId == _selected);
    if (i >= 0 && i < _rows.length - 1) {
      setState(() => _selected = _rows[i + 1].productId);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final physical = {for (final e in _entry.entries) e.key: int.parse(e.value)};
    setState(() => _saving = true);
    try {
      final res = await app.inventory.saveCount(day: _day, location: _loc, physical: physical);
      messenger.showSnackBar(SnackBar(content: Text(l.countSaved(res.saved, res.withDifference))));
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    await _load();
  }

  int? _typed(CountRow r) {
    final s = _entry[r.productId];
    return (s == null || s.isEmpty) ? null : int.parse(s);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    var counted = 0;
    var diffs = 0;
    for (final r in _rows) {
      final v = _typed(r);
      if (v == null) continue;
      counted++;
      if (v != r.figures.expected) diffs++;
    }

    final header = Row(
      children: [
        Expanded(
          child: Text(
            l.countSummary(_day, counted, _rows.length, diffs),
            style: const TextStyle(color: AppColors.muted, fontSize: 15),
          ),
        ),
        if (widget.showLocationChips) ...[
          PillChip(label: l.locSale, selected: _loc == Loc.sale, onTap: () => _setLoc(Loc.sale)),
          const SizedBox(width: 8),
          PillChip(label: l.locWh, selected: _loc == Loc.wh, onTap: () => _setLoc(Loc.wh)),
        ],
      ],
    );

    final table = _CountTable(
      rows: _rows,
      selected: _selected,
      typed: _typed,
      onSelect: (id) => setState(() => _selected = id),
    );

    final keypad = _KeypadPanel(
      row: _current,
      typed: _current == null ? null : _typed(_current!),
      saving: _saving,
      onDigit: _digit,
      onDelete: _delete,
      onNext: _next,
      onSave: _save,
    );

    return Column(
      children: [
        header,
        const SizedBox(height: 12),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            if (c.maxWidth >= 900) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: table),
                  const SizedBox(width: 16),
                  SizedBox(width: 380, child: keypad),
                ],
              );
            }
            return Column(
              children: [
                Expanded(flex: 2, child: table),
                const SizedBox(height: 12),
                Expanded(flex: 3, child: keypad),
              ],
            );
          }),
        ),
      ],
    );
  }
}

class _CountTable extends StatelessWidget {
  final List<CountRow> rows;
  final int? selected;
  final int? Function(CountRow) typed;
  final void Function(int id) onSelect;
  const _CountTable({
    required this.rows,
    required this.selected,
    required this.typed,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.labelSmall;
    Widget cell(Widget child, {double width = 84}) =>
        SizedBox(width: width, child: Align(alignment: Alignment.centerRight, child: child));

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(l.colProduct, style: label)),
                cell(Text(l.colExpected, style: label), width: 96),
                cell(Text(l.colPhysical, style: label), width: 96),
                cell(Text(l.colDiff, style: label), width: 64),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (context, i) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = rows[i];
                  final v = typed(r);
                  final expected = r.figures.expected;
                  final diff = v == null ? null : v - expected;
                  final isSel = r.productId == selected;
                  const dash = Text('—', style: TextStyle(color: AppColors.muted));
                  return InkWell(
                    onTap: () => onSelect(r.productId),
                    child: Container(
                      color: isSel ? AppColors.tealSoft : null,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(r.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 16, fontWeight: FontWeight.w700)),
                                ),
                                if (r.stale)
                                  Tooltip(
                                    message: l.countStale,
                                    child: const Padding(
                                      padding: EdgeInsets.only(left: 6),
                                      child: Icon(Icons.warning_amber_rounded,
                                          size: 18, color: AppColors.warn),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          cell(Text('$expected', style: const TextStyle(fontSize: 16)), width: 96),
                          cell(
                            v == null
                                ? dash
                                : Text('$v',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: isSel ? FontWeight.w800 : FontWeight.w400)),
                            width: 96,
                          ),
                          cell(
                            diff == null
                                ? dash
                                : Text(
                                    diff == 0 ? '0' : (diff > 0 ? '+$diff' : '−${diff.abs()}'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: diff == 0 ? AppColors.ok : AppColors.bad,
                                    ),
                                  ),
                            width: 64,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeypadPanel extends StatelessWidget {
  final CountRow? row;
  final int? typed;
  final bool saving;
  final void Function(String) onDigit;
  final VoidCallback onDelete;
  final VoidCallback onNext;
  final VoidCallback onSave;
  const _KeypadPanel({
    required this.row,
    required this.typed,
    required this.saving,
    required this.onDigit,
    required this.onDelete,
    required this.onNext,
    required this.onSave,
  });

  Widget _key(String label, VoidCallback onTap, {bool primary = false}) {
    final style = TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: primary ? Colors.white : AppColors.navy);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 60,
          child: primary
              ? FilledButton(onPressed: onTap, child: Text(label, style: style))
              : OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    side: const BorderSide(color: AppColors.borderStrong),
                  ),
                  child: Text(label, style: style),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = row;
    final moves = r == null ? 0 : r.figures.expected - r.figures.opening;
    return Card(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.countingNow, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            Text(r?.name ?? l.pickProduct,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            if (r != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l.countFormula(r.figures.opening, moves > 0 ? '+$moves' : '$moves', r.figures.expected),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(typed == null ? '—' : '$typed',
                    style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w800)),
              ),
            ),
            for (final rowKeys in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
            ])
              Row(children: [for (final k in rowKeys) _key(k, () => onDigit(k))]),
            Row(children: [
              _key(l.keyDel, onDelete),
              _key('0', () => onDigit('0')),
              _key(l.keyNext, onNext, primary: true),
            ]),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: saving ? null : onSave,
                  child: Text(l.saveCount),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}