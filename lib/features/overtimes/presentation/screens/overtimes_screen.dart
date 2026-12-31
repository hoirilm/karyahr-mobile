import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/approval_timeline.dart';
import '../../../../core/widgets/confirm_bottom_sheet.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/secure_attachment_preview.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_filter_bar.dart';
import '../../data/models/overtime_models.dart';
import '../../data/overtime_repository.dart';
import '../providers/overtime_controller.dart';

class OvertimesScreen extends ConsumerStatefulWidget {
  const OvertimesScreen({super.key});

  @override
  ConsumerState<OvertimesScreen> createState() => _OvertimesScreenState();
}

class _OvertimesScreenState extends ConsumerState<OvertimesScreen> {
  String _statusFilter = 'all';

  bool _matchesFilter(String status) {
    return switch (_statusFilter) {
      'pending' => status == 'pending_manager' || status == 'pending_hr',
      'approved' => status == 'approved',
      'rejected' => status == 'rejected',
      'cancelled' => status == 'cancelled',
      _ => true,
    };
  }

  Future<void> _confirmCancel(
    BuildContext context,
    OvertimeRequestItem item,
  ) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Batalkan Pengajuan Lembur?',
      message:
          'Pengajuan lembur tanggal ${AppFormatters.dateShortWithDay(item.workDate)} (${item.startTime}–${item.endTime}) akan dibatalkan.',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Kembali',
    );
    if (!confirmed || !context.mounted) return;

    try {
      final msg =
          await ref.read(overtimeRepositoryProvider).cancelOvertime(item.id);
      ref.invalidate(overtimesListProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(overtimesListProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Lembur')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.overtimeNew),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan'),
      ),
      body: listAsync.when(
        loading: () => const SkeletonCardList(itemCount: 4),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 10),
                Text(
                  error is ApiException
                      ? error.message
                      : 'Gagal memuat data lembur.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(overtimesListProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (items) {
          final approvedMinutes = items
              .where((e) => e.status == 'approved')
              .fold(0, (sum, e) => sum + e.durationMinutes);
          final pendingCount = items
              .where((e) =>
                  e.status == 'pending_manager' || e.status == 'pending_hr')
              .length;

          return AppRefreshIndicator(
            onRefresh: () async {
              ref.invalidate(overtimesListProvider);
              await ref.read(overtimesListProvider.future);
            },
            child: ListView(
              physics: appRefreshPhysics,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Card(
                        color: colors.successBg,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Disetujui',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.successFg,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppFormatters.durationMinutes(approvedMinutes),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: colors.successFg,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Card(
                        color: colors.warningBg,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Menunggu',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.warningFg,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$pendingCount pengajuan',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: colors.warningFg,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Riwayat Lembur',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (items.isNotEmpty) ...[
                  StatusFilterBar(
                    selected: _statusFilter,
                    onSelected: (v) => setState(() => _statusFilter = v),
                    options: [
                      (value: 'all', label: 'Semua', count: items.length),
                      (
                        value: 'pending',
                        label: 'Menunggu',
                        count: pendingCount,
                      ),
                      (
                        value: 'approved',
                        label: 'Disetujui',
                        count: items.where((e) => e.status == 'approved').length,
                      ),
                      (
                        value: 'rejected',
                        label: 'Ditolak',
                        count: items.where((e) => e.status == 'rejected').length,
                      ),
                      (
                        value: 'cancelled',
                        label: 'Batal',
                        count: items
                            .where((e) => e.status == 'cancelled')
                            .length,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Builder(
                  builder: (_) {
                    final filtered = items
                        .where((e) => _matchesFilter(e.status))
                        .toList();
                    if (filtered.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 32,
                            horizontal: 20,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.more_time_rounded,
                                size: 36,
                                color: colors.mutedForeground,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                items.isEmpty
                                    ? 'Belum ada pengajuan lembur.'
                                    : 'Tidak ada lembur dengan status ini.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.mutedForeground,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: filtered
                          .map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              AppFormatters.dateShortWithDay(
                                                item.workDate,
                                              ),
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          RequestStatusBadge(
                                            status: item.status,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${item.startTime} – ${item.endTime} • ${AppFormatters.durationMinutes(item.durationMinutes)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.reason,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: colors.mutedForeground,
                                        ),
                                      ),
                                      if (item.isPartiallyApproved) ...[
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.infoBg,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Durasi disetujui: ${AppFormatters.durationMinutes(item.approvedMinutes!)} (dari ${AppFormatters.durationMinutes(item.durationMinutes)})',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: colors.infoFg,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (item.hasAttachment) ...[
                                        const SizedBox(height: 8),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          onTap: () =>
                                              showSecureAttachmentSheet(
                                            context,
                                            ref,
                                            title: 'Bukti Lembur',
                                            subtitle:
                                                '${AppFormatters.dateShortWithDay(item.workDate)} • ${item.startTime}–${item.endTime}',
                                            attachmentId: item.attachmentId,
                                            mimeType: item.attachmentMime,
                                            fileName: item.attachmentName,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.accent,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  item.isImageAttachment
                                                      ? Icons
                                                          .attach_file_rounded
                                                      : Icons
                                                          .picture_as_pdf_outlined,
                                                  size: 14,
                                                  color:
                                                      colors.accentForeground,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  item.isImageAttachment
                                                      ? 'Lihat bukti'
                                                      : 'Bukti PDF',
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color:
                                                        colors.accentForeground,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (item.decisionNote != null) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: colors.muted,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Catatan: ${item.decisionNote}',
                                            style: theme.textTheme.labelSmall,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      ApprovalTimeline(
                                        status: item.status,
                                        finalStageLabel: 'HR',
                                        expectedManagerName:
                                            item.expectedManagerName,
                                        managerApproverName:
                                            item.managerApproverName,
                                        finalApproverName: item.hrApproverName,
                                      ),
                                      if (item.canCancel) ...[
                                        const SizedBox(height: 6),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: TextButton.icon(
                                            style: TextButton.styleFrom(
                                              foregroundColor:
                                                  theme.colorScheme.error,
                                            ),
                                            onPressed: () =>
                                                _confirmCancel(context, item),
                                            icon: const Icon(
                                              Icons.cancel_outlined,
                                              size: 18,
                                            ),
                                            label: const Text('Batalkan'),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
