import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import '../models/scan_record.dart';
import '../services/history_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_widgets.dart';
import 'camera_wizard_screen.dart';
import 'compare_screen.dart';
import 'doctor_finder_screen.dart';
import 'history_screen.dart';
import 'reminders_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

/// Main hub after the disclaimer: new scan, history, compare, reminders,
/// doctor finder and settings.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _openRecord(BuildContext context, ScanRecord r) async {
    final bytes = await HistoryStore.instance.photoOf(r);
    if (!context.mounted) return;
    _open(context, ResultScreen(record: r, imageBytes: bytes, fromHistory: true));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ValueListenableBuilder<List<ScanRecord>>(
          valueListenable: HistoryStore.instance.records,
          builder: (context, records, _) {
            final last = records.isEmpty ? null : records.first;
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                // Header
                Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.health_and_safety_rounded,
                                  color: Colors.white, size: 30),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  tr(context, 'homeTitle'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const LanguageToggleButton(),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            tr(context, 'homeHello'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 14),
                          // Big "New scan" button
                          Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () =>
                                  _open(context, const CameraWizardScreen()),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    const IconBadge(
                                      icon: Icons.add_a_photo_rounded,
                                      color: AppColors.primary,
                                      size: 52,
                                      solid: true,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            tr(context, 'newScan'),
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            tr(context, 'newScanSub'),
                                            style: const TextStyle(
                                                color: AppColors.muted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right_rounded,
                                        color: AppColors.primary),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Last scan
                      SectionTitle(tr(context, 'lastScan')),
                      const SizedBox(height: 10),
                      if (last == null)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              tr(context, 'noScansYet'),
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ),
                        )
                      else
                        ScanTile(
                          record: last,
                          onTap: () => _openRecord(context, last),
                        ),
                      const SizedBox(height: 20),

                      // Feature grid
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.95,
                        children: [
                          _FeatureCard(
                            icon: Icons.history_rounded,
                            color: AppColors.blue,
                            title: tr(context, 'history'),
                            subtitle: tr(context, 'historySub')
                                .replaceAll('{n}', '${records.length}'),
                            onTap: () =>
                                _open(context, const HistoryScreen()),
                          ),
                          _FeatureCard(
                            icon: Icons.compare_rounded,
                            color: AppColors.purple,
                            title: tr(context, 'compare'),
                            subtitle: tr(context, 'compareSub'),
                            onTap: () =>
                                _open(context, const CompareScreen()),
                          ),
                          _FeatureCard(
                            icon: Icons.notifications_active_rounded,
                            color: AppColors.amber,
                            title: tr(context, 'reminders'),
                            subtitle: tr(context, 'remindersSub'),
                            onTap: () =>
                                _open(context, const RemindersScreen()),
                          ),
                          _FeatureCard(
                            icon: Icons.local_hospital_rounded,
                            color: AppColors.mel,
                            title: tr(context, 'findDoctor'),
                            subtitle: tr(context, 'findDoctorSub'),
                            onTap: () =>
                                _open(context, const DoctorFinderScreen()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: ListTile(
                          leading: const IconBadge(
                            icon: Icons.settings_rounded,
                            color: AppColors.muted,
                            size: 40,
                          ),
                          title: Text(
                            tr(context, 'settings'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          subtitle: Text(tr(context, 'settingsSub')),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _open(context, const SettingsScreen()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const DisclaimerBanner(textKey: 'resultDisclaimer'),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(icon: icon, color: color, size: 44),
              const Spacer(),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
