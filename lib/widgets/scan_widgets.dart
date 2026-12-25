import 'dart:io';

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/scan_record.dart';
import '../theme/app_theme.dart';

/// Square photo of a scan, or a placeholder if no photo is stored.
class ScanThumb extends StatelessWidget {
  const ScanThumb({super.key, required this.record, this.size = 56});

  final ScanRecord record;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: AppColors.background,
      child: Icon(Icons.image_not_supported_outlined,
          color: AppColors.muted, size: size * 0.4),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: record.imagePath.isEmpty
          ? placeholder
          : Image.file(
              File(record.imagePath),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
            ),
    );
  }
}

/// Small coloured pill with the class label, e.g. "NEV".
class ClassPill extends StatelessWidget {
  const ClassPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forClass(label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// One row of the history list.
class ScanTile extends StatelessWidget {
  const ScanTile({super.key, required this.record, this.onTap, this.trailing});

  final ScanRecord record;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final label = record.topLabel;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ScanThumb(record: record),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClassPill(label: label),
                        const SizedBox(width: 8),
                        Text(
                          '${(record.topScore * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: AppColors.forClass(label),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatDateTime(record.createdAt),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Icon(
                record.synced
                    ? Icons.cloud_done_rounded
                    : Icons.phone_android_rounded,
                size: 18,
                color: record.synced ? AppColors.primary : AppColors.muted,
              ),
              if (trailing != null) ...[const SizedBox(width: 4), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a short message at the bottom of the screen.
void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Yes / no dialog. Returns true when the user confirms.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmText,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(tr(ctx, 'cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return result ?? false;
}
