import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/approval_timeline.dart';
import '../../../../core/widgets/confirm_bottom_sheet.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../data/models/reimbursement_models.dart';
import '../../data/reimbursement_repository.dart';
import '../providers/reimbursement_controller.dart';

class ReimbursementsScreen extends ConsumerWidget {
  const ReimbursementsScreen({super.key});

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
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
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(reimbursementsOverviewProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Reimbursement')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.reimbursementNew),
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
        data: (overview) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(reimbursementsOverviewProvider);
            await ref.read(reimbursementsOverviewProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
            children: [
              if (overview.categories.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Plafon Kategori',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${overview.categories.length} kategori • Geser →',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 122,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: overview.categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, index) {
                      final cat = overview.categories[index];
                      return SizedBox(
                        width: 238,
                        child: _CategoryLimitCard(
                          category: cat,
                          onTap: () => _showCategoryDetail(context, cat),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Riwayat Klaim',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (overview.claims.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 32,
                        horizontal: 20,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 36,
                            color: colors.mutedForeground,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada klaim reimbursement.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...overview.claims.map(
                  (claim) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: _ClaimCard(
                      claim: claim,
                      onViewReceipt: claim.hasReceipt
                          ? () => _showReceiptPreview(context, ref, claim)
                          : null,
                      onCancel: claim.canCancel
                          ? () => _confirmCancel(context, ref, claim)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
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
                    Chip(
                      label: const Text('Wajib struk'),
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

  void _showReceiptPreview(
    BuildContext context,
    WidgetRef ref,
    ReimbursementClaimItem claim,
  ) {
    final colors = context.colors;
    final theme = Theme.of(context);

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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bukti Struk',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${claim.merchant} • ${AppFormatters.rupiah(claim.amount)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (claim.receiptId == null || !claim.isImageReceipt)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.muted,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.picture_as_pdf_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              claim.receiptName ?? 'Dokumen PDF',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'File PDF terlampir — dapat dibuka lengkap dari portal web.',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                FutureBuilder(
                  future: ref
                      .read(apiClientProvider)
                      .getBytes('/attachments/${claim.receiptId}'),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Container(
                        height: 220,
                        decoration: BoxDecoration(
                          color: colors.muted,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(strokeWidth: 2.4),
                      );
                    }
                    if (snapshot.hasError || !snapshot.hasData) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.muted,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          snapshot.error is ApiException
                              ? (snapshot.error! as ApiException).message
                              : 'Gagal memuat pratinjau struk.',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 380),
                            child: InteractiveViewer(
                              maxScale: 4.0,
                              child: Image.memory(
                                snapshot.data!,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Cubit untuk memperbesar${claim.receiptName != null ? ' • ${claim.receiptName}' : ''}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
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

class _CategoryLimitCard extends StatelessWidget {
  const _CategoryLimitCard({
    required this.category,
    required this.onTap,
  });

  final ReimbursementCategoryItem category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final progress = category.monthlyProgress ?? category.annualProgress;
    final hasMonthly = category.monthlyLimit != null;
    final primaryRemaining = hasMonthly
        ? category.monthlyRemaining!
        : category.annualRemaining;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (category.requiresReceipt)
                    Icon(
                      Icons.receipt_outlined,
                      size: 14,
                      color: colors.mutedForeground,
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    primaryRemaining != null
                        ? AppFormatters.rupiah(primaryRemaining)
                        : 'Tanpa Plafon',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasMonthly
                        ? 'Sisa bulan ini • ${AppFormatters.rupiah(category.monthlyLimit!)}'
                        : category.annualLimit != null
                            ? 'Sisa tahun ini • ${AppFormatters.rupiah(category.annualLimit!)}'
                            : 'Terpakai ${AppFormatters.rupiah(category.annualUsed)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedForeground,
                      fontSize: 10.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              if (progress != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: colors.muted,
                    color: progress >= 0.9
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                )
              else
                const SizedBox(height: 5),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.claim,
    this.onViewReceipt,
    this.onCancel,
  });

  final ReimbursementClaimItem claim;
  final VoidCallback? onViewReceipt;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    claim.merchant,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                RequestStatusBadge(status: claim.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              AppFormatters.rupiah(claim.amount),
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${claim.categoryName} • ${AppFormatters.dateShortWithDay(claim.transactionDate)} • ${claim.payoutMethodLabel}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              claim.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            if (claim.hasReceipt) ...[
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onViewReceipt,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        claim.isImageReceipt
                            ? Icons.receipt_outlined
                            : Icons.picture_as_pdf_outlined,
                        size: 14,
                        color: colors.accentForeground,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        claim.isImageReceipt ? 'Lihat struk' : 'Struk PDF',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.accentForeground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 14,
                        color: colors.accentForeground,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (claim.decisionNote != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.muted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Catatan: ${claim.decisionNote}',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
            const SizedBox(height: 12),
            ApprovalTimeline(
              status: claim.status,
              finalStageLabel: 'Finance',
              isReimbursement: true,
              expectedManagerName: claim.expectedManagerName,
              managerApproverName: claim.managerApproverName,
              finalApproverName: claim.financeApproverName,
            ),
            if (onCancel != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Batalkan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
