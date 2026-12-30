import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/security/biometric_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../data/models/bupot_models.dart';
import '../../utils/bupot_pdf_generator.dart';
import '../providers/bupot_controller.dart';
import '../providers/payslip_controller.dart';

/// Layar Bukti Potong Pajak Tahunan (Formulir 1721-A1) owner-only dengan
/// sensor nominal default, proteksi biometrik, dan ekspor PDF in-memory.
class BupotScreen extends ConsumerWidget {
  const BupotScreen({super.key});

  String _fmt(int amount, bool visible) =>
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
          reason:
              'Verifikasi identitas untuk menampilkan nominal Bukti Potong 1721-A1.',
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
    Bupot1721A1Response data,
  ) async {
    final status = await ref.read(biometricGateProvider).authenticate(
          reason: 'Verifikasi identitas untuk mengunduh Bukti Potong 1721-A1.',
        );
    if (!context.mounted) return;
    if (status == BiometricAuthStatus.cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verifikasi dibatalkan.')),
      );
      return;
    }

    try {
      final bytes = await buildBupotPdfBytes(data);
      final name =
          'Bupot_1721A1_${data.bupot.year}_${data.employee.nip.isEmpty ? 'KaryaHR' : data.employee.nip}.pdf';
      await Printing.sharePdf(bytes: bytes, filename: name);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuat PDF 1721-A1.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = ref.watch(bupotSelectedYearProvider);
    final bupotAsync = ref.watch(bupot1721A1Provider(year));
    final isVisible = ref.watch(payslipVisibilityProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bukti Potong 1721-A1'),
        actions: [
          if (bupotAsync.value != null)
            IconButton(
              onPressed: () => _exportPdf(context, ref, bupotAsync.value!),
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            shape: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () =>
                        ref.read(bupotSelectedYearProvider.notifier).shift(-1),
                    tooltip: 'Tahun sebelumnya',
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      'Tahun Pajak $year',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    onPressed: year < DateTime.now().year
                        ? () => ref
                            .read(bupotSelectedYearProvider.notifier)
                            .shift(1)
                        : null,
                    tooltip: 'Tahun berikutnya',
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          bupotAsync.when(
            loading: () => const SkeletonCardList(
              shrinkWrap: true,
              showSummaryCard: true,
              padding: EdgeInsets.zero,
              itemCount: 3,
            ),
            error: (error, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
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
                          : 'Gagal memuat Bukti Potong 1721-A1.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () =>
                          ref.invalidate(bupot1721A1Provider(year)),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ),
            data: (data) {
              final b = data.bupot;
              final emp = data.employee;
              final comp = data.company;
              const months = [
                'Jan',
                'Feb',
                'Mar',
                'Apr',
                'Mei',
                'Jun',
                'Jul',
                'Agu',
                'Sep',
                'Okt',
                'Nov',
                'Des',
              ];
              final periodLabel =
                  '${months[(b.periodStartMonth - 1).clamp(0, 11)]} – ${months[(b.periodEndMonth - 1).clamp(0, 11)]} ${b.year}';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (b.runsCount == 0) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.infoBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Belum ada payroll run terfinalisasi pada tahun pajak $year.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.infoFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Card(
                    color: colors.accent,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.taxDifference >= 0
                                ? 'PPh 21 Kurang Bayar'
                                : 'PPh 21 Lebih Bayar',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.accentForeground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _fmt(b.taxDifference.abs(), isVisible),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: colors.accentForeground,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Masa $periodLabel • ${b.workedMonths} bln kerja • ${b.runsCount} slip',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.accentForeground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Identitas Pemotong & Karyawan',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (comp != null)
                            _BupotRow(
                              label: 'Perusahaan',
                              value: comp.legalName ?? comp.name,
                            ),
                          _BupotRow(label: 'Nama', value: emp.fullName),
                          _BupotRow(label: 'NIP', value: emp.nip),
                          if (emp.npwpMasked != null)
                            _BupotRow(label: 'NPWP', value: emp.npwpMasked!),
                          _BupotRow(label: 'Status PTKP', value: b.ptkpStatus),
                          _BupotRow(
                            label: 'Metode Pajak',
                            value: emp.taxMethod.toUpperCase(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'A. Penghasilan Bruto',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _BupotRow(
                            label: 'Gaji & Tunjangan Tetap',
                            value: _fmt(b.regularEarnings, isVisible),
                          ),
                          _BupotRow(
                            label: 'Tunjangan PPh 21',
                            value: _fmt(b.pph21Allowance, isVisible),
                          ),
                          _BupotRow(
                            label: 'BPJS Ditanggung (Pajak)',
                            value: _fmt(b.bpjsTaxableBenefits, isVisible),
                          ),
                          _BupotRow(
                            label: 'Bonus & THR',
                            value: _fmt(b.bonusAndThr, isVisible),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _BupotRow(
                            label: 'Total Bruto',
                            value: _fmt(b.annualGrossTaxable, isVisible),
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'B. Pengurangan & PPh 21',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _BupotRow(
                            label: 'Biaya Jabatan',
                            value: _fmt(b.biayaJabatan, isVisible),
                          ),
                          _BupotRow(
                            label: 'Iuran Pensiun / JHT / JP',
                            value: _fmt(b.annualPension, isVisible),
                          ),
                          _BupotRow(
                            label: 'Jumlah Pengurangan',
                            value: _fmt(b.totalDeductions, isVisible),
                            bold: true,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _BupotRow(
                            label: 'Penghasilan Neto',
                            value: _fmt(b.netIncome, isVisible),
                            bold: true,
                          ),
                          _BupotRow(
                            label: 'PTKP (${b.ptkpStatus})',
                            value: _fmt(b.ptkpAnnual, isVisible),
                          ),
                          _BupotRow(
                            label: 'PKP Setahun',
                            value: _fmt(b.pkp, isVisible),
                            bold: true,
                          ),
                          _BupotRow(
                            label: 'PPh 21 Terutang',
                            value: _fmt(b.annualTaxDue, isVisible),
                          ),
                          _BupotRow(
                            label: 'PPh 21 Telah Dipotong',
                            value: _fmt(b.pph21Withheld, isVisible),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BupotRow extends StatelessWidget {
  const _BupotRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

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
                color: bold ? theme.colorScheme.onSurface : colors.mutedForeground,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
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
