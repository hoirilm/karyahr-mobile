import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/config/app_config.dart';
import '../../../core/utils/formatters.dart';
import '../data/models/bupot_models.dart';

/// Membuat PDF Formulir 1721-A1 ringkas di memori (`Uint8List`) tanpa pernah
/// menyimpannya ke storage tidak terenkripsi.
Future<Uint8List> buildBupotPdfBytes(Bupot1721A1Response data) async {
  final doc = pw.Document(
    title: 'Bukti Potong 1721-A1 ${data.bupot.year}',
    author: AppConfig.appName,
  );

  final teal = PdfColor.fromHex('#006E62');
  final tealLight = PdfColor.fromHex('#E6F4F2');
  final slate = PdfColor.fromHex('#334155');
  final muted = PdfColor.fromHex('#64748B');
  final border = PdfColor.fromHex('#CBD5E1');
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
  final startLabel = months[(b.periodStartMonth - 1).clamp(0, 11)];
  final endLabel = months[(b.periodEndMonth - 1).clamp(0, 11)];

  pw.Widget lineRow(String no, String label, int amount, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: 9,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: slate,
    );
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: pw.BoxDecoration(
        color: bold ? tealLight : null,
        border: pw.Border(bottom: pw.BorderSide(color: border, width: 0.5)),
      ),
      child: pw.Row(
        children: [
          pw.SizedBox(width: 24, child: pw.Text(no, style: style)),
          pw.Expanded(child: pw.Text(label, style: style)),
          pw.Text(AppFormatters.rupiah(amount), style: style),
        ],
      ),
    );
  }

  pw.Widget metaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 115,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 9, color: muted),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9,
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
      margin: const pw.EdgeInsets.all(26),
      build: (_) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            color: teal,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'FORMULIR 1721-A1',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Bukti Pemotongan Pajak Penghasilan Pasal 21',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Tahun Pajak ${b.year}',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Masa: $startLabel - $endLabel ${b.year}',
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
        pw.SizedBox(height: 12),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: border),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (comp != null) ...[
                metaRow('Pemotong Pajak', comp.legalName ?? comp.name),
                if (comp.npwp != null) metaRow('NPWP Pemotong', comp.npwp!),
              ],
              metaRow('Nama Karyawan', emp.fullName),
              metaRow('NIP', emp.nip.isEmpty ? '-' : emp.nip),
              if (emp.npwpMasked != null)
                metaRow('NPWP Karyawan', emp.npwpMasked!.replaceAll('•', '*')),
              metaRow('Status PTKP', b.ptkpStatus),
              metaRow('Metode Pajak', emp.taxMethod.toUpperCase()),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: border),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                color: tealLight,
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: pw.Text(
                  'A. RINCIAN PENGHASILAN & PENGHITUNGAN PPh 21',
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                    color: teal,
                  ),
                ),
              ),
              lineRow('1', 'Gaji / Pensiun atau THT / JHT', b.regularEarnings),
              lineRow('2', 'Tunjangan PPh', b.pph21Allowance),
              lineRow('3', 'Premi Asuransi (BPJS Pajak)', b.bpjsTaxableBenefits),
              lineRow('4', 'Bonus, THR, dan Jasa Produksi', b.bonusAndThr),
              lineRow(
                '5',
                'Jumlah Penghasilan Bruto',
                b.annualGrossTaxable,
                bold: true,
              ),
              lineRow('6', 'Biaya Jabatan', b.biayaJabatan),
              lineRow('7', 'Iuran Pensiun / JHT / JP Karyawan', b.annualPension),
              lineRow('8', 'Jumlah Pengurangan', b.totalDeductions, bold: true),
              lineRow('9', 'Jumlah Penghasilan Neto', b.netIncome, bold: true),
              lineRow('10', 'PTKP (${b.ptkpStatus})', b.ptkpAnnual),
              lineRow('11', 'Penghasilan Kena Pajak (PKP)', b.pkp, bold: true),
              lineRow('12', 'PPh 21 Terutang Setahun', b.annualTaxDue),
              lineRow('13', 'PPh 21 Telah Dipotong', b.pph21Withheld),
              lineRow(
                '14',
                b.taxDifference >= 0
                    ? 'PPh 21 Kurang Bayar'
                    : 'PPh 21 Lebih Bayar',
                b.taxDifference.abs(),
                bold: true,
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Text(
          'Dokumen ringkasan 1721-A1 dibuat dari ${AppConfig.appName} (${b.runsCount} payroll run terfinalisasi). Bersifat rahasia untuk pemilik akun.',
          style: pw.TextStyle(fontSize: 8.5, color: muted),
          textAlign: pw.TextAlign.center,
        ),
      ],
    ),
  );

  return doc.save();
}
