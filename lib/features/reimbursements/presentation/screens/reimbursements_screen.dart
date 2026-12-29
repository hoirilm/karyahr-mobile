import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/request_status_badge.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Klaim?'),
        content: Text(
          'Klaim ${claim.merchant} sebesar ${AppFormatters.rupiah(claim.amount)} akan dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 44),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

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
        loading: () => const Center(child: CircularProgressIndicator()),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (overview.categories.isNotEmpty) ...[
                Text(
                  'Plafon Kategori',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ...overview.categories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _CategoryLimitCard(category: cat),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                'Riwayat Klaim',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (overview.claims.isEmpty)
                Card(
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
                )
              else
                ...overview.claims.map(
                  (claim) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ClaimCard(
                      claim: claim,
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
}

class _CategoryLimitCard extends StatelessWidget {
  const _CategoryLimitCard({required this.category});

  final ReimbursementCategoryItem category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final progress = category.monthlyProgress ?? category.annualProgress;
    final hasMonthly = category.monthlyLimit != null;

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
                    category.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (category.requiresReceipt)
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
                      'Wajib struk',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (progress != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: colors.muted,
                  color: progress >= 0.9
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (hasMonthly)
              Text(
                'Bulan ini: ${AppFormatters.rupiah(category.monthlyUsed)} / ${AppFormatters.rupiah(category.monthlyLimit!)}'
                ' (sisa ${AppFormatters.rupiah(category.monthlyRemaining!)})',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            if (category.annualLimit != null)
              Text(
                'Tahun ini: ${AppFormatters.rupiah(category.annualUsed)} / ${AppFormatters.rupiah(category.annualLimit!)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            if (!hasMonthly && category.annualLimit == null)
              Text(
                'Terpakai tahun ini: ${AppFormatters.rupiah(category.annualUsed)} • Tanpa batas plafon',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.claim,
    this.onCancel,
  });

  final ReimbursementClaimItem claim;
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
            if (claim.receiptUrl != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.receipt_outlined,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Struk terlampir',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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
