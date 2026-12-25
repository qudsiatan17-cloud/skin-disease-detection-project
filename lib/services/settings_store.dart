import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../l10n/app_strings.dart';

/// User settings, saved as a small JSON file on the phone.
class AppSettings {
  const AppSettings({
    this.acceptedDisclaimer = false,
    this.language = AppLanguage.en,
    this.cloudBackup = false,
    this.photoBackup = false,
    this.reminderDays = 0,
    this.nextReminder,
  });

  final bool acceptedDisclaimer;
  final AppLanguage language;
  final bool cloudBackup; // save scan results to Firebase
  final bool photoBackup; // also save a small photo thumbnail (needs consent)
  final int reminderDays; // 0 = no reminder
  final DateTime? nextReminder;

  AppSettings copyWith({
    bool? acceptedDisclaimer,
    AppLanguage? language,
    bool? cloudBackup,
    bool? photoBackup,
    int? reminderDays,
    DateTime? nextReminder,
    bool clearNextReminder = false,
  }) {
    return AppSettings(
      acceptedDisclaimer: acceptedDisclaimer ?? this.acceptedDisclaimer,
      language: language ?? this.language,
      cloudBackup: cloudBackup ?? this.cloudBackup,
      photoBackup: photoBackup ?? this.photoBackup,
      reminderDays: reminderDays ?? this.reminderDays,
      nextReminder:
          clearNextReminder ? null : (nextReminder ?? this.nextReminder),
    );
  }

  Map<String, dynamic> toJson() => {
        'acceptedDisclaimer': acceptedDisclaimer,
        'language': language.name,
        'cloudBackup': cloudBackup,
        'photoBackup': photoBackup,
        'reminderDays': reminderDays,
        'nextReminder': nextReminder?.toIso8601String(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final next = json['nextReminder'] as String?;
    return AppSettings(
      acceptedDisclaimer: (json['acceptedDisclaimer'] as bool?) ?? false,
      language:
          json['language'] == 'ur' ? AppLanguage.ur : AppLanguage.en,
      cloudBackup: (json['cloudBackup'] as bool?) ?? false,
      photoBackup: (json['photoBackup'] as bool?) ?? false,
      reminderDays: (json['reminderDays'] as num?)?.toInt() ?? 0,
      nextReminder: next == null ? null : DateTime.tryParse(next),
    );
  }
}

class SettingsStore {
  SettingsStore._();
  static final SettingsStore instance = SettingsStore._();

  final ValueNotifier<AppSettings> settings =
      ValueNotifier(const AppSettings());

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/settings.json');
  }

  Future<void> load() async {
    try {
      final f = await _file();
      if (await f.exists()) {
        final map = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        settings.value = AppSettings.fromJson(map);
      }
    } catch (e) {
      debugPrint('Settings load failed: $e');
    }
  }

  Future<void> update(AppSettings Function(AppSettings old) change) async {
    settings.value = change(settings.value);
    try {
      final f = await _file();
      await f.writeAsString(jsonEncode(settings.value.toJson()));
    } catch (e) {
      debugPrint('Settings save failed: $e');
    }
  }
}
