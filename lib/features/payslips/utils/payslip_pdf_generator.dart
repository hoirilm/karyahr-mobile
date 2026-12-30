import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/config/app_config.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/data/models/auth_models.dart';
import '../data/models/payslip_models.dart';

/// Membuat PDF Slip Gaji langsung di memori (`Uint8List`) tanpa pernah
/// menyimpannya ke storage perangkat tidak terenkripsi.
Future<Uint8List> buildPayslipPdfBytes({
  required PayslipDetail detail,
  required AuthUser? user,
}) async {
  final doc = pw.Document(
    title: 'Slip Gaji - ${detail.label}',
    author: AppConfig.appName,
  );

  final teal = PdfColor.fromHex('#006E62');
  final tealLight = PdfColor.fromHex('#E6F4F2');
  final slate = PdfColor.fromHex('#334155');
  final muted = PdfColor.fromHex('#64748B');
  final border = PdfColor.fromHex('#E2E8F0');
  final emp = user?.employee;

  pw.Widget lineSection({
    required String title,
    required List<PayslipLine> lines,
    String? totalLabel,
    int? totalAmount,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: border),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      padding: const pw.EdgeInsets.all(12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: teal,
            ),
          ),
          pw.SizedBox(height: 8),
          if (lines.isEmpty)
            pw.Text(
              'Tidak ada komponen.',
              style: pw.TextStyle(fontSize: 9.5, color: muted),
            )
          else
            ...lines.map(
              (line) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        line.label,
                        style: pw.TextStyle(fontSize: 9.5, color: slate),
                      ),
                    ),
                    pw.Text(
                      AppFormatters.rupiah(line.amount),
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        color: slate,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (totalLabel != null && totalAmount != null) ...[
            pw.SizedBox(height: 6),
            pw.Divider(color: border, thickness: 0.8),
            pw.SizedBox(height: 4),
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(
                    totalLabel,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: slate,
                    ),
                  ),
                ),
                pw.Text(
                  AppFormatters.rupiah(totalAmount),
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: slate,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 9.5, color: muted),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: slate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (_) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            color: teal,
            borderRadius: pw.BorderRadius.circular(10),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      AppConfig.appName,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Slip Gaji Karyawan - ${detail.label}',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    AppFormatters.monthLabel(detail.periodKey),
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (detail.payDate != null)
                    pw.Text(
                      'Bayar: ${AppFormatters.dateShortWithDay(detail.payDate!)}',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        if (user != null)
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: border),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                infoRow('Nama Karyawan', user.displayName),
                if (emp != null) ...[
                  infoRow('NIP', emp.nip.isEmpty ? '-' : emp.nip),
                  if (emp.jobPosition != null)
                    infoRow('Jabatan', emp.jobPosition!),
                  if (emp.department != null)
                    infoRow('Departemen', emp.department!),
                  if (emp.branch != null)
                    infoRow('Cabang', '${emp.branch!.code} - ${emp.branch!.name}'),
                ],
              ],
            ),
          ),
        pw.SizedBox(height: 14),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: pw.BoxDecoration(
            color: tealLight,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'Gaji Bersih (Take Home Pay)',
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    fontWeight: pw.FontWeight.bold,
                    color: teal,
                  ),
                ),
              ),
              pw.Text(
                AppFormatters.rupiah(detail.takeHomePay),
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: teal,
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: lineSection(
                title: 'Pendapatan',
                lines: detail.earnings,
                totalLabel: 'Total Pendapatan',
                totalAmount: detail.totalEarnings,
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(
              child: lineSection(
                title: 'Potongan',
                lines: detail.deductions,
                totalLabel: 'Total Potongan',
                totalAmount: detail.totalDeductions,
              ),
            ),
          ],
        ),
        if (detail.benefits.isNotEmpty) ...[
          pw.SizedBox(height: 12),
          lineSection(
            title: 'Ditanggung Perusahaan (Benefit)',
            lines: detail.benefits,
          ),
        ],
        pw.SizedBox(height: 14),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: border),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Ringkasan Pajak & Kehadiran',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                  color: slate,
                ),
              ),
              pw.SizedBox(height: 6),
              if (detail.ptkpSnapshot != null)
                infoRow('Status PTKP', detail.ptkpSnapshot!),
              if (detail.terCategory != null)
                infoRow(
                  'Kategori TER',
                  '${detail.terCategory}${detail.terRate != null ? ' (${(detail.terRate! * 100).toStringAsFixed(2)}%)' : ''}',
                ),
              infoRow(
                'Penghasilan Bruto Pajak',
                AppFormatters.rupiah(detail.grossTaxable),
              ),
              infoRow(
                'Kehadiran',
                'Hadir ${detail.presentDays} hr | Telat ${detail.lateDays} hr (${detail.lateMinutes} mnt) | Alpa ${detail.absentDays} hr',
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 18),
        pw.Divider(color: border),
        pw.SizedBox(height: 6),
        pw.Text(
          'Dokumen ini dibuat otomatis dari ${AppConfig.appName} dan bersifat rahasia (hanya untuk pemilik akun). Tidak memerlukan tanda tangan basah.',
          style: pw.TextStyle(fontSize: 8.5, color: muted),
          textAlign: pw.TextAlign.center,
        ),
      ],
    ),
  );

  return doc.save();
}
