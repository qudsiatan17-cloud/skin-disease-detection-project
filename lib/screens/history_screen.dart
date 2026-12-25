import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/scan_record.dart';
import '../services/cloud_sync.dart';
import '../services/history_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_widgets.dart';
import 'compare_screen.dart';
import 'result_screen.dart';

/// List of all saved scans, newest first. Swipe a scan to delete it.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _open(BuildContext context, ScanRecord r) async {
    final bytes = await HistoryStore.instance.photoOf(r);
    if (!context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          ResultScreen(record: r, imageBytes: bytes, fromHistory: true),
    ));
  }

  Future<bool> _confirmDelete(BuildContext context, ScanRecord r) async {
    final ok = await confirmDialog(
      context,
      title: tr(context, 'deleteConfirmTitle'),
      body: tr(context, 'deleteConfirmBody'),
      confirmText: tr(context, 'delete'),
    );
    if (ok) {
      await HistoryStore.instance.delete(r.id);
      await CloudSync.instance.deleteScan(r.id);
    }
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'history')),
        actions: [
          IconButton(
            tooltip: tr(context, 'compare'),
            icon: const Icon(Icons.compare_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CompareScreen()),
            ),
          ),
          const LanguageToggleButton(),
          const SizedBox(width: 12),
        ],
      ),
      body: ValueListenableBuilder<List<ScanRecord>>(
        valueListenable: HistoryStore.instance.records,
        builder: (context, records, _) {
          if (records.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const IconBadge(
                      icon: Icons.history_rounded,
                      color: AppColors.blue,
                      size: 72,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(context, 'historyEmpty'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: records.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final r = records[i];
              return Dismissible(
                key: ValueKey(r.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _confirmDelete(context, r),
                background: Container(
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: AppColors.mel,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                ),
                child: ScanTile(record: r, onTap: () => _open(context, r)),
              );
            },
          );
        },
      ),
    );
  }
}
