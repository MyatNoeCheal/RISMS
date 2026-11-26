import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/errors.dart';
import '../../../core/kitchen/kitchen_models.dart';
import '../../../core/kitchen/kitchen_staff_models.dart';
import '../../../core/kitchen/qty.dart';
import '../../../core/ledger/ledger.dart' show ymd;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/rule_messages.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets.dart';

/// Staff meals. Food taken from the main WH reduces its stock; food bought outside is only an
/// expense. Both are listed here and can be voided.
class StaffFoodView extends StatefulWidget {
  const StaffFoodView({super.key});

  @override
  State<StaffFoodView> createState() => _StaffFoodViewState();
}

class _StaffFoodViewState extends State<StaffFoodView> {
  List<KFoodRecord>? _rows;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _reload();
    }
  }

  Future<void> _reload() async {
    final rows = await AppScope.of(context).kitchenStaff.food();
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  Future<void> _issue() async {
    await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const _IssueFoodPage()));
    await _reload();
  }

  Future<void> _external() async {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchenStaff;
    final messenger = ScaffoldMessenger.of(context);
    final r = await showDialog<(String, int)>(context: context, builder: (_) => const _ExternalDialog());
    if (r == null) return;
    try {
      await svc.recordExternalFood(date: DateTime.now(), amount: r.$2, description: r.$1);
      messenger.showSnackBar(SnackBar(content: Text(l.foodSaved)));
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
    await _reload();
  }

  Future<void> _open(KFoodRecord r) async {
    await showDialog<void>(context: context, builder: (_) => _FoodDialog(record: r));
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = _rows;
    if (rows == null) return const Center(child: CircularProgressIndicator());
    final month = ymd(DateTime.now()).substring(0, 7);
    var wh = 0;
    var ext = 0;
    for (final r in rows) {
      if (r.voided || !r.date.startsWith(month)) continue;
      if (r.fromWh) {
        wh += r.amount;
      } else {
        ext += r.amount;
      }
    }

    Widget stat(String label, int v) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(ks(v), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChipBar(children: [
        FilledButton.icon(
            onPressed: _issue, icon: const Icon(Icons.warehouse_outlined), label: Text(l.foodFromWh)),
        OutlinedButton.icon(
            onPressed: _external, icon: const Icon(Icons.shopping_cart_outlined), label: Text(l.foodExternal)),
      ]),
      Row(children: [
        stat(l.foodMonthWh, wh),
        stat(l.foodMonthExt, ext),
        stat(l.foodMonthTotal, wh + ext),
      ]),
      Expanded(
        child: rows.isEmpty
            ? Center(child: Text(l.noRecords, style: const TextStyle(color: AppColors.muted)))
            : Card(
                child: ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: rows.length,
                  separatorBuilder: (context, i) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final what = r.fromWh
                        ? r.items.map((x) => '${x.name} ${fmtMilli(x.qtyMilli)} ${x.unit}').join(', ')
                        : (r.note ?? '');
                    return ListTile(
                      onTap: () => _open(r),
                      title: Text(r.fromWh ? l.foodFromWh : l.foodExternal,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: r.voided ? TextDecoration.lineThrough : null,
                              color: r.voided ? AppColors.muted : AppColors.navy)),
                      subtitle: Text('${r.date.substring(0, 16)} · $what'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (r.voided)
                          Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: AppColors.badBg, borderRadius: BorderRadius.circular(20)),
                            child: Text(l.voidedLabel,
                                style: const TextStyle(
                                    color: AppColors.bad, fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                        Text('${ks(r.amount)} Ks',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ]),
                    );
                  },
                ),
              ),
      ),
    ]);
  }
}

class _ExternalDialog extends StatefulWidget {
  const _ExternalDialog();

  @override
  State<_ExternalDialog> createState() => _ExternalDialogState();
}

class _ExternalDialogState extends State<_ExternalDialog> {
  final _desc = TextEditingController();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _desc.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.foodExtTitle),
      content: SizedBox(
        width: 400,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: _desc, autofocus: true, decoration: InputDecoration(labelText: l.foodDesc)),
          const SizedBox(height: 10),
          TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.foodAmount)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(
              context, (_desc.text, int.tryParse(_amount.text.replaceAll(',', '').trim()) ?? 0)),
          child: Text(l.save),
        ),
      ],
    );
  }
}

class _FoodDialog extends StatefulWidget {
  final KFoodRecord record;
  const _FoodDialog({required this.record});

  @override
  State<_FoodDialog> createState() => _FoodDialogState();
}

