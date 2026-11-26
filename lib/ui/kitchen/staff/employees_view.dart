import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/errors.dart';
import '../../../core/kitchen/kitchen_staff_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/rule_messages.dart';
import '../../format.dart';
import '../../theme.dart';

/// Employee records: add, edit, hide, delete.
class EmployeesView extends StatefulWidget {
  const EmployeesView({super.key});

  @override
  State<EmployeesView> createState() => _EmployeesViewState();
}

class _EmployeesViewState extends State<EmployeesView> {
  List<KEmployee> _rows = const [];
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
    final rows = await AppScope.of(context).kitchenStaff.employees();
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  Future<void> _run(Future<void> Function() action) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
    await _reload();
  }

  Future<void> _edit(KEmployee? e) async {
    final svc = AppScope.of(context).kitchenStaff;
    final r = await showDialog<_Form>(context: context, builder: (_) => _EmployeeDialog(employee: e));
    if (r == null) return;
    await _run(() => e == null
        ? svc.addEmployee(name: r.name, position: r.position, phone: r.phone, monthlySalary: r.salary)
        : svc.updateEmployee(
            id: e.id, name: r.name, position: r.position, phone: r.phone, monthlySalary: r.salary));
  }

  Future<void> _confirmDelete(KEmployee e) async {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchenStaff;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(e.name)),
        content: Text(l.deleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bad),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) await _run(() => svc.deleteEmployee(e.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchenStaff;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FilledButton(onPressed: () => _edit(null), child: Text(l.addEmployeeBtn)),
          const SizedBox(height: 8),
          Expanded(
            child: _rows.isEmpty
                ? Center(child: Text(l.empNone, style: const TextStyle(color: AppColors.muted)))
                : ListView.separated(
                    itemCount: _rows.length,
                    separatorBuilder: (context, i) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final e = _rows[i];
                      final sub = [
                        if (e.position != null) e.position!,
                        if (e.phone != null) e.phone!,
                        '${ks(e.monthlySalary)} Ks',
                      ].join(' · ');
                      return InkWell(
                        onTap: () => _edit(e),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(e.name,
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: e.active ? AppColors.navy : AppColors.muted)),
                                Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                              ]),
                            ),
                            IconButton(
                              tooltip: l.delete,
                              icon: const Icon(Icons.delete_outline, color: AppColors.bad),
                              onPressed: () => _confirmDelete(e),
                            ),
                            Switch(
                                value: e.active,
                                onChanged: (v) => _run(() => svc.setEmployeeActive(e.id, v))),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

class _Form {
  final String name, position, phone;
  final int salary;
  const _Form(this.name, this.position, this.phone, this.salary);
}

class _EmployeeDialog extends StatefulWidget {
  final KEmployee? employee;
  const _EmployeeDialog({this.employee});

  @override
  State<_EmployeeDialog> createState() => _EmployeeDialogState();
}

class _EmployeeDialogState extends State<_EmployeeDialog> {
  late final _name = TextEditingController(text: widget.employee?.name ?? '');
  late final _position = TextEditingController(text: widget.employee?.position ?? '');
  late final _phone = TextEditingController(text: widget.employee?.phone ?? '');
  late final _salary = TextEditingController(
      text: widget.employee == null ? '' : '${widget.employee!.monthlySalary}');

  @override
  void dispose() {
    _name.dispose();
    _position.dispose();
    _phone.dispose();
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.employee == null ? l.empNew : l.empEdit),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: _name,
                autofocus: widget.employee == null,
                decoration: InputDecoration(labelText: l.empName)),
            const SizedBox(height: 10),
            TextField(controller: _position, decoration: InputDecoration(labelText: l.empPosition)),
            const SizedBox(height: 10),
            TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: l.empPhone)),
            const SizedBox(height: 10),
            TextField(
                controller: _salary,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.empSalary)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(
              context,
              _Form(_name.text, _position.text, _phone.text,
                  int.tryParse(_salary.text.replaceAll(',', '').trim()) ?? 0)),
          child: Text(l.save),
        ),
      ],
    );
  }
}