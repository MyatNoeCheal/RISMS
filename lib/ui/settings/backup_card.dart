import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app_scope.dart';
import '../../core/backup/backup_core.dart';
import '../../core/errors.dart';
import '../../core/ledger/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../export_dir.dart';
import '../theme.dart';

/// Settings > General: save a backup file of everything, or restore one.
class BackupCard extends StatefulWidget {
  const BackupCard({super.key});

  @override
  State<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<BackupCard> {
  bool _busy = false;

  String _stamp() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${ymd(n)}_${two(n.hour)}${two(n.minute)}';
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _backup() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final db = AppScope.of(context).db;
    setState(() => _busy = true);
    try {
      final f = await exportFile('FL_Bar_Inventory_${_stamp()}.db');
      await BackupCore.writeBackup(db, f.path);
      if (isMobile) await Share.shareXFiles([XFile(f.path)]);
      if (mounted) _toast(l.backupSaved(f.path));
    } catch (e) {
      if (mounted) _toast(l.backupFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final db = AppScope.of(context).db;
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.any);
      final path = picked?.files.single.path;
      if (path == null) return;

      await BackupCore.validate(db, path);
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.restoreTitle),
          content: Text(l.restoreConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.bad),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.restoreBtn),
            ),
          ],
        ),
      );
      if (ok != true) return;

      // keep a copy of what is on this device now, in case the wrong file was chosen
      final safety = await exportFile('FL_Bar_Inventory_before_restore_${_stamp()}.db');
      await BackupCore.writeBackup(db, safety.path);
      await BackupCore.replaceWith(db, path);

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(l.restoreDone),
            content: Text(l.restoreDoneBody),
            actions: [
              FilledButton(
                onPressed: () {
                  if (Platform.isAndroid) {
                    SystemNavigator.pop();
                  } else {
                    exit(0);
                  }
                },
                child: Text(l.closeApp),
              ),
            ],
          ),
        ),
      );
    } on RuleException catch (e) {
      if (mounted) _toast(ruleMessage(l, e));
    } catch (e) {
      if (mounted) _toast(l.backupFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const size = Size.fromHeight(52);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.backupTitle.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 8),
            Text(l.backupHint, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: size),
                  onPressed: _busy ? null : _backup,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.backupNow)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: size),
                  onPressed: _busy ? null : _restore,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(l.restoreBtn)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}