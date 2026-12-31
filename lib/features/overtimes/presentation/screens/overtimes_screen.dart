import 'package:flutter/services.dart';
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
import '../../../../core/widgets/screen_hero_card.dart';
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
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Lembur')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          context.push(AppRoutes.overtimeNew);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan'),
      ),
      body: listAsync.when(
        loading: () => const SkeletonCardList(showSummaryCard: true),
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
              .fold<int>(
                0,
                (sum, e) => sum + (e.approvedMinutes ?? e.durationMinutes),
              );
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 98),
              children: [
                ScreenHeroCard(
                  watermarkIcon: Icons.schedule_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.more_time_rounded,
                              size: 16,
                              color: Color(0xFF9FE8DB),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            'Ringkasan Lembur',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white.withValues(alpha: 0.90),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppFormatters.durationMinutes(approvedMinutes),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Total durasi lembur disetujui',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: HeroStatChip(
                              label: 'Menunggu',
                              value: '$pendingCount pengajuan',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: HeroStatChip(
                              label: 'Total Riwayat',
                              value: '${items.length} pengajuan',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Text(
                        'Riwayat Lembur',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const Spacer(),
                      if (items.isNotEmpty)
                        Text(
                          '${items.length} total',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (items.isNotEmpty) ...[
                  StatusFilterBar(
                    selected: _statusFilter,
                    onSelected: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _statusFilter = v);
                    },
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
                  const SizedBox(height: 14),
                ],
                Builder(
                  builder: (_) {
                    final filtered = items
                        .where((e) => _matchesFilter(e.status))
                        .toList();

                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      child: filtered.isEmpty
                          ? BalancedEmptyCard(
                              key: ValueKey('empty-$_statusFilter'),
                              icon: Icons.more_time_rounded,
                              tintBg: colors.infoBg,
                              tintFg: colors.infoFg,
                              title: items.isEmpty
                                  ? 'Belum Ada Pengajuan Lembur'
                                  : 'Tidak Ada Hasil',
                              description: items.isEmpty
                                  ? 'Ketuk tombol + Ajukan di pojok kanan bawah untuk mencatat jam lembur beserta buktinya.'
                                  : 'Belum ada pengajuan lembur dengan status filter ini.',
                              steps: items.isEmpty
                                  ? const ['Catat Jam', 'Verifikasi', 'Disetujui']
                                  : null,
                            )
                          : Column(
                              key: ValueKey(
                                'list-$_statusFilter-${filtered.length}',
                              ),
                              children: List.generate(filtered.length, (index) {
                                final item = filtered[index];
                                final (Color iconBg, Color iconFg, IconData icon) =
                                    switch (item.status) {
                                  'approved' => (
                                      colors.successBg,
                                      colors.successFg,
                                      Icons.check_circle_outline_rounded,
                                    ),
                                  'pending_manager' || 'pending_hr' => (
                                      colors.warningBg,
                                      colors.warningFg,
                                      Icons.hourglass_top_rounded,
                                    ),
                                  'rejected' => (
                                      theme.colorScheme.error.withValues(
                                        alpha: isDark ? 0.22 : 0.12,
                                      ),
                                      errorFg,
                                      Icons.cancel_outlined,
                                    ),
                                  _ => (
                                      colors.muted,
                                      colors.mutedForeground,
                                      Icons.event_busy_outlined,
                                    ),
                                };

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: StaggeredEntrance(
                                    index: index,
                                    child: PressableScale(
                                      child: Card(
                                        clipBehavior: Clip.antiAlias,
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.all(9),
                                                    decoration: BoxDecoration(
                                                      color: iconBg,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        13,
                                                      ),
                                                    ),
                                                    child: Icon(
                                                      icon,
                                                      size: 19,
                                                      color: iconFg,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 11),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          AppFormatters
                                                              .dateShortWithDay(
                                                            item.workDate,
                                                          ),
                                                          style: theme.textTheme
                                                              .titleSmall
                                                              ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            letterSpacing: -0.1,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 2),
                                                        Text(
                                                          '${item.startTime} – ${item.endTime}',
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            color: colors
                                                                .mutedForeground,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontFeatures: const [
                                                              FontFeature
                                                                  .tabularFigures(),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  RequestStatusBadge(
                                                    status: item.status,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 12),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: [
                                                  MetaPill(
                                                    icon: Icons.schedule_rounded,
                                                    label: AppFormatters
                                                        .durationMinutes(
                                                      item.durationMinutes,
                                                    ),
                                                  ),
                                                  if (item.hasAttachment)
                                                    Material(
                                                      color: colors.accent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
                                                      clipBehavior:
                                                          Clip.antiAlias,
                                                      child: InkWell(
                                                        onTap: () {
                                                          HapticFeedback
                                                              .selectionClick();
                                                          showSecureAttachmentSheet(
                                                            context,
                                                            ref,
                                                            title:
                                                                'Bukti Lembur',
                                                            subtitle:
                                                                '${AppFormatters.dateShortWithDay(item.workDate)} • ${item.startTime}–${item.endTime}',
                                                            attachmentId: item
                                                                .attachmentId,
                                                            mimeType: item
                                                                .attachmentMime,
                                                            fileName: item
                                                                .attachmentName,
                                                          );
                                                        },
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 10,
                                                            vertical: 5,
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                item.isImageAttachment
                                                                    ? Icons
                                                                        .attach_file_rounded
                                                                    : Icons
                                                                        .picture_as_pdf_outlined,
                                                                size: 13,
                                                                color: colors
                                                                    .accentForeground,
                                                              ),
                                                              const SizedBox(
                                                                width: 4,
                                                              ),
                                                              Text(
                                                                item.isImageAttachment
                                                                    ? 'Lihat bukti'
                                                                    : 'Bukti PDF',
                                                                style: theme
                                                                    .textTheme
                                                                    .labelSmall
                                                                    ?.copyWith(
                                                                  color: colors
                                                                      .accentForeground,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  fontSize: 10.5,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 2,
                                                              ),
                                                              Icon(
                                                                Icons
                                                                    .chevron_right_rounded,
                                                                size: 13,
                                                                color: colors
                                                                    .accentForeground,
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 10),
                                              Text(
                                                item.reason,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: theme
                                                      .colorScheme.onSurface
                                                      .withValues(alpha: 0.86),
                                                ),
                                              ),
                                              if (item.isPartiallyApproved) ...[
                                                const SizedBox(height: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: colors.infoBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      12,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'Durasi disetujui: ${AppFormatters.durationMinutes(item.approvedMinutes!)} (dari ${AppFormatters.durationMinutes(item.durationMinutes)})',
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      color: colors.infoFg,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                              if (item.decisionNote != null) ...[
                                                const SizedBox(height: 10),
                                                Container(
                                                  width: double.infinity,
                                                  padding:
                                                      const EdgeInsets.all(11),
                                                  decoration: BoxDecoration(
                                                    color: colors.infoBg
                                                        .withValues(alpha: 0.65),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      14,
                                                    ),
                                                    border: Border.all(
                                                      color: colors.infoFg
                                                          .withValues(
                                                        alpha: 0.16,
                                                      ),
                                                      width: 0.7,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .chat_bubble_outline_rounded,
                                                        size: 14,
                                                        color: colors.infoFg,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Text(
                                                          'Catatan: ${item.decisionNote}',
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            color:
                                                                colors.infoFg,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                              const SizedBox(height: 12),
                                              Container(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                  12,
                                                  12,
                                                  12,
                                                  10,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colors.muted.withValues(
                                                    alpha: isDark ? 0.45 : 0.6,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                                child: ApprovalTimeline(
                                                  status: item.status,
                                                  finalStageLabel: 'HR',
                                                  expectedManagerName:
                                                      item.expectedManagerName,
                                                  managerApproverName:
                                                      item.managerApproverName,
                                                  finalApproverName:
                                                      item.hrApproverName,
                                                ),
                                              ),
                                              if (item.canCancel) ...[
                                                const SizedBox(height: 6),
                                                Align(
                                                  alignment:
                                                      Alignment.centerRight,
                                                  child: TextButton.icon(
                                                    style:
                                                        TextButton.styleFrom(
                                                      foregroundColor: errorFg,
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 12,
                                                        vertical: 6,
                                                      ),
                                                    ),
                                                    onPressed: () {
                                                      HapticFeedback
                                                          .lightImpact();
                                                      _confirmCancel(
                                                        context,
                                                        item,
                                                      );
                                                    },
                                                    icon: const Icon(
                                                      Icons.cancel_outlined,
                                                      size: 17,
                                                    ),
                                                    label:
                                                        const Text('Batalkan'),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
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
