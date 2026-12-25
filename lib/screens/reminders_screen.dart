import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/reminder_service.dart';
import '../services/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_widgets.dart';

/// Lets the user schedule a notification to photograph the spot again.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  int _days = 30;
  bool _busy = false;

  static const _options = [
    (14, 'in2Weeks'),
    (30, 'in1Month'),
    (90, 'in3Months'),
  ];

  @override
  void initState() {
    super.initState();
    final saved = SettingsStore.instance.settings.value.reminderDays;
    if (saved > 0) _days = saved;
  }

  Future<void> _set() async {
    setState(() => _busy = true);
    try {
      final allowed = await ReminderService.instance.requestPermission();
      if (!mounted) return;
      if (!allowed) {
        showSnack(context, tr(context, 'permissionDenied'));
        return;
      }
      final lang = appLanguage.value;
      final when = await ReminderService.instance.scheduleInDays(
        _days,
        title: trLang(lang, 'notifTitle'),
        body: trLang(lang, 'notifBody'),
      );
      await SettingsStore.instance.update(
          (s) => s.copyWith(reminderDays: _days, nextReminder: when));
      if (mounted) showSnack(context, tr(context, 'reminderSaved'));
    } catch (e) {
      if (mounted) await showErrorDialog(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    await ReminderService.instance.cancel();
    await SettingsStore.instance.update(
        (s) => s.copyWith(reminderDays: 0, clearNextReminder: true));
    if (mounted) showSnack(context, tr(context, 'reminderCancelled'));
  }

  Future<void> _test() async {
    try {
      final allowed = await ReminderService.instance.requestPermission();
      if (!mounted) return;
      if (!allowed) {
        showSnack(context, tr(context, 'permissionDenied'));
        return;
      }
      final lang = appLanguage.value;
      await ReminderService.instance.showTest(
        title: trLang(lang, 'notifTitle'),
        body: trLang(lang, 'notifBody'),
      );
    } catch (e) {
      if (mounted) await showErrorDialog(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'remindersTitle')),
        actions: const [LanguageToggleButton(), SizedBox(width: 12)],
      ),
      body: ValueListenableBuilder<AppSettings>(
        valueListenable: SettingsStore.instance.settings,
        builder: (context, s, _) {
          final next = s.nextReminder;
          final active = next != null && next.isAfter(DateTime.now());
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      IconBadge(
                        icon: active
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_rounded,
                        color: active ? AppColors.amber : AppColors.muted,
                        size: 48,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          active
                              ? tr(context, 'nextReminder')
                                  .replaceAll('{date}', formatDate(next!))
                              : tr(context, 'noReminder'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(context, 'remindersIntro'),
                style: const TextStyle(color: AppColors.muted, height: 1.45),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (days, key) in _options)
                    ChoiceChip(
                      label: Text(tr(context, key)),
                      selected: _days == days,
                      onSelected: (_) => setState(() => _days = days),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _set,
                icon: const Icon(Icons.alarm_add_rounded),
                label: Text(tr(context, 'setReminder')),
              ),
              if (active) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _cancel,
                  icon: const Icon(Icons.alarm_off_rounded),
                  label: Text(tr(context, 'cancelReminder')),
                ),
              ],
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _test,
                icon: const Icon(Icons.send_rounded),
                label: Text(tr(context, 'testNotification')),
              ),
            ],
          );
        },
      ),
    );
  }
}
