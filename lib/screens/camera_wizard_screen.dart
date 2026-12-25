import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_strings.dart';
import '../services/cloud_sync.dart';
import '../services/history_store.dart';
import '../services/skin_classifier.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

/// Screen 2: guided capture wizard — tips -> capture -> check & analyze.
class CameraWizardScreen extends StatefulWidget {
  const CameraWizardScreen({super.key});

  @override
  State<CameraWizardScreen> createState() => _CameraWizardScreenState();
}

class _CameraWizardScreenState extends State<CameraWizardScreen> {
  final ImagePicker _picker = ImagePicker();

  int _step = 0; // 0 = capture, 1 = check & analyze
  Uint8List? _imageBytes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Start loading the model in the background so "Analyze" is faster.
    SkinClassifier.instance().ignore();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      // No maxWidth / imageQuality: keep the ORIGINAL file so the app sees
      // exactly the same pixels as Colab would for the same image.
      final XFile? file = await _picker.pickImage(source: source);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _step = 1;
      });
    } catch (e) {
      if (mounted) await showErrorDialog(context, e);
    }
  }

  Future<void> _analyze() async {
    final bytes = _imageBytes;
    if (bytes == null) return;

    setState(() => _busy = true);
    try {
      final classifier = await SkinClassifier.instance();
      final prediction = await classifier.classify(bytes);

      // Save to the scan history on the phone, then back it up to Firebase
      // in the background (only if the user turned cloud backup on).
      final record = await HistoryStore.instance.add(bytes, prediction);
      CloudSync.instance.uploadInBackground(record);
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            record: record,
            imageBytes: bytes,
          ),
        ),
      );

      // Back from result screen -> ready for a new photo.
      if (!mounted) return;
      setState(() {
        _imageBytes = null;
        _step = 0;
      });
    } catch (e) {
      if (mounted) await showErrorDialog(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'wizardTitle')),
        actions: const [LanguageToggleButton(), SizedBox(width: 12)],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _StepIndicator(current: _step),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _step == 0
                    ? _CaptureStep(
                        key: const ValueKey('capture'),
                        onCamera: () => _pick(ImageSource.camera),
                        onGallery: () => _pick(ImageSource.gallery),
                      )
                    : _PreviewStep(
                        key: const ValueKey('preview'),
                        imageBytes: _imageBytes!,
                        busy: _busy,
                        onRetake: () => setState(() {
                          _imageBytes = null;
                          _step = 0;
                        }),
                        onAnalyze: _analyze,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final steps = [
      (Icons.photo_camera_outlined, tr(context, 'stepCapture')),
      (Icons.fact_check_outlined, tr(context, 'stepCheck')),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: i <= current
                            ? AppColors.primary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: i <= current ? AppColors.heroGradient : null,
                        color: i <= current ? null : AppColors.background,
                        border: i <= current
                            ? null
                            : Border.all(color: AppColors.border),
                      ),
                      child: Icon(
                        i < current ? Icons.check_rounded : steps[i].$1,
                        size: 19,
                        color: i <= current ? Colors.white : AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      steps[i].$2,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            i == current ? FontWeight.w700 : FontWeight.w500,
                        color: i <= current ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CaptureStep extends StatelessWidget {
  const _CaptureStep({
    super.key,
    required this.onCamera,
    required this.onGallery,
  });

  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Center(
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.heroGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.30),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.add_a_photo_rounded,
              size: 48,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          tr(context, 'captureTitle'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 16),

        // Three short photo tips in one row
        Row(
          children: [
            Expanded(
              child: _TipChip(
                icon: Icons.wb_sunny_rounded,
                color: AppColors.amber,
                text: tr(context, 'tip1'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TipChip(
                icon: Icons.center_focus_strong_rounded,
                color: AppColors.primary,
                text: tr(context, 'tip2'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TipChip(
                icon: Icons.blur_off_rounded,
                color: AppColors.blue,
                text: tr(context, 'tip3'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _OptionCard(
          icon: Icons.photo_camera_rounded,
          color: AppColors.primary,
          title: tr(context, 'takePhoto'),
          subtitle: tr(context, 'takePhotoSub'),
          onTap: onCamera,
        ),
        const SizedBox(height: 12),
        _OptionCard(
          icon: Icons.photo_library_rounded,
          color: AppColors.purple,
          title: tr(context, 'fromGallery'),
          subtitle: tr(context, 'fromGallerySub'),
          onTap: onGallery,
        ),
      ],
    );
  }
}

class _TipChip extends StatelessWidget {
  const _TipChip({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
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
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconBadge(icon: icon, color: color, size: 54),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewStep extends StatelessWidget {
  const _PreviewStep({
    super.key,
    required this.imageBytes,
    required this.busy,
    required this.onRetake,
    required this.onAnalyze,
  });

  final Uint8List imageBytes;
  final bool busy;
  final VoidCallback onRetake;
  final VoidCallback onAnalyze;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        children: [
          Text(
            tr(context, 'previewTitle'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.memory(imageBytes, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : onRetake,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(tr(context, 'retake')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: busy ? null : onAnalyze,
                  icon: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.biotech_rounded),
                  label: Text(
                    busy ? tr(context, 'analyzing') : tr(context, 'analyze'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
