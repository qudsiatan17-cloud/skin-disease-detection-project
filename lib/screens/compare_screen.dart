import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/scan_record.dart';
import '../services/history_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/scan_widgets.dart';

/// Puts two scans side by side (photos, dates, scores) so the user can see
/// whether a spot changed over time.
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  String? _olderId;
  String? _newerId;

  /// A change of 15 percentage points or more in any class, or a different
  /// top class, counts as a "big" change.
  static const double bigChange = 0.15;

  ScanRecord? _find(List<ScanRecord> list, String? id) {
    for (final r in list) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<void> _pick(List<ScanRecord> records, bool older) async {
    final chosen = await showModalBottomSheet<ScanRecord>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SectionTitle(tr(ctx, 'pickScan')),
            ),
            for (final r in records)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ScanTile(
                  record: r,
                  onTap: () => Navigator.of(ctx).pop(r),
                ),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    setState(() {
      if (older) {
        _olderId = chosen.id;
      } else {
        _newerId = chosen.id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'compareTitle')),
        actions: const [LanguageToggleButton(), SizedBox(width: 12)],
      ),
      body: ValueListenableBuilder<List<ScanRecord>>(
        valueListenable: HistoryStore.instance.records,
        builder: (context, records, _) {
          if (records.length < 2) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const IconBadge(
                      icon: Icons.compare_rounded,
                      color: AppColors.purple,
                      size: 72,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(context, 'needTwoScans'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            );
          }

          // Default: the two most recent scans (records are newest first).
          var newer = _find(records, _newerId) ?? records[0];
          var older = _find(records, _olderId) ?? records[1];
          if (older.createdAt.isAfter(newer.createdAt)) {
            final t = older;
            older = newer;
            newer = t;
          }

          final days = newer.createdAt.difference(older.createdAt).inDays;
          var maxDelta = 0.0;
          for (final l in newer.labels) {
            final d = (newer.scoreOf(l) - older.scoreOf(l)).abs();
            if (d > maxDelta) maxDelta = d;
          }
          final big =
              newer.topLabel != older.topLabel || maxDelta >= bigChange;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _ScanColumn(
                      title: tr(context, 'olderScan'),
                      record: older,
                      onTap: () => _pick(records, true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ScanColumn(
                      title: tr(context, 'newerScan'),
                      record: newer,
                      onTap: () => _pick(records, false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  tr(context, 'daysApart').replaceAll('{n}', '$days'),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 16),

              // Score change per class
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionTitle(tr(context, 'scoreChange')),
                      const SizedBox(height: 12),
                      for (final l in newer.labels)
                        _DeltaRow(
                          name: tr(context, 'name_$l'),
                          color: AppColors.forClass(l),
                          before: older.scoreOf(l),
                          after: newer.scoreOf(l),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Verdict
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (big ? AppColors.mel : AppColors.nev)
                      .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (big ? AppColors.mel : AppColors.nev)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(
                      icon: big
                          ? Icons.priority_high_rounded
                          : Icons.check_rounded,
                      color: big ? AppColors.mel : AppColors.nev,
                      size: 40,
                      solid: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SectionTitle(tr(context, 'changeTitle')),
                          const SizedBox(height: 6),
                          Text(
                            tr(context, big ? 'changeBig' : 'changeSmall'),
                            style: const TextStyle(
                                height: 1.45, color: AppColors.ink),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const DisclaimerBanner(textKey: 'resultDisclaimer'),
            ],
          );
        },
      ),
    );
  }
}

class _ScanColumn extends StatelessWidget {
  const _ScanColumn({
    required this.title,
    required this.record,
    required this.onTap,
  });

  final String title;
  final ScanRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, c) =>
                    ScanThumb(record: record, size: c.maxWidth),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ClassPill(label: record.topLabel),
                  const SizedBox(width: 6),
                  Text('${(record.topScore * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              Text(formatDate(record.createdAt),
                  style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 2),
              Text(tr(context, 'tapToChange'),
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.primary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeltaRow extends StatelessWidget {
  const _DeltaRow({
    required this.name,
    required this.color,
    required this.before,
    required this.after,
  });

  final String name;
  final Color color;
  final double before;
  final double after;

  @override
  Widget build(BuildContext context) {
    final delta = (after - before) * 100;
    final sign = delta > 0 ? '+' : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(name, style: const TextStyle(fontSize: 13))),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${(before * 100).toStringAsFixed(0)}% → '
              '${(after * 100).toStringAsFixed(0)}%  '
              '($sign${delta.toStringAsFixed(0)})',
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
