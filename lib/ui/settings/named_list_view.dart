import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/services/catalog_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../theme.dart';

/// A list of names (categories or sizes) that can be added, renamed and hidden.
class NamedListView extends StatefulWidget {
  final Future<List<NamedRow>> Function(CatalogService) load;
  final Future<void> Function(CatalogService, String name) add;
  final Future<void> Function(CatalogService, int id, String name) rename;
  final Future<void> Function(CatalogService, int id, bool active) setActive;
  final Future<void> Function(CatalogService, int id) delete;
  final String addLabel;
  final String nameLabel;
  final String newTitle;

  /// Text under each name, e.g. "3 products". Defaults to the product count.
  final String Function(AppLocalizations l, int n)? countText;

  const NamedListView({
    super.key,
    required this.load,
    required this.add,
    required this.rename,
    required this.setActive,
    required this.delete,
    required this.addLabel,
    required this.nameLabel,
    required this.newTitle,
    this.countText,
  });

  @override
  State<NamedListView> createState() => _NamedListViewState();
}

class _NamedListViewState extends State<NamedListView> {
  List<NamedRow> _rows = const [];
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
    final rows = await widget.load(AppScope.of(context).manage);
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  /// Runs a change; a broken rule is shown as a message instead of crashing.
  Future<void> _run(Future<void> Function(CatalogService) action) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action(AppScope.of(context).manage);
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
    await _reload();
  }

  Future<String?> _askName(String title, {String initial = ''}) {
    final l = AppLocalizations.of(context);
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(labelText: widget.nameLabel),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(l.save)),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(NamedRow r) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(r.name)),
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
    if (ok == true) await _run((s) => widget.delete(s, r.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FilledButton(
              onPressed: () async {
                final name = await _askName(widget.newTitle);
                if (name != null) await _run((s) => widget.add(s, name));
              },
              child: Text(widget.addLabel),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: _rows.length,
                separatorBuilder: (context, i) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = _rows[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: r.active ? AppColors.navy : AppColors.muted,
                                  )),
                              Text((widget.countText ?? (l, n) => l.productsCount(n))(l, r.products),
                                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: l.rename,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () async {
                            final name = await _askName(l.rename, initial: r.name);
                            if (name != null) await _run((s) => widget.rename(s, r.id, name));
                          },
                        ),
                        IconButton(
                          tooltip: l.delete,
                          icon: const Icon(Icons.delete_outline, color: AppColors.bad),
                          onPressed: () => _confirmDelete(r),
                        ),
                        Switch(
                          value: r.active,
                          onChanged: (v) => _run((s) => widget.setActive(s, r.id, v)),
                        ),
                      ],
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