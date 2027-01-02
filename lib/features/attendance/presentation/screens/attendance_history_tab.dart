import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/screen_hero_card.dart';
import '../../../../core/widgets/secure_attachment_preview.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../data/models/attendance_models.dart';
import '../providers/attendance_controller.dart';
import '../widgets/attendance_status_badge.dart';

/// Tab Riwayat Absensi Bulanan dengan pemilih bulan, toggle Daftar/Kalender,
/// ringkasan, dan detail.
class AttendanceHistoryTab extends ConsumerStatefulWidget {
  const AttendanceHistoryTab({super.key});

  @override
  ConsumerState<AttendanceHistoryTab> createState() =>
      _AttendanceHistoryTabState();
}

class _AttendanceHistoryTabState extends ConsumerState<AttendanceHistoryTab> {
  bool _showCalendar = false;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedHistoryMonthProvider);
    final currentMonth = AppFormatters.toMonthParam(DateTime.now());
    final canGoNext = month.compareTo(currentMonth) < 0;
    final historyAsync = ref.watch(attendanceHistoryProvider(month));
    final tz = ref.watch(attendanceTodayProvider).value?.timezone ?? 'Asia/Jakarta';
    final tzAbbr = AppFormatters.timezoneAbbr(tz);
    final theme = Theme.of(context);
    final colors = context.colors;

    return AppRefreshIndicator(
      onRefresh: () async {
        ref.invalidate(attendanceHistoryProvider(month));
        try {
          await ref.read(attendanceHistoryProvider(month).future);
        } catch (_) {
          // Error tampil di UI state AsyncValue.error.
        }
      },
      child: ListView(
        physics: appRefreshPhysics,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 114),
        children: [
          historyAsync.when(
            loading: () => const SkeletonCardList(
              shrinkWrap: true,
              showSummaryCard: true,
              padding: EdgeInsets.zero,
              itemCount: 3,
            ),
            error: (error, _) {
              final message = error is ApiException
                  ? error.message
                  : 'Gagal memuat riwayat absensi.';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MonthHeaderCard(
                    month: month,
                    canGoNext: canGoNext,
                    onPrev: () {
                      HapticFeedback.selectionClick();
                      ref
                          .read(selectedHistoryMonthProvider.notifier)
                          .shiftMonth(-1);
                    },
                    onNext: canGoNext
                        ? () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(selectedHistoryMonthProvider.notifier)
                                .shiftMonth(1);
                          }
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 32,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            message,
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => ref
                                .invalidate(attendanceHistoryProvider(month)),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
            data: (history) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HistoryHeroCard(
                  month: month,
                  canGoNext: canGoNext,
                  history: history,
                  onPrev: () {
                    HapticFeedback.selectionClick();
                    ref
                        .read(selectedHistoryMonthProvider.notifier)
                        .shiftMonth(-1);
                  },
                  onNext: canGoNext
                      ? () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(selectedHistoryMonthProvider.notifier)
                              .shiftMonth(1);
                        }
                      : null,
                ),
                const SizedBox(height: 14),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.view_list_rounded, size: 18),
                      label: Text('Daftar'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.calendar_month_rounded, size: 18),
                      label: Text('Kalender'),
                    ),
                  ],
                  selected: {_showCalendar},
                  onSelectionChanged: (sel) {
                    HapticFeedback.selectionClick();
                    setState(() => _showCalendar = sel.first);
                  },
                ),
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  child: _showCalendar
                      ? KeyedSubtree(
                          key: ValueKey('cal-$month'),
                          child: _MonthlyCalendarCard(
                            monthKey: month,
                            records: history.records,
                            onSelectRecord: (record) => _showRecordDetail(
                              context,
                              record: record,
                              tzAbbr: tzAbbr,
                            ),
                          ),
                        )
                      : history.records.isEmpty
                          ? BalancedEmptyCard(
                              key: ValueKey('empty-$month'),
                              icon: Icons.event_busy_rounded,
                              tintBg: colors.accent,
                              tintFg: colors.accentForeground,
                              title: 'Belum Ada Riwayat Absensi',
                              description:
                                  'Catatan jam masuk, pulang, dan durasi kerja untuk ${AppFormatters.monthLabel(month)} akan tampil di sini setelah Anda melakukan Clock-In dari tab Beranda.',
                            )
                          : Column(
                              key: ValueKey(
                                'list-$month-${history.records.length}',
                              ),
                              children: List.generate(
                                history.records.length,
                                (index) {
                                  final record = history.records[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: StaggeredEntrance(
                                      index: index,
                                      child: PressableScale(
                                        child: _RecordCard(
                                          record: record,
                                          tzAbbr: tzAbbr,
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            _showRecordDetail(
                                              context,
                                              record: record,
                                              tzAbbr: tzAbbr,
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRecordDetail(
    BuildContext context, {
    required AttendanceRecord record,
    required String tzAbbr,
  }) {
    final theme = Theme.of(context);
    final colors = context.colors;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppFormatters.dateShortWithDay(record.workDate),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AttendanceStatusBadge(status: record.status),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.muted,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      AppFormatters.workModeLabel(record.workMode),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (record.needsReview) const NeedsReviewBadge(),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Clock-In',
                value: record.hasClockedIn
                    ? '${AppFormatters.isoClockTime(record.clockInAt)} $tzAbbr'
                    : '-',
              ),
              if (record.clockInDistanceM != null)
                _DetailRow(
                  label: 'Jarak Clock-In',
                  value: AppFormatters.distanceMeters(record.clockInDistanceM!),
                ),
              _DetailRow(
                label: 'Clock-Out',
                value: record.hasClockedOut
                    ? '${AppFormatters.isoClockTime(record.clockOutAt)} $tzAbbr'
                    : '-',
              ),
              if (record.clockOutDistanceM != null)
                _DetailRow(
                  label: 'Jarak Clock-Out',
                  value:
                      AppFormatters.distanceMeters(record.clockOutDistanceM!),
              ),
              _DetailRow(
                label: 'Durasi Kerja',
                value: record.workMinutes > 0
                    ? AppFormatters.durationMinutes(record.workMinutes)
                    : '-',
              ),
              if (record.lateMinutes > 0)
                _DetailRow(
                  label: 'Terlambat',
                  value: AppFormatters.durationMinutes(record.lateMinutes),
                ),
              if (record.earlyLeaveMinutes > 0)
                _DetailRow(
                  label: 'Pulang Cepat',
                  value:
                      AppFormatters.durationMinutes(record.earlyLeaveMinutes),
                ),
              _DetailRow(
                label: 'Foto Selfie',
                value:
                    'Masuk: ${record.clockInSelfieUrl != null ? 'Ada' : '-'} • Pulang: ${record.clockOutSelfieUrl != null ? 'Ada' : '-'}',
              ),
              if (record.clockInSelfieId != null ||
                  record.clockOutSelfieId != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (record.clockInSelfieId != null)
                      ActionChip(
                        avatar: const Icon(Icons.camera_front_rounded, size: 16),
                        label: const Text('Lihat Selfie Masuk'),
                        onPressed: () => showSecureAttachmentSheet(
                          context,
                          ref,
                          title: 'Selfie Clock-In',
                          subtitle:
                              '${AppFormatters.dateShortWithDay(record.workDate)} • ${AppFormatters.isoClockTime(record.clockInAt)} $tzAbbr',
                          attachmentId: record.clockInSelfieId,
                          mimeType: 'image/jpeg',
                        ),
                      ),
                    if (record.clockOutSelfieId != null)
                      ActionChip(
                        avatar: const Icon(Icons.camera_front_rounded, size: 16),
                        label: const Text('Lihat Selfie Pulang'),
                        onPressed: () => showSecureAttachmentSheet(
                          context,
                          ref,
                          title: 'Selfie Clock-Out',
                          subtitle:
                              '${AppFormatters.dateShortWithDay(record.workDate)} • ${AppFormatters.isoClockTime(record.clockOutAt)} $tzAbbr',
                          attachmentId: record.clockOutSelfieId,
                          mimeType: 'image/jpeg',
                        ),
                      ),
                  ],
                ),
              ],
              if (record.notes != null && record.notes!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.muted,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.notes!,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthHeaderCard extends StatelessWidget {
  const _MonthHeaderCard({
    required this.month,
    required this.canGoNext,
    required this.onPrev,
    this.onNext,
  });

  final String month;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: [
            IconButton(
              onPressed: onPrev,
              tooltip: 'Bulan sebelumnya',
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                AppFormatters.monthLabel(month),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              onPressed: onNext,
              tooltip: 'Bulan berikutnya',
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryHeroCard extends StatelessWidget {
  const _HistoryHeroCard({
    required this.month,
    required this.canGoNext,
    required this.history,
    required this.onPrev,
    this.onNext,
  });

  final String month;
  final bool canGoNext;
  final AttendanceHistoryResponse history;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final attendedTotal =
        history.presentCount + history.lateCount + history.wfaCount;

    return ScreenHeroCard(
      watermarkIcon: Icons.calendar_month_rounded,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: onPrev,
                tooltip: 'Bulan sebelumnya',
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      AppFormatters.monthLabel(month),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      history.totalWorkMinutes > 0
                          ? '$attendedTotal hari hadir • ${AppFormatters.durationMinutes(history.totalWorkMinutes)}'
                          : '$attendedTotal hari hadir bulan ini',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 10.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white
                      .withValues(alpha: canGoNext ? 0.14 : 0.06),
                  foregroundColor: Colors.white,
                  disabledForegroundColor:
                      Colors.white.withValues(alpha: 0.35),
                  minimumSize: const Size(44, 44),
                ),
                onPressed: onNext,
                tooltip: 'Bulan berikutnya',
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeroMiniStat(
                  label: 'Hadir',
                  value: '${history.presentCount}',
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _HeroMiniStat(
                  label: 'Terlambat',
                  value: '${history.lateCount}',
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _HeroMiniStat(
                  label: 'WFA',
                  value: '${history.wfaCount}',
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _HeroMiniStat(
                  label: 'Tinjauan',
                  value: '${history.reviewCount}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.7,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.tzAbbr,
    required this.onTap,
  });

  final AttendanceRecord record;
  final String tzAbbr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    final (Color iconBg, Color iconFg, IconData icon) = switch (record.status) {
      'present' => (
          colors.successBg,
          colors.successFg,
          Icons.check_circle_outline_rounded,
        ),
      'late' => (
          colors.warningBg,
          colors.warningFg,
          Icons.schedule_rounded,
        ),
      'wfa' => (
          colors.infoBg,
          colors.infoFg,
          Icons.home_work_outlined,
        ),
      _ => (
          colors.muted,
          colors.mutedForeground,
          Icons.event_note_outlined,
        ),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 18, color: iconFg),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      AppFormatters.dateShortWithDay(record.workDate),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                  AttendanceStatusBadge(status: record.status),
                ],
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  MetaPill(
                    icon: Icons.login_rounded,
                    label:
                        '${AppFormatters.isoClockTime(record.clockInAt)} $tzAbbr',
                  ),
                  const SizedBox(width: 6),
                  MetaPill(
                    icon: Icons.logout_rounded,
                    label:
                        '${AppFormatters.isoClockTime(record.clockOutAt)} $tzAbbr',
                  ),
                  const Spacer(),
                  if (record.workMinutes > 0)
                    Text(
                      AppFormatters.durationMinutes(record.workMinutes),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              if (record.needsReview || record.lateMinutes > 0) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (record.needsReview) const NeedsReviewBadge(),
                    if (record.lateMinutes > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.muted,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Terlambat ${AppFormatters.durationMinutes(record.lateMinutes)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                            fontWeight: FontWeight.w600,
                          ),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyCalendarCard extends StatelessWidget {
  const _MonthlyCalendarCard({
    required this.monthKey,
    required this.records,
    required this.onSelectRecord,
  });

  final String monthKey;
  final List<AttendanceRecord> records;
  final void Function(AttendanceRecord record) onSelectRecord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final parts = monthKey.split('-');
    final year = parts.length == 2 ? int.tryParse(parts[0]) ?? 2026 : 2026;
    final month = parts.length == 2 ? int.tryParse(parts[1]) ?? 1 : 1;

    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Monday = 1
    final now = DateTime.now();

    final byDay = <int, AttendanceRecord>{};
    for (final rec in records) {
      final dt = DateTime.tryParse(rec.workDate);
      if (dt != null && dt.year == year && dt.month == month) {
        byDay[dt.day] = rec;
      }
    }

    Color statusColor(AttendanceRecord rec) {
      if (rec.needsReview) return theme.colorScheme.error;
      return switch (rec.status.toLowerCase()) {
        'late' => colors.warningFg,
        'wfa' => colors.infoFg,
        'present' => colors.successFg,
        _ => theme.colorScheme.primary,
      };
    }

    Color statusBg(AttendanceRecord rec) {
      if (rec.needsReview) {
        return theme.colorScheme.error.withValues(alpha: 0.14);
      }
      return switch (rec.status.toLowerCase()) {
        'late' => colors.warningBg,
        'wfa' => colors.infoBg,
        'present' => colors.successBg,
        _ => colors.accent,
      };
    }

    const dayHeaders = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: dayHeaders
                  .map(
                    (label) => Expanded(
                      child: Center(
                        child: Text(
                          label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            for (var r = 0; r < rows; r++) ...[
              Row(
                children: List.generate(7, (c) {
                  final cellIndex = r * 7 + c;
                  final day = cellIndex - leadingBlanks + 1;
                  if (day < 1 || day > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 44));
                  }
                  final rec = byDay[day];
                  final isToday = now.year == year &&
                      now.month == month &&
                      now.day == day;
                  final isWeekend = c >= 5;

                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: rec != null ? () => onSelectRecord(rec) : null,
                      child: Container(
                        height: 44,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: rec != null ? statusBg(rec) : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday
                              ? Border.all(
                                  color: theme.colorScheme.primary,
                                  width: 1.8,
                                )
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: rec != null || isToday
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: rec != null
                                    ? statusColor(rec)
                                    : isWeekend
                                        ? colors.mutedForeground
                                            .withValues(alpha: 0.65)
                                        : theme.colorScheme.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (rec != null) ...[
                              const SizedBox(height: 2),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: statusColor(rec),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              if (r < rows - 1) const SizedBox(height: 2),
            ],
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _LegendDot(label: 'Hadir', color: colors.successFg),
                _LegendDot(label: 'Terlambat', color: colors.warningFg),
                _LegendDot(label: 'WFA', color: colors.infoFg),
                _LegendDot(label: 'Tinjauan', color: theme.colorScheme.error),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Ketuk tanggal berwarna untuk melihat detail absensi.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.colors.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
