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
import '../../data/leave_repository.dart';
import '../../data/models/leave_models.dart';
import '../providers/leave_controller.dart';

class LeavesScreen extends ConsumerStatefulWidget {
  const LeavesScreen({super.key});

  @override
  ConsumerState<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends ConsumerState<LeavesScreen> {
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
    LeaveRequestItem item,
  ) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Batalkan Pengajuan?',
      message:
          'Pengajuan ${item.leaveTypeName} (${AppFormatters.dateShortWithDay(item.startDate)}) akan dibatalkan.',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Kembali',
    );
    if (!confirmed || !context.mounted) return;

    try {
      final msg = await ref.read(leaveRepositoryProvider).cancelLeave(item.id);
      ref.invalidate(leavesOverviewProvider);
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
    final overviewAsync = ref.watch(leavesOverviewProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Cuti & Izin')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          context.push(AppRoutes.leaveNew);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan'),
      ),
      body: overviewAsync.when(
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
                      : 'Gagal memuat data cuti & izin.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(leavesOverviewProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (overview) => AppRefreshIndicator(
          onRefresh: () async {
            ref.invalidate(leavesOverviewProvider);
            await ref.read(leavesOverviewProvider.future);
          },
          child: ListView(
            physics: appRefreshPhysics,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 98),
            children: [
              if (overview.balance != null) ...[
                _BalanceCard(balance: overview.balance!),
                const SizedBox(height: 20),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Text(
                      'Riwayat Pengajuan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    if (overview.requests.isNotEmpty)
                      Text(
                        '${overview.requests.length} total',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (overview.requests.isNotEmpty) ...[
                StatusFilterBar(
                  selected: _statusFilter,
                  onSelected: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _statusFilter = v);
                  },
                  options: [
                    (
                      value: 'all',
                      label: 'Semua',
                      count: overview.requests.length,
                    ),
                    (
                      value: 'pending',
                      label: 'Menunggu',
                      count: overview.requests
                          .where(
                            (e) =>
                                e.status == 'pending_manager' ||
                                e.status == 'pending_hr',
                          )
                          .length,
                    ),
                    (
                      value: 'approved',
                      label: 'Disetujui',
                      count: overview.requests
                          .where((e) => e.status == 'approved')
                          .length,
                    ),
                    (
                      value: 'rejected',
                      label: 'Ditolak',
                      count: overview.requests
                          .where((e) => e.status == 'rejected')
                          .length,
                    ),
                    (
                      value: 'cancelled',
                      label: 'Batal',
                      count: overview.requests
                          .where((e) => e.status == 'cancelled')
                          .length,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              Builder(
                builder: (_) {
                  final filtered = overview.requests
                      .where((e) => _matchesFilter(e.status))
                      .toList();

                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    child: filtered.isEmpty
                        ? BalancedEmptyCard(
                            key: ValueKey('empty-$_statusFilter'),
                            icon: Icons.event_note_outlined,
                            tintBg: colors.accent,
                            tintFg: colors.accentForeground,
                            title: overview.requests.isEmpty
                                ? 'Belum Ada Pengajuan Cuti'
                                : 'Tidak Ada Hasil',
                            description: overview.requests.isEmpty
                                ? 'Ketuk tombol + Ajukan di pojok kanan bawah untuk mulai mengajukan cuti atau izin Anda.'
                                : 'Belum ada pengajuan cuti dengan status filter ini.',
                            steps: overview.requests.isEmpty
                                ? const ['Isi Form', 'Approval', 'Disetujui']
                                : null,
                          )
                        : Column(
                            key: ValueKey('list-$_statusFilter-${filtered.length}'),
                            children: List.generate(filtered.length, (index) {
                              final item = filtered[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _LeaveRequestCard(
                                  index: index,
                                  item: item,
                                  onViewAttachment: item.hasAttachment
                                      ? () => showSecureAttachmentSheet(
                                            context,
                                            ref,
                                            title: 'Lampiran Cuti / Izin',
                                            subtitle:
                                                '${item.leaveTypeName} • ${AppFormatters.dateShortWithDay(item.startDate)}',
                                            attachmentId: item.attachmentId,
                                            mimeType: item.attachmentMime,
                                            fileName: item.attachmentName,
                                          )
                                      : null,
                                  onCancel: item.canCancel
                                      ? () => _confirmCancel(context, item)
                                      : null,
                                ),
                              );
                            }),
                          ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final LeaveBalance balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final total = balance.totalAvailable;
    final ratio = total > 0 ? (balance.remainingDays / total).clamp(0.0, 1.0) : 0.0;
    final remainingText =
        balance.remainingDays == balance.remainingDays.roundToDouble()
            ? balance.remainingDays.round().toString()
            : balance.remainingDays.toStringAsFixed(1);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, anim, child) {
        return Opacity(
          opacity: anim,
          child: Transform.translate(
            offset: Offset(0, (1.0 - anim) * 10),
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF1A5A56),
                    Color(0xFF143C42),
                    Color(0xFF0E2530),
                  ]
                : const [
                    Color(0xFF009688),
                    Color(0xFF00776A),
                    Color(0xFF005148),
                  ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.20),
            width: 0.85,
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? const Color(0xFF071B20) : const Color(0xFF005D52))
                  .withValues(alpha: isDark ? 0.40 : 0.26),
              blurRadius: 24,
              spreadRadius: -4,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27.2),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -34,
                child: IgnorePointer(
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          Colors.white.withValues(alpha: isDark ? 0.06 : 0.10),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: -14,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -0.20,
                    child: Icon(
                      Icons.beach_access_rounded,
                      size: 88,
                      color:
                          Colors.white.withValues(alpha: isDark ? 0.07 : 0.10),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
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
                            Icons.event_available_rounded,
                            size: 16,
                            color: Color(0xFF9FE8DB),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            '${balance.leaveType} ${balance.year}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white.withValues(alpha: 0.90),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${(ratio * 100).round()}% sisa',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          remainingText,
                          style: theme.textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.0,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Text(
                            'hari tersisa',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.80),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: ratio),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 7,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.18),
                            color: const Color(0xFF9FE8DB),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _BalanceStatChip(
                            label: 'Kuota',
                            value: AppFormatters.daysLabel(balance.quotaDays),
                          ),
                        ),
                        if (balance.carryOver > 0) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: _BalanceStatChip(
                              label: 'Carry-over',
                              value: AppFormatters.daysLabel(balance.carryOver),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        Expanded(
                          child: _BalanceStatChip(
                            label: 'Terpakai',
                            value: AppFormatters.daysLabel(balance.usedDays),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceStatChip extends StatelessWidget {
  const _BalanceStatChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _LeaveRequestCard extends StatefulWidget {
  const _LeaveRequestCard({
    required this.index,
    required this.item,
    this.onViewAttachment,
    this.onCancel,
  });

  final int index;
  final LeaveRequestItem item;
  final VoidCallback? onViewAttachment;
  final VoidCallback? onCancel;

  @override
  State<_LeaveRequestCard> createState() => _LeaveRequestCardState();
}

class _LeaveRequestCardState extends State<_LeaveRequestCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    final (Color iconBg, Color iconFg, IconData icon) = switch (item.status) {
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
          theme.colorScheme.error.withValues(alpha: isDark ? 0.22 : 0.12),
          errorFg,
          Icons.cancel_outlined,
        ),
      _ => (
          colors.muted,
          colors.mutedForeground,
          Icons.event_busy_outlined,
        ),
    };

    final dateRange = item.startDate == item.endDate
        ? AppFormatters.dateShortWithDay(item.startDate)
        : '${AppFormatters.dateShortWithDay(item.startDate)} – ${AppFormatters.dateShortWithDay(item.endDate)}';

    final delayMs = (widget.index * 45).clamp(0, 270);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 320 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, anim, child) {
        return Opacity(
          opacity: anim.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - anim) * 12),
            child: child,
          ),
        );
      },
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(icon, size: 19, color: iconFg),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.leaveTypeName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              dateRange,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.mutedForeground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      RequestStatusBadge(status: item.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _MetaPill(
                        icon: Icons.timelapse_rounded,
                        label: AppFormatters.daysLabel(item.daysCount),
                      ),
                      if (item.delegateName != null)
                        _MetaPill(
                          icon: Icons.person_outline_rounded,
                          label: 'Delegasi: ${item.delegateName}',
                        ),
                      if (item.hasAttachment)
                        Material(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(999),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onViewAttachment?.call();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item.isImageAttachment
                                        ? Icons.attach_file_rounded
                                        : Icons.picture_as_pdf_outlined,
                                    size: 13,
                                    color: colors.accentForeground,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.isImageAttachment
                                        ? 'Lihat lampiran'
                                        : 'Lampiran PDF',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.accentForeground,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 13,
                                    color: colors.accentForeground,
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
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.86),
                    ),
                  ),
                  if (item.decisionNote != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: colors.infoBg.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colors.infoFg.withValues(alpha: 0.16),
                          width: 0.7,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 14,
                            color: colors.infoFg,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Catatan: ${item.decisionNote}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.infoFg,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                    decoration: BoxDecoration(
                      color: colors.muted.withValues(alpha: isDark ? 0.45 : 0.6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ApprovalTimeline(
                      status: item.status,
                      finalStageLabel: 'HR',
                      expectedManagerName: item.expectedManagerName,
                      managerApproverName: item.managerApproverName,
                      finalApproverName: item.hrApproverName,
                    ),
                  ),
                  if (widget.onCancel != null) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: errorFg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          widget.onCancel?.call();
                        },
                        icon: const Icon(Icons.cancel_outlined, size: 17),
                        label: const Text('Batalkan'),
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
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: colors.mutedForeground),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.mutedForeground,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}
