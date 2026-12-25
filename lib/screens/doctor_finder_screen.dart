import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/scan_record.dart';
import '../services/doctor_finder.dart';
import '../services/history_store.dart';
import '../services/report_pdf.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_widgets.dart';

/// Opens Google Maps to find skin doctors nearby, and helps the user share
/// a PDF summary with the doctor.
class DoctorFinderScreen extends StatelessWidget {
  const DoctorFinderScreen({super.key});

  Future<void> _search(BuildContext context, Future<bool> Function() open) async {
    bool ok;
    try {
      ok = await open();
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) showSnack(context, tr(context, 'mapsFailed'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'doctorTitle')),
        actions: const [LanguageToggleButton(), SizedBox(width: 12)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(
            child: IconBadge(
              icon: Icons.local_hospital_rounded,
              color: AppColors.mel,
              size: 84,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr(context, 'doctorIntro'),
            textAlign: TextAlign.center,
            style: const TextStyle(height: 1.5, color: AppColors.ink),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _search(context, DoctorFinder.dermatologists),
            icon: const Icon(Icons.map_rounded),
            label: Text(tr(context, 'searchDerm')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _search(context, DoctorFinder.skinHospitals),
            icon: const Icon(Icons.apartment_rounded),
            label: Text(tr(context, 'searchHospital')),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(tr(context, 'bringTitle')),
                  const SizedBox(height: 12),
                  for (final (icon, key) in const [
                    (Icons.picture_as_pdf_rounded, 'bring1'),
                    (Icons.event_note_rounded, 'bring2'),
                    (Icons.healing_rounded, 'bring3'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          IconBadge(
                              icon: icon, color: AppColors.primary, size: 34),
                          const SizedBox(width: 12),
                          Expanded(child: Text(tr(context, key))),
                        ],
                      ),
                    ),
                  ValueListenableBuilder<List<ScanRecord>>(
                    valueListenable: HistoryStore.instance.records,
                    builder: (context, records, _) {
                      if (records.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            try {
                              await ReportPdf.share(records.first);
                            } catch (e) {
                              if (context.mounted) {
                                await showErrorDialog(context, e);
                              }
                            }
                          },
                          icon: const Icon(Icons.share_rounded),
                          label: Text(tr(context, 'shareLastPdf')),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
