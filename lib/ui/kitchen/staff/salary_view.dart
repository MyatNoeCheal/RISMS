import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/errors.dart';
import '../../../core/kitchen/kitchen_staff_models.dart';
import '../../../core/ledger/ledger.dart' show ymd;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/rule_messages.dart';
import '../../format.dart';
import '../../theme.dart';

/// Salary payments by month: who is paid, who is not yet, and each payment's details.
class SalaryView extends StatefulWidget {
  const SalaryView({super.key});

  @override
  State<SalaryView> createState() => _SalaryViewState();
}

class _SalaryViewState extends State<SalaryView> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<KEmployee> _emps = const [];
  List<KSalaryRecord> _records = const [];
  bool _started = false;
  bool _loading = true;

  String get _monthText => ymd(_month).substring(0, 7);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final svc = AppScope.of(context).kitchenStaff;
    final emps = (await svc.employees()).where((e) => e.active).toList();
    final records = await svc.salaries(month: _monthText);
    if (!mounted) return;
    setState(() {
      _emps = emps;
      _records = records;
      _loading = false;
    });
  }

  void _shift(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months));
    _load();
  }

  Future<void> _pay(KEmployee e) async {
    final svc = AppScope.of(context).kitchenStaff;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final r = await showDialog<_PayForm>(
        context: context, builder: (_) => _PayDialog(employee: e, month: _monthText));
    if (r == null) return;
    try {
      await svc.paySalary(
        employeeId: e.id,
        month: _monthText,
        base: r.base,
        bonus: r.bonus,
        deduction: r.deduction,
        paidDate: DateTime.now(),
        note: r.note,
      );
      messenger.showSnackBar(SnackBar(content: Text(l.salSaved)));
    } on RuleException catch (x) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, x))));
    }
    await _load();
  }

  Future<void> _open(KSalaryRecord r) async {
    await showDialog<void>(context: context, builder: (_) => _RecordDialog(record: r));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final paidIds = {for (final r in _records) if (!r.voided) r.employeeId};
    final unpaid = [for (final e in _emps) if (!paidIds.contains(e.id)) e];
    final paidTotal = _records.where((r) => !r.voided).fold<int>(0, (s, r) => s + r.net);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Center(
            child: Text(_monthText, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
        ),
        IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
      ]),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _emps.isEmpty && _records.isEmpty
                ? Center(child: Text(l.empNone, style: const TextStyle(color: AppColors.muted)))
                : ListView(children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.salPaidHeader.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                          Text('${ks(paidTotal)} Ks',
                              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ),
                    if (_records.isNotEmpty)
                      Card(
                        child: Column(children: [
                          for (final r in _records)
                            ListTile(
                              onTap: () => _open(r),
                              title: Text(r.employee,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      decoration: r.voided ? TextDecoration.lineThrough : null,
                                      color: r.voided ? AppColors.muted : AppColors.navy)),
                              subtitle: Text(l.salPaidOn(r.paidDate)),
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
                                Text('${ks(r.net)} Ks',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              ]),
                            ),
                        ]),
                      ),
                    if (unpaid.isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(l.salUnpaidHeader, style: Theme.of(context).textTheme.titleMedium),
                            for (final e in unpaid)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(children: [
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(e.name,
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                      Text('${ks(e.monthlySalary)} Ks',
                                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                                    ]),
                                  ),
                                  FilledButton(onPressed: () => _pay(e), child: Text(l.salPay)),
                                ]),
                              ),
                          ]),
                        ),
                      ),
                  ]),
      ),
    ]);
  }
}

class _PayForm {
  final int base, bonus, deduction;
  final String note;
  const _PayForm(this.base, this.bonus, this.deduction, this.note);
}

int _n(TextEditingController c) => int.tryParse(c.text.replaceAll(',', '').trim()) ?? 0;

class _PayDialog extends StatefulWidget {
  final KEmployee employee;
  final String month;
  const _PayDialog({required this.employee, required this.month});

  @override
  State<_PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends State<_PayDialog> {
  late final _base = TextEditingController(text: '${widget.employee.monthlySalary}');
  final _bonus = TextEditingController();
  final _deduction = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _base.dispose();
    _bonus.dispose();
    _deduction.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final net = _n(_base) + _n(_bonus) - _n(_deduction);
    Widget field(TextEditingController c, String label) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: c,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: label),
            onChanged: (_) => setState(() {}),
          ),
        );
    return AlertDialog(
      title: Text(l.salPayTitle('${widget.employee.name} · ${widget.month}')),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            field(_base, l.salBase),
            field(_bonus, l.salBonus),
            field(_deduction, l.salDeduction),
            TextField(
                controller: _note, decoration: InputDecoration(labelText: l.note, hintText: l.optional)),
            const SizedBox(height: 12),
            Text(l.salNet(ks(net)),
                style: TextStyle(fontWeight: FontWeight.w800, color: net < 0 ? AppColors.bad : AppColors.navy)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, _PayForm(_n(_base), _n(_bonus), _n(_deduction), _note.text)),
          child: Text(l.salPay),
        ),
      ],
    );
  }
}

class _RecordDialog extends StatefulWidget {
  final KSalaryRecord record;
  const _RecordDialog({required this.record});

  @override
  State<_RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<_RecordDialog> {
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
    Widget row(String a, String b, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(child: Text(a)),
            Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ]),
        );
    return AlertDialog(
      title: Text('${r.employee} · ${r.month}'),
      content: SizedBox(
        width: 380,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.salPaidOn(r.paidDate), style: const TextStyle(color: AppColors.muted)),
          if (r.voided)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(l.voidedLabel, style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w800)),
            ),
          const Divider(height: 20),
          row(l.salBase, ks(r.base)),
          row(l.salBonus, ks(r.bonus)),
          row(l.salDeduction, ks(r.deduction)),
          const Divider(height: 20),
          row(l.total, '${ks(r.net)} Ks', bold: true),
          if ((r.note ?? '').isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(r.note!)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: const TextStyle(color: AppColors.bad)),
            ),
        ]),
      ),
      actions: [
        if (r.voided)
          TextButton(
            onPressed: _busy ? null : () => _run(() => svc.deleteVoidedSalary(r.id), l.recordDeleted),
            style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            child: Text(l.delete),
          )
        else
          TextButton(
            onPressed: _busy ? null : () => _run(() => svc.voidSalary(r.id), l.recordVoided),
            style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            child: Text(l.voidBtn),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.close)),
      ],
    );
  }
}