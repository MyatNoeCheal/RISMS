import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/errors.dart';
import '../../../core/kitchen/kitchen_staff_models.dart';
import '../../../core/ledger/ledger.dart' show ymd;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/rule_messages.dart';
import '../../theme.dart';
import '../../widgets.dart';

String attLabel(AppLocalizations l, String s) => switch (s) {
      Att.present => l.attPresent,
      Att.late => l.attLate,
      Att.leave => l.attLeave,
      _ => l.attAbsent,
    };

Color _attColor(String s) => switch (s) {
      Att.present => AppColors.ok,
      Att.late => AppColors.warn,
      Att.leave => AppColors.teal,
      _ => AppColors.bad,
    };

/// Mark each employee Present / Late / Leave / Absent for a day, or see a month's totals.
class AttendanceView extends StatefulWidget {
  const AttendanceView({super.key});

  @override
  State<AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends State<AttendanceView> {
  DateTime _day = DateTime.now();
  bool _monthView = false;
  List<KEmployee> _emps = const [];
  Map<int, String> _marks = const {};
  List<KAttendanceSummary> _summary = const [];
  bool _started = false;
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  String get _dayText => ymd(_day);
  String get _monthText => _dayText.substring(0, 7);

  Future<void> _load() async {
    final svc = AppScope.of(context).kitchenStaff;
    final emps = (await svc.employees()).where((e) => e.active).toList();
    final marks = await svc.attendanceOn(_dayText);
    final summary = await svc.attendanceSummary(_monthText);
    if (!mounted) return;
    setState(() {
      _emps = emps;
      _marks = marks;
      _summary = summary;
      _loading = false;
    });
  }

  Future<void> _mark(KEmployee e, String status) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final svc = AppScope.of(context).kitchenStaff;
    try {
      // tapping the status that is already set clears it
      await svc.setAttendance(e.id, _dayText, _marks[e.id] == status ? null : status);
    } on RuleException catch (x) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, x))));
    }
    await _load();
  }

  void _shift(int days, {int months = 0}) {
    setState(() => _day = DateTime(_day.year, _day.month + months, _day.day + days));
    _load();
  }

  Future<void> _pick() async {
    final d = await showDatePicker(
        context: context, initialDate: _day, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d == null) return;
    setState(() => _day = d);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChipBar(children: [
        PillChip(label: l.attDayView, selected: !_monthView, onTap: () => setState(() => _monthView = false)),
        PillChip(label: l.attMonthView, selected: _monthView, onTap: () => setState(() => _monthView = true)),
      ]),
      Row(children: [
        IconButton(
            onPressed: () => _monthView ? _shift(0, months: -1) : _shift(-1),
            icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: TextButton(
            onPressed: _pick,
            child: Text(_monthView ? _monthText : _dayText,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
        ),
        IconButton(
            onPressed: () => _monthView ? _shift(0, months: 1) : _shift(1),
            icon: const Icon(Icons.chevron_right)),
      ]),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _emps.isEmpty && _summary.isEmpty
                ? Center(child: Text(l.empNone, style: const TextStyle(color: AppColors.muted)))
                : Card(child: _monthView ? _monthList(l) : _dayList(l)),
      ),
    ]);
  }

  Widget _dayList(AppLocalizations l) => ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _emps.length,
        separatorBuilder: (context, i) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final e = _emps[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final s in Att.all)
                  ChoiceChip(
                    label: Text(attLabel(l, s)),
                    selected: _marks[e.id] == s,
                    showCheckmark: false,
                    selectedColor: _attColor(s),
                    labelStyle: TextStyle(
                        color: _marks[e.id] == s ? Colors.white : AppColors.navy,
                        fontWeight: FontWeight.w700),
                    onSelected: (_) => _mark(e, s),
                  ),
              ]),
            ]),
          );
        },
      );

  Widget _monthList(AppLocalizations l) => ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _summary.length,
        separatorBuilder: (context, i) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final s = _summary[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Expanded(child: Text(s.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              for (final st in Att.all)
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Column(children: [
                    Text('${s.count(st)}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _attColor(st))),
                    Text(attLabel(l, st), style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                  ]),
                ),
            ]),
          );
        },
      );
}