class _FoodDialogState extends State<_FoodDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() job, String done) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on RuleException catch (e) {
      if (mounted) setState(() => _error = ruleMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchenStaff;
    final r = widget.record;
    return AlertDialog(
      title: Text(r.fromWh ? l.foodFromWh : l.foodExternal),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.date.substring(0, 16), style: const TextStyle(color: AppColors.muted)),
            if (r.voided)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(l.voidedLabel, style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w800)),
              ),
            const Divider(height: 20),
            if (r.fromWh)
              for (final it in r.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text(it.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text('${fmtMilli(it.qtyMilli)} ${it.unit}'),
                    SizedBox(
                      width: 80,
                      child: Text(ks(it.amount),
                          textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ]),
                )
            else
              Text(r.note ?? ''),
            if (r.fromWh && (r.note ?? '').isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 6), child: Text(r.note!)),
            const Divider(height: 20),
            Row(children: [
              Expanded(child: Text(l.total, style: const TextStyle(fontWeight: FontWeight.w800))),
              Text('${ks(r.amount)} Ks', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: const TextStyle(color: AppColors.bad)),
              ),
          ]),
        ),
      ),
      actions: [
        if (r.voided)
          TextButton(
            onPressed: _busy ? null : () => _run(() => svc.deleteVoidedFood(r.id), l.recordDeleted),
            style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            child: Text(l.delete),
          )
        else
          TextButton(
            onPressed: _busy ? null : () => _run(() => svc.voidFood(r.id), l.recordVoided),
            style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            child: Text(l.voidBtn),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.close)),
      ],
    );
  }
}

class _Line {
  final KStockRow stock;
  final TextEditingController qty = TextEditingController();
  _Line(this.stock);
  int get q => parseMilli(qty.text) ?? 0;
}

/// Take items out of the main WH for staff meals.
class _IssueFoodPage extends StatefulWidget {
  const _IssueFoodPage();

  @override
  State<_IssueFoodPage> createState() => _IssueFoodPageState();
}

class _IssueFoodPageState extends State<_IssueFoodPage> {
  /// Staff food comes from what was moved to Staff.
  static int _avail(KStockRow r) => r.staffMilli;

  List<KStockRow> _stock = const [];
  final List<_Line> _lines = [];
  final _note = TextEditingController();
  bool _loaded = false;
  bool _started = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      AppScope.of(context).kitchenRepo.stockRows().then((rows) {
        if (!mounted) return;
        setState(() {
          _stock = [for (final r in rows) if (_avail(r) > 0 && r.item.active) r];
          _loaded = true;
        });
      });
    }
  }

  @override
  void dispose() {
    _note.dispose();
    for (final x in _lines) {
      x.qty.dispose();
    }
    super.dispose();
  }

  Future<void> _addItem() async {
    final l = AppLocalizations.of(context);
    final used = _lines.map((x) => x.stock.item.id).toSet();
    final choices = _stock.where((r) => !used.contains(r.item.id)).toList();
    final picked = await showDialog<KStockRow>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.pickAnItem),
        children: [
          if (choices.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(l.foodNoStock)),
          for (final r in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('${r.item.name}  ·  ${fmtMilli(_avail(r))} ${r.item.useUnit}',
                    style: const TextStyle(fontSize: 17)),
              ),
            ),
        ],
      ),
    );
    if (picked != null) setState(() => _lines.add(_Line(picked)));
  }

  Future<void> _save() async {
    if (_saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await app.kitchenStaff.issueFood(
        date: DateTime.now(),
        lines: [
          for (final x in _lines)
            if (x.q > 0) KFoodLine(x.stock.item.id, x.q),
        ],
        note: _note.text,
      );
      messenger.showSnackBar(SnackBar(content: Text(l.foodSaved)));
      nav.pop(true);
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.foodIssueTitle)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(children: [
                Expanded(
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    for (final x in _lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(x.stock.item.name,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              Text(l.foodAvail(fmtMilli(_avail(x.stock)), x.stock.item.useUnit),
                                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            ]),
                          ),
                          SizedBox(
                            width: 130,
                            child: TextField(
                              controller: x.qty,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textAlign: TextAlign.right,
                              decoration: InputDecoration(suffixText: x.stock.item.useUnit),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() {
                              _lines.remove(x);
                              x.qty.dispose();
                            }),
                          ),
                        ]),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(onPressed: _addItem, child: Text(l.foodAddItem)),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                        controller: _note,
                        decoration: InputDecoration(labelText: l.note, hintText: l.optional)),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: _saving ? null : _save, child: Text(l.save)),
                  ),
                ),
              ]),
            ),
    );
  }
}