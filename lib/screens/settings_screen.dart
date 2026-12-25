import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/cloud_sync.dart';
import '../services/history_store.dart';
import '../services/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_widgets.dart';

/// Language, Firebase backup (with photo consent), sync / restore, deleting
/// data, and the disclaimer.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } catch (e) {
      if (mounted) {
        showSnack(context,
            tr(context, 'somethingFailed').replaceAll('{e}', '$e'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setLanguage(AppLanguage lang) {
    appLanguage.value = lang;
    SettingsStore.instance.update((s) => s.copyWith(language: lang));
  }

  Future<void> _toggleCloud(bool on) async {
    await SettingsStore.instance.update((s) =>
        s.copyWith(cloudBackup: on, photoBackup: on ? null : false));
    if (on) {
      await _run(() async {
        final n = await CloudSync.instance.syncAll();
        if (mounted) {
          showSnack(context,
              tr(context, 'syncedN').replaceAll('{n}', '$n'));
        }
      });
    }
  }

  Future<void> _togglePhoto(bool on) async {
    if (on) {
      final ok = await confirmDialog(
        context,
        title: tr(context, 'photoConsentTitle'),
        body: tr(context, 'photoBackupSub'),
        confirmText: tr(context, 'agree'),
      );
      if (!ok) return;
    }
    await SettingsStore.instance.update((s) => s.copyWith(photoBackup: on));
  }

  Future<void> _clearAll() async {
    final ok = await confirmDialog(
      context,
      title: tr(context, 'clearHistory'),
      body: tr(context, 'clearConfirm'),
      confirmText: tr(context, 'delete'),
    );
    if (!ok) return;
    await _run(() async {
      await HistoryStore.instance.clear();
      if (SettingsStore.instance.settings.value.cloudBackup) {
        await CloudSync.instance.deleteAll();
      }
      if (mounted) showSnack(context, tr(context, 'cleared'));
    });
  }

  void _showDisclaimer() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.health_and_safety_rounded,
            color: AppColors.warn),
        title: Text(tr(ctx, 'disclaimerTitle')),
        content: Text(tr(ctx, 'disclaimerBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr(ctx, 'ok')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cloud = CloudSync.instance;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'settingsTitle'))),
      body: ValueListenableBuilder<AppSettings>(
        valueListenable: SettingsStore.instance.settings,
        builder: (context, s, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_busy) const LinearProgressIndicator(),

              // Language
              SectionTitle(tr(context, 'language')),
              const SizedBox(height: 10),
              SegmentedButton<AppLanguage>(
                segments: const [
                  ButtonSegment(value: AppLanguage.en, label: Text('English')),
                  ButtonSegment(value: AppLanguage.ur, label: Text('اردو')),
                ],
                selected: {LanguageScope.of(context)},
                onSelectionChanged: (set) => _setLanguage(set.first),
              ),
              const SizedBox(height: 24),

              // Cloud backup
              SectionTitle(tr(context, 'cloudTitle')),
              const SizedBox(height: 10),
              if (!cloud.available)
                Card(
                  child: ListTile(
                    leading: const IconBadge(
                      icon: Icons.cloud_off_rounded,
                      color: AppColors.muted,
                      size: 40,
                    ),
                    title: Text(tr(context, 'cloudNotSetup')),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: s.cloudBackup,
                        onChanged: _busy ? null : _toggleCloud,
                        secondary: const IconBadge(
                          icon: Icons.cloud_upload_rounded,
                          color: AppColors.blue,
                          size: 40,
                        ),
                        title: Text(tr(context, 'cloudBackup')),
                        subtitle: Text(tr(context, 'cloudBackupSub')),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        value: s.photoBackup,
                        onChanged: (_busy || !s.cloudBackup)
                            ? null
                            : _togglePhoto,
                        secondary: const IconBadge(
                          icon: Icons.photo_rounded,
                          color: AppColors.purple,
                          size: 40,
                        ),
                        title: Text(tr(context, 'photoBackup')),
                        subtitle: Text(tr(context, 'photoBackupSub')),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: (_busy || !s.cloudBackup)
                                    ? null
                                    : () => _run(() async {
                                          final n = await cloud.syncAll();
                                          if (mounted) {
                                            showSnack(
                                                context,
                                                tr(context, 'syncedN')
                                                    .replaceAll('{n}', '$n'));
                                          }
                                        }),
                                icon: const Icon(Icons.sync_rounded),
                                label: Text(tr(context, 'syncNow')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: (_busy || !s.cloudBackup)
                                    ? null
                                    : () => _run(() async {
                                          final n = await cloud.restore();
                                          if (mounted) {
                                            showSnack(
                                                context,
                                                tr(context, 'restoredN')
                                                    .replaceAll('{n}', '$n'));
                                          }
                                        }),
                                icon: const Icon(Icons.cloud_download_rounded),
                                label: Text(tr(context, 'restoreCloud')),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (cloud.userId != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              '${tr(context, 'anonId')}: ${cloud.userId}',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.muted),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),

              // Data
              SectionTitle(tr(context, 'dataTitle')),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const IconBadge(
                    icon: Icons.delete_forever_rounded,
                    color: AppColors.mel,
                    size: 40,
                  ),
                  title: Text(tr(context, 'clearHistory')),
                  onTap: _busy ? null : _clearAll,
                ),
              ),
              const SizedBox(height: 24),

              // About
              SectionTitle(tr(context, 'aboutTitle')),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(context, 'aboutBody'),
                          style: const TextStyle(height: 1.5)),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _showDisclaimer,
                        icon: const Icon(Icons.shield_outlined),
                        label: Text(tr(context, 'showDisclaimer')),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
