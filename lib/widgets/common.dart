import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/settings_store.dart';
import '../theme/app_theme.dart';

/// Pill button that switches between English and Urdu.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () {
        final next = appLanguage.value == AppLanguage.en
            ? AppLanguage.ur
            : AppLanguage.en;
        appLanguage.value = next;
        // Remember the choice for the next time the app opens.
        SettingsStore.instance.update((s) => s.copyWith(language: next));
      },
      style: TextButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      ),
      icon: const Icon(Icons.translate_rounded, size: 18),
      label: Text(
        tr(context, 'switchLang'),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Rounded square with a soft tinted background and a coloured icon.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
    this.solid = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: solid ? Colors.white : color, size: size * 0.52),
    );
  }
}

/// Soft amber banner reminding the user this is not a diagnosis.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, required this.textKey});

  final String textKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warnBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warn.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.shield_outlined,
            color: AppColors.warn,
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(context, textKey),
              style: const TextStyle(
                color: Color(0xFF7A4B12),
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bold section heading used inside cards.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    );
  }
}

/// Shows an error dialog with the given message.
Future<void> showErrorDialog(BuildContext context, Object error) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.error_outline_rounded, color: AppColors.mel),
      title: Text(tr(ctx, 'errorTitle')),
      content: Text('$error'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(tr(ctx, 'ok')),
        ),
      ],
    ),
  );
}
