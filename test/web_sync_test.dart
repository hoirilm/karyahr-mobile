import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/features/overtimes/data/models/overtime_models.dart';
import 'package:karyahr_mobile/features/payslips/data/models/bupot_models.dart';
import 'package:karyahr_mobile/features/payslips/utils/bupot_pdf_generator.dart';
import 'package:karyahr_mobile/features/reimbursements/data/models/reimbursement_models.dart';

void main() {
  test('Bupot1721A1Response parses and generates valid in-memory PDF', () async {
    final data = Bupot1721A1Response.fromJson({
      'company': {
        'name': 'PT Nusantara Digital',
        'legal_name': 'PT Nusantara Digital Mandiri',
        'npwp': '01.234.567.8-012.000',
      },
      'employee': {
        'public_id': 'emp_01',
        'nip': 'ND-004',
        'full_name': 'Dimas Pratama',
        'npwp_masked': '•••9012',
        'tax_method': 'gross',
      },
      'bupot': {
        'year': 2026,
        'period_start_month': 1,
        'period_end_month': 12,
        'worked_months': 12,
        'runs_count': 12,
        'regular_months_count': 12,
        'ptkp_status': 'TK/0',
        'ptkp_annual': 54000000,
        'regular_earnings': 120000000,
        'pph21_allowance': 0,
        'bpjs_taxable_benefits': 1200000,
        'bonus_and_thr': 10000000,
        'annual_gross_taxable': 131200000,
        'biaya_jabatan': 6000000,
        'max_biaya_jabatan': 6000000,
        'annual_pension': 3600000,
        'total_deductions': 9600000,
        'net_income': 121600000,
        'pkp': 67600000,
        'annual_tax_due': 4140000,
        'pph21_withheld': 4000000,
        'tax_difference': 140000,
      },
    });

    expect(data.bupot.taxDifference, 140000);
    final bytes = await buildBupotPdfBytes(data);
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('OvertimeRequestItem parses approved_minutes and attachment metadata', () {
    final ot = OvertimeRequestItem.fromJson({
      'id': 55,
      'work_date': '2026-12-30',
      'start_time': '17:00',
      'end_time': '20:00',
      'duration_minutes': 180,
      'approved_minutes': 120,
      'reason': 'Deploy produksi',
      'attachment_id': 'att_ot_1',
      'attachment_mime': 'image/jpeg',
      'attachment_name': 'bukti.jpg',
      'status': 'approved',
    });

    expect(ot.isPartiallyApproved, isTrue);
    expect(ot.approvedMinutes, 120);
    expect(ot.hasAttachment, isTrue);
    expect(ot.isImageAttachment, isTrue);
  });

  test('ReimbursementClaimItem parses approved_amount partial approval', () {
    final claim = ReimbursementClaimItem.fromJson({
      'public_id': 'clm_77',
      'category_name': 'Kesehatan',
      'transaction_date': '2026-12-29',
      'merchant': 'Apotek Sehat',
      'amount': 500000,
      'approved_amount': 350000,
      'description': 'Pembelian obat',
      'status': 'approved',
    });

    expect(claim.isPartiallyApproved, isTrue);
    expect(claim.effectiveAmount, 350000);
    expect(claim.amount, 500000);
  });
}
