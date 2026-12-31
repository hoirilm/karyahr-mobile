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
import '../../data/models/reimbursement_models.dart';
import '../../data/reimbursement_repository.dart';
import '../providers/reimbursement_controller.dart';

class ReimbursementsScreen extends ConsumerStatefulWidget {
  const ReimbursementsScreen({super.key});

  @override
  ConsumerState<ReimbursementsScreen> createState() =>
      _ReimbursementsScreenState();
}

class _ReimbursementsScreenState extends ConsumerState<ReimbursementsScreen> {
  String _statusFilter = 'all';
  bool _showPlafonDetails = false;

  bool _matchesFilter(String status) {
    return switch (_statusFilter) {
      'pending' => status == 'pending_manager' || status == 'pending_finance',
      'approved' => status == 'approved' || status == 'paid',
      'rejected' => status == 'rejected',
      'cancelled' => status == 'cancelled',
      _ => true,
    };
  }

  Future<void> _confirmCancel(
    BuildContext context,
    ReimbursementClaimItem claim,
  ) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Batalkan Klaim?',
      message:
          'Klaim ${claim.merchant} sebesar ${AppFormatters.rupiah(claim.amount)} akan dibatalkan.',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Kembali',
    );
    if (!confirmed || !context.mounted) return;

    try {
      final msg = await ref
          .read(reimbursementRepositoryProvider)
          .cancelClaim(claim.publicId);
      ref.invalidate(reimbursementsOverviewProvider);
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
    final overviewAsync = ref.watch(reimbursementsOverviewProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Reimbursement')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          context.push(AppRoutes.reimbursementNew);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan'),
      ),
      body: overviewAsync.when(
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
                      : 'Gagal memuat data reimbursement.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.invalidate(reimbursementsOverviewProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (overview) {
          final pendingCount = overview.claims
              .where(
                (e) =>
                    e.status == 'pending_manager' ||
                    e.status == 'pending_finance',
              )
              .length;
          final monthlyCategories =
              overview.categories.where((c) => c.monthlyLimit != null);
          final totalMonthlyLimit = monthlyCategories.fold<int>(
            0,
            (sum, c) => sum + c.monthlyLimit!,
          );
          final totalMonthlyUsed = monthlyCategories.fold<int>(
            0,
            (sum, c) => sum + c.monthlyUsed,
          );
          final totalMonthlyRemaining =
              (totalMonthlyLimit - totalMonthlyUsed).clamp(0, totalMonthlyLimit);
          final hasMonthlySummary = totalMonthlyLimit > 0;
          final annualUsedTotal = overview.categories.fold<int>(
            0,
            (sum, c) => sum + c.annualUsed,
          );

          return AppRefreshIndicator(
          onRefresh: () async {
            ref.invalidate(reimbursementsOverviewProvider);
            await ref.read(reimbursementsOverviewProvider.future);
          },
          child: ListView(
            physics: appRefreshPhysics,
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 98),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ScreenHeroCard(
                  watermarkIcon: Icons.receipt_long_rounded,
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
                              Icons.receipt_long_rounded,
                              size: 16,
                              color: Color(0xFF9FE8DB),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              hasMonthlySummary
                                  ? 'Sisa Plafon Bulan Ini'
                                  : 'Total Terpakai Tahun Ini',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white.withValues(alpha: 0.90),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (pendingCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF6C768)
                                    .withValues(alpha: 0.24),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFF6C768)
                                      .withValues(alpha: 0.45),
                                  width: 0.7,
                                ),
                              ),
                              child: Text(
                                '$pendingCount menunggu',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: const Color(0xFFFFE4A3),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppFormatters.rupiah(
                          hasMonthlySummary
                              ? totalMonthlyRemaining
                              : annualUsedTotal,
                        ),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (overview.categories.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Divider(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                        const SizedBox(height: 4),
                        Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _showPlafonDetails = !_showPlafonDetails,
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    _showPlafonDetails
                                        ? 'Sembunyikan detail plafon'
                                        : 'Detail plafon (${overview.categories.length} kategori)',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.88),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  AnimatedRotation(
                                    turns: _showPlafonDetails ? 0.5 : 0.0,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 18,
                                      color:
                                          Colors.white.withValues(alpha: 0.82),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: _showPlafonDetails
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Column(
                                    children: List.generate(
                                      (overview.categories.length / 2).ceil(),
                                      (rowIndex) {
                                        final leftIdx = rowIndex * 2;
                                        final rightIdx = leftIdx + 1;
                                        final hasRight = rightIdx <
                                            overview.categories.length;
                                        final leftCat =
                                            overview.categories[leftIdx];
                                        return Padding(
                                          padding: EdgeInsets.only(
                                            bottom: rightIdx <
                                                    overview.categories.length -
                                                        1
                                                ? 8
                                                : 0,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: _HeroCategoryTile(
                                                  category: leftCat,
                                                  onTap: () {
                                                    HapticFeedback
                                                        .selectionClick();
                                                    _showCategoryDetail(
                                                      context,
                                                      leftCat,
                                                    );
                                                  },
                                                ),
                                              ),
                                              if (hasRight) ...[
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: _HeroCategoryTile(
                                                    category: overview
                                                        .categories[rightIdx],
                                                    onTap: () {
                                                      HapticFeedback
                                                          .selectionClick();
                                                      _showCategoryDetail(
                                                        context,
                                                        overview.categories[
                                                            rightIdx],
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      'Riwayat Klaim',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    if (overview.claims.isNotEmpty)
                      Text(
                        '${overview.claims.length} total',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (overview.claims.isNotEmpty) ...[
                StatusFilterBar(
                  selected: _statusFilter,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onSelected: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _statusFilter = v);
                  },
                  options: [
                    (
                      value: 'all',
                      label: 'Semua',
                      count: overview.claims.length,
                    ),
                    (
                      value: 'pending',
                      label: 'Menunggu',
                      count: overview.claims
                          .where(
                            (e) =>
                                e.status == 'pending_manager' ||
                                e.status == 'pending_finance',
                          )
                          .length,
                    ),
                    (
                      value: 'approved',
                      label: 'Disetujui',
                      count: overview.claims
                          .where(
                            (e) => e.status == 'approved' || e.status == 'paid',
                          )
                          .length,
                    ),
                    (
                      value: 'rejected',
                      label: 'Ditolak',
                      count: overview.claims
                          .where((e) => e.status == 'rejected')
                          .length,
                    ),
                    (
                      value: 'cancelled',
                      label: 'Batal',
                      count: overview.claims
                          .where((e) => e.status == 'cancelled')
                          .length,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              Builder(
                builder: (_) {
                  final filtered = overview.claims
                      .where((c) => _matchesFilter(c.status))
                      .toList();

                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    child: filtered.isEmpty
                        ? Padding(
                            key: ValueKey('empty-$_statusFilter'),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: BalancedEmptyCard(
                              icon: Icons.receipt_long_outlined,
                              tintBg: colors.warningBg,
                              tintFg: colors.warningFg,
                              title: overview.claims.isEmpty
                                  ? 'Belum Ada Klaim'
                                  : 'Tidak Ada Hasil',
                              description: overview.claims.isEmpty
                                  ? 'Ketuk tombol + Ajukan di pojok kanan bawah untuk mengirim klaim beserta foto struk.'
                                  : 'Belum ada klaim reimbursement dengan status filter ini.',
                              steps: overview.claims.isEmpty
                                  ? const ['Upload Struk', 'Approval', 'Pencairan']
                                  : null,
                            ),
                          )
                        : Column(
                            key: ValueKey(
                              'list-$_statusFilter-${filtered.length}',
                            ),
                            children: List.generate(filtered.length, (index) {
                              final claim = filtered[index];
                              return Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: _ClaimCard(
                                  index: index,
                                  claim: claim,
                                  onViewReceipt: claim.hasReceipt
                                      ? () => showSecureAttachmentSheet(
                                            context,
                                            ref,
                                            title: 'Bukti Struk',
                                            subtitle:
                                                '${claim.merchant} • ${AppFormatters.rupiah(claim.amount)}',
                                            attachmentId: claim.receiptId,
                                            mimeType: claim.receiptMime,
                                            fileName: claim.receiptName,
                                          )
                                      : null,
                                  onCancel: claim.canCancel
                                      ? () => _confirmCancel(context, claim)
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
        );
        },
      ),
    );
  }

  void _showCategoryDetail(
    BuildContext context,
    ReimbursementCategoryItem category,
  ) {
    final theme = Theme.of(context);
    final colors = context.colors;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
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
                category.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (category.requiresReceipt)
                    const Chip(
                      label: Text('Wajib struk'),
                      visualDensity: VisualDensity.compact,
                    ),
                  Chip(
                    label: Text(
                      category.isTaxable ? 'Kena pajak' : 'Bebas pajak',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (category.monthlyLimit != null) ...[
                _DetailPlafonRow(
                  label: 'Bulan ini',
                  used: category.monthlyUsed,
                  limit: category.monthlyLimit!,
                  remaining: category.monthlyRemaining!,
                ),
                const SizedBox(height: 12),
              ],
              if (category.annualLimit != null)
                _DetailPlafonRow(
                  label: 'Tahun ini',
                  used: category.annualUsed,
                  limit: category.annualLimit!,
                  remaining: category.annualRemaining!,
                )
              else if (category.monthlyLimit == null)
                Text(
                  'Terpakai tahun ini: ${AppFormatters.rupiah(category.annualUsed)} (tanpa batas plafon).',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailPlafonRow extends StatelessWidget {
  const _DetailPlafonRow({
    required this.label,
    required this.used,
    required this.limit,
    required this.remaining,
  });

  final String label;
  final int used;
  final int limit;
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final progress = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              'Sisa ${AppFormatters.rupiah(remaining)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: colors.muted,
            color: progress >= 0.9
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Terpakai ${AppFormatters.rupiah(used)} dari ${AppFormatters.rupiah(limit)}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.mutedForeground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _HeroCategoryTile extends StatelessWidget {
  const _HeroCategoryTile({
    required this.category,
    required this.onTap,
  });

  final ReimbursementCategoryItem category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = category.monthlyProgress ?? category.annualProgress;
    final hasMonthly = category.monthlyLimit != null;
    final remaining =
        hasMonthly ? category.monthlyRemaining! : category.annualRemaining;
    final nearLimit = progress != null && progress >= 0.9;

    return Material(
      color: Colors.white.withValues(alpha: 0.11),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: nearLimit
                  ? const Color(0xFFF6C768).withValues(alpha: 0.48)
                  : Colors.white.withValues(alpha: 0.14),
              width: 0.7,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category.name,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.84),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 13,
                    color: Colors.white.withValues(alpha: 0.58),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                remaining != null
                    ? AppFormatters.rupiah(remaining)
                    : 'Tanpa plafon',
                style: TextStyle(
                  color: nearLimit ? const Color(0xFFFFE4A3) : Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (progress != null) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3.5,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    color: nearLimit
                        ? const Color(0xFFF6C768)
                        : const Color(0xFF9FE8DB),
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

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.index,
    required this.claim,
    this.onViewReceipt,
    this.onCancel,
  });

  final int index;
  final ReimbursementClaimItem claim;
  final VoidCallback? onViewReceipt;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    final (Color iconBg, Color iconFg, IconData icon) = switch (claim.status) {
      'approved' || 'paid' => (
          colors.successBg,
          colors.successFg,
          Icons.check_circle_outline_rounded,
        ),
      'pending_manager' || 'pending_finance' => (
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
          Icons.receipt_outlined,
        ),
    };

    return StaggeredEntrance(
      index: index,
      child: PressableScale(
        child: Card(
          clipBehavior: Clip.antiAlias,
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
                            claim.merchant,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppFormatters.dateShortWithDay(
                              claim.transactionDate,
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    RequestStatusBadge(status: claim.status),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      AppFormatters.rupiah(claim.effectiveAmount),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (claim.isPartiallyApproved) ...[
                      const SizedBox(width: 8),
                      Text(
                        AppFormatters.rupiah(claim.amount),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                          decoration: TextDecoration.lineThrough,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
                if (claim.isPartiallyApproved)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Disetujui sebagian oleh Finance',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.infoFg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    MetaPill(
                      icon: Icons.label_outline_rounded,
                      label: claim.categoryName,
                    ),
                    MetaPill(
                      icon: Icons.account_balance_outlined,
                      label: claim.payoutMethodLabel,
                    ),
                    if (claim.hasReceipt)
                      Material(
                        color: colors.accent,
                        borderRadius: BorderRadius.circular(999),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onViewReceipt?.call();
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
                                  claim.isImageReceipt
                                      ? Icons.receipt_outlined
                                      : Icons.picture_as_pdf_outlined,
                                  size: 13,
                                  color: colors.accentForeground,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  claim.isImageReceipt
                                      ? 'Lihat struk'
                                      : 'Struk PDF',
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
                  claim.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.86),
                  ),
                ),
                if (claim.decisionNote != null) ...[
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
                            'Catatan: ${claim.decisionNote}',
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
                    status: claim.status,
                    finalStageLabel: 'Finance',
                    isReimbursement: true,
                    expectedManagerName: claim.expectedManagerName,
                    managerApproverName: claim.managerApproverName,
                    finalApproverName: claim.financeApproverName,
                  ),
                ),
                if (onCancel != null) ...[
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
                        onCancel?.call();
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
    );
  }
}
