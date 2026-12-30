import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/security/biometric_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/payslip_models.dart';
import '../../utils/payslip_pdf_generator.dart';
import '../providers/payslip_controller.dart';

class PayslipDetailScreen extends ConsumerWidget {
  const PayslipDetailScreen({
    super.key,
    required this.publicId,
  });

  final String publicId;

  String _formatNominal(int amount, bool visible) =>
      visible ? AppFormatters.rupiah(amount) : 'Rp •••••••';

  Future<void> _toggleVisibility(
    BuildContext context,
    WidgetRef ref,
    bool currentlyVisible,
  ) async {
    if (currentlyVisible) {
      ref.read(payslipVisibilityProvider.notifier).setVisible(false);
      return;
    }

    final status = await ref.read(biometricGateProvider).authenticate(
          reason: 'Verifikasi identitas untuk menampilkan nominal slip gaji.',
        );
    if (!context.mounted) return;

    if (status == BiometricAuthStatus.cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verifikasi dibatalkan.')),
      );
      return;
    }

    ref.read(payslipVisibilityProvider.notifier).setVisible(true);
  }

  Future<void> _exportPdf(
    BuildContext context,
    WidgetRef ref,
    PayslipDetail detail,
  ) async {
    final status = await ref.read(biometricGateProvider).authenticate(
          reason: 'Verifikasi identitas untuk mengunduh/membagikan slip gaji.',
        );
    if (!context.mounted) return;
    if (status == BiometricAuthStatus.cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verifikasi dibatalkan.')),
      );
      return;
    }

    try {
      final user = ref.read(authControllerProvider).user;
      final bytes = await buildPayslipPdfBytes(detail: detail, user: user);
      final fileName =
          'Slip_Gaji_${detail.periodKey}_${user?.employee?.nip ?? 'KaryaHR'}.pdf';
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuat PDF slip gaji.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(payslipDetailProvider(publicId));
    final isVisible = ref.watch(payslipVisibilityProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Slip Gaji'),
        actions: [
          if (detailAsync.value != null)
            IconButton(
              onPressed: () => _exportPdf(context, ref, detailAsync.value!),
              tooltip: 'Unduh / Bagikan PDF',
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
          IconButton(
            onPressed: () => _toggleVisibility(context, ref, isVisible),
            tooltip: isVisible ? 'Sembunyikan nominal' : 'Tampilkan nominal',
            icon: Icon(
              isVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const SkeletonCardList(
          showSummaryCard: true,
          itemCount: 2,
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 10),
                Text(
                  error is ApiException
                      ? error.message
                      : 'Gagal memuat detail slip gaji.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.invalidate(payslipDetailProvider(publicId)),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (detail) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Card(
              color: colors.accent,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            detail.label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.accentForeground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        RequestStatusBadge(status: detail.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppFormatters.monthLabel(detail.periodKey),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.accentForeground,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Take Home Pay',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.accentForeground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatNominal(detail.takeHomePay, isVisible),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: colors.accentForeground,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Pendapatan: ${_formatNominal(detail.totalEarnings, isVisible)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.accentForeground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Potongan: ${_formatNominal(detail.totalDeductions, isVisible)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.accentForeground,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _LinesCard(
              title: 'Pendapatan',
              lines: detail.earnings,
              isVisible: isVisible,
              totalLabel: 'Total Pendapatan',
              totalAmount: detail.totalEarnings,
            ),
            const SizedBox(height: 14),
            _LinesCard(
              title: 'Potongan',
              lines: detail.deductions,
              isVisible: isVisible,
              totalLabel: 'Total Potongan',
              totalAmount: detail.totalDeductions,
            ),
            if (detail.benefits.isNotEmpty) ...[
              const SizedBox(height: 14),
              _LinesCard(
                title: 'Ditanggung Perusahaan (Benefit)',
                lines: detail.benefits,
                isVisible: isVisible,
              ),
            ],
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ringkasan Pajak & Kehadiran',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (detail.ptkpSnapshot != null)
                      _KVRow(label: 'Status PTKP', value: detail.ptkpSnapshot!),
                    if (detail.terCategory != null)
                      _KVRow(
                        label: 'Kategori TER',
                        value:
                            '${detail.terCategory}${detail.terRate != null ? ' (${(detail.terRate! * 100).toStringAsFixed(2)}%)' : ''}',
                      ),
                    _KVRow(
                      label: 'Penghasilan Bruto Pajak',
                      value: _formatNominal(detail.grossTaxable, isVisible),
                    ),
                    _KVRow(
                      label: 'Kehadiran',
                      value:
                          'Hadir ${detail.presentDays} hr • Telat ${detail.lateDays} hr (${detail.lateMinutes} mnt) • Alpa ${detail.absentDays} hr',
                    ),
                    if (detail.isTaxReconcile) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colors.infoBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Termasuk rekonsiliasi PPh 21 tahunan.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.infoFg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinesCard extends StatelessWidget {
  const _LinesCard({
    required this.title,
    required this.lines,
    required this.isVisible,
    this.totalLabel,
    this.totalAmount,
  });

  final String title;
  final List<PayslipLine> lines;
  final bool isVisible;
  final String? totalLabel;
  final int? totalAmount;

  String _fmt(int amount) =>
      isVisible ? AppFormatters.rupiah(amount) : 'Rp •••••••';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (lines.isEmpty)
              Text(
                'Tidak ada komponen.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.mutedForeground,
                ),
              )
            else
              ...lines.map(
                (line) => _KVRow(
                  label: line.label,
                  value: _fmt(line.amount),
                ),
              ),
            if (totalLabel != null && totalAmount != null) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      totalLabel!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    _fmt(totalAmount!),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KVRow extends StatelessWidget {
  const _KVRow({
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
