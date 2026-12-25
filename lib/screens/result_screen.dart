import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/scan_record.dart';
import '../services/cloud_sync.dart';
import '../services/history_store.dart';
import '../services/report_pdf.dart';
import '../services/skin_classifier.dart';
import '../services/voice_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_widgets.dart';
import 'doctor_finder_screen.dart';
import 'reminders_screen.dart';

/// Screen 3: prediction, all class scores, triage level, next steps
/// (voice, PDF, reminder, doctor finder) and care tips.
///
/// Opened right after a scan, or later from the history list.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.record,
    required this.imageBytes,
    this.fromHistory = false,
  });

  final ScanRecord record;
  final Uint8List? imageBytes; // null if the scan has no stored photo
  final bool fromHistory;

  Prediction get prediction => record.toPrediction();

  /// Below this top score the result is shown as "uncertain".
  static const double lowConfidenceThreshold = 0.60;

  /// One icon per care tip (4 tips per class, text in app_strings.dart).
  static const Map<String, List<IconData>> careTipIcons = {
    'BCC': [
      Icons.wb_sunny_rounded,
      Icons.umbrella_rounded,
      Icons.do_not_touch_rounded,
      Icons.healing_rounded,
    ],
    'MEL': [
      Icons.local_hospital_rounded,
      Icons.photo_camera_rounded,
      Icons.do_not_touch_rounded,
      Icons.search_rounded,
    ],
    'NEV': [
      Icons.calendar_month_rounded,
      Icons.photo_camera_rounded,
      Icons.wb_sunny_rounded,
      Icons.visibility_rounded,
    ],
  };

  static const Map<String, IconData> triageIcons = {
    'BCC': Icons.event_available_rounded,
    'MEL': Icons.priority_high_rounded,
    'NEV': Icons.visibility_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final label = prediction.topLabel;
    final color = AppColors.forClass(label);
    final lowConfidence = prediction.topScore < lowConfidenceThreshold;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'resultTitle')),
        actions: const [LanguageToggleButton(), SizedBox(width: 12)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(
                    fromHistory
                        ? Icons.event_rounded
                        : Icons.check_circle_rounded,
                    size: 18,
                    color: fromHistory ? AppColors.muted : AppColors.nev,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      fromHistory
                          ? tr(context, 'scannedOn').replaceAll(
                              '{date}', formatDateTime(record.createdAt))
                          : tr(context, 'savedToHistory'),
                      style: TextStyle(
                        color: fromHistory ? AppColors.muted : AppColors.nev,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ---------------- Photo + main result ----------------
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 210,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageBytes != null)
                          Image.memory(imageBytes!, fit: BoxFit.cover)
                        else
                          Container(
                            color: AppColors.background,
                            alignment: Alignment.center,
                            child: Text(tr(context, 'noPhoto'),
                                style:
                                    const TextStyle(color: AppColors.muted)),
                          ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: 14,
                          bottom: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Long-press the ring to see raw scores
                        // (hidden helper for comparing with Colab).
                        GestureDetector(
                          onLongPress: () => _showRawScores(context),
                          child: _ScoreRing(
                              score: prediction.topScore, color: color),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr(context, 'modelSays'),
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr(context, 'name_$label'),
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                tr(context, 'desc_$label'),
                                style: const TextStyle(
                                  height: 1.45,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (lowConfidence)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mel.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.help_outline_rounded,
                              size: 20, color: AppColors.mel),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr(context, 'lowConfidence'),
                              style: const TextStyle(
                                color: AppColors.mel,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ---------------- Triage ----------------
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconBadge(
                        icon: triageIcons[label]!,
                        color: color,
                        size: 44,
                        solid: true,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(context, 'triageTitle'),
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 13),
                            ),
                            Text(
                              tr(context, 'triageLevel_$label'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(context, 'triage_$label'),
                    style: const TextStyle(height: 1.5, color: AppColors.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ---------------- All scores ----------------
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const IconBadge(
                          icon: Icons.bar_chart_rounded,
                          color: AppColors.primary,
                          size: 38,
                        ),
                        const SizedBox(width: 12),
                        SectionTitle(tr(context, 'allScores')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    for (var i = 0; i < prediction.labels.length; i++)
                      _ScoreBar(
                        name: tr(context, 'name_${prediction.labels[i]}'),
                        score: prediction.scores[i],
                        color: AppColors.forClass(prediction.labels[i]),
                        highlighted: i == prediction.topIndex,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ---------------- Next steps ----------------
            _ResultActions(record: record),
            const SizedBox(height: 12),

            // ---------------- Disease-specific care tips ----------------
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const IconBadge(
                          icon: Icons.tips_and_updates_rounded,
                          color: AppColors.amber,
                          size: 40,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SectionTitle(tr(context, 'careTipsTitle')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    for (final (i, icon) in careTipIcons[label]!.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconBadge(icon: icon, color: color, size: 34),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  tr(context, 'tips_${label}_${i + 1}'),
                                  style: const TextStyle(
                                    height: 1.45,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            const DisclaimerBanner(textKey: 'resultDisclaimer'),
            const SizedBox(height: 20),

            if (fromHistory)
              OutlinedButton.icon(
                onPressed: () => _delete(context),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(tr(context, 'deleteScan')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.mel,
                  side: const BorderSide(color: AppColors.mel, width: 1.4),
                ),
              )
            else
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.camera_alt_rounded),
                label: Text(tr(context, 'scanAnother')),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: tr(context, 'deleteConfirmTitle'),
      body: tr(context, 'deleteConfirmBody'),
      confirmText: tr(context, 'delete'),
    );
    if (!ok) return;
    await HistoryStore.instance.delete(record.id);
    await CloudSync.instance.deleteScan(record.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  void _showRawScores(BuildContext context) {
    final text = [
      for (var i = 0; i < prediction.labels.length; i++)
        '${prediction.labels[i]}: ${prediction.scores[i].toStringAsFixed(4)}'
    ].join('\n');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Raw scores'),
        content: Directionality(
          textDirection: TextDirection.ltr,
          child: SelectableText(
            text,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Circular percentage for the top prediction.
class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score, required this.color});

  final double score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: score.clamp(0.0, 1.0),
            strokeWidth: 9,
            strokeCap: StrokeCap.round,
            color: color,
            backgroundColor: color.withValues(alpha: 0.14),
          ),
          Center(
            child: Text(
              '${(score * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({
    required this.name,
    required this.score,
    required this.color,
    required this.highlighted,
  });

  final String name;
  final double score;
  final Color color;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight:
                        highlighted ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '${(score * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: score.clamp(0.0, 1.0),
              minHeight: 12,
              color: color,
              backgroundColor: color.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Buttons: listen (text-to-speech), PDF summary, reminder, doctor finder.
class _ResultActions extends StatefulWidget {
  const _ResultActions({required this.record});

  final ScanRecord record;

  @override
  State<_ResultActions> createState() => _ResultActionsState();
}

class _ResultActionsState extends State<_ResultActions> {
  bool _pdfBusy = false;

  @override
  void dispose() {
    VoiceService.instance.stop();
    super.dispose();
  }

  String _speechText(AppLanguage lang) {
    final r = widget.record;
    final label = r.topLabel;
    final pct = (r.topScore * 100).round();
    String t(String key) => trLang(lang, key);
    return '${t('ttsIntro')}: ${t('name_$label')}. '
        '${t('ttsConfidence')} $pct ${t('ttsPercent')}. '
        '${t('triageLevel_$label')}. ${t('triage_$label')} '
        '${t('ttsEnd')}';
  }

  Future<void> _listen() async {
    final voice = VoiceService.instance;
    if (voice.speaking.value) {
      await voice.stop();
      return;
    }
    final lang = appLanguage.value;
    final ok = await voice.speak(_speechText(lang), lang);
    if (!ok && mounted) showSnack(context, tr(context, 'voiceMissing'));
  }

  Future<void> _pdf() async {
    setState(() => _pdfBusy = true);
    try {
      await ReportPdf.share(widget.record);
    } catch (e) {
      if (mounted) await showErrorDialog(context, e);
    } finally {
      if (mounted) setState(() => _pdfBusy = false);
    }
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBadge(
                  icon: Icons.bolt_rounded,
                  color: AppColors.primary,
                  size: 38,
                ),
                const SizedBox(width: 12),
                SectionTitle(tr(context, 'actionsTitle')),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: VoiceService.instance.speaking,
                    builder: (context, speaking, _) => _ActionButton(
                      icon: speaking
                          ? Icons.stop_circle_rounded
                          : Icons.volume_up_rounded,
                      color: AppColors.blue,
                      label: tr(context, speaking ? 'stopListening' : 'listen'),
                      onTap: _listen,
                    ),
                  ),
                ),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.picture_as_pdf_rounded,
                    color: AppColors.mel,
                    label: tr(context, 'shareReport'),
                    busy: _pdfBusy,
                    onTap: _pdf,
                  ),
                ),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.notifications_active_rounded,
                    color: AppColors.amber,
                    label: tr(context, 'remindMe'),
                    onTap: () => _open(const RemindersScreen()),
                  ),
                ),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.local_hospital_rounded,
                    color: AppColors.primary,
                    label: tr(context, 'findDoctor'),
                    onTap: () => _open(const DoctorFinderScreen()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: busy ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Column(
          children: [
            busy
                ? const SizedBox(
                    width: 44,
                    height: 44,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  )
                : IconBadge(icon: icon, color: color, size: 44),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
