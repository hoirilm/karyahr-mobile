/// Model Bukti Potong Pajak 1721-A1 (`/api/v1/bupot-1721a1/{year}`).
/// Tidak boleh disimpan ke storage persisten tidak terenkripsi.
class Bupot1721A1Response {
  const Bupot1721A1Response({
    this.company,
    required this.employee,
    required this.bupot,
  });

  final BupotCompany? company;
  final BupotEmployee employee;
  final BupotCalculation bupot;

  factory Bupot1721A1Response.fromJson(Map<String, dynamic> json) {
    final rawCompany = json['company'];
    final rawEmployee = json['employee'];
    final rawBupot = json['bupot'];

    return Bupot1721A1Response(
      company: rawCompany is Map<String, dynamic>
          ? BupotCompany.fromJson(rawCompany)
          : null,
      employee: BupotEmployee.fromJson(
        rawEmployee is Map<String, dynamic> ? rawEmployee : const {},
      ),
      bupot: BupotCalculation.fromJson(
        rawBupot is Map<String, dynamic> ? rawBupot : const {},
      ),
    );
  }
}

class BupotCompany {
  const BupotCompany({
    required this.name,
    this.legalName,
    this.npwp,
    this.address,
  });

  final String name;
  final String? legalName;
  final String? npwp;
  final String? address;

  factory BupotCompany.fromJson(Map<String, dynamic> json) {
    return BupotCompany(
      name: (json['name'] ?? 'KaryaHR').toString(),
      legalName: _nullableStr(json['legal_name']),
      npwp: _nullableStr(json['npwp']),
      address: _nullableStr(json['address']),
    );
  }
}

class BupotEmployee {
  const BupotEmployee({
    required this.publicId,
    required this.nip,
    required this.fullName,
    this.npwpMasked,
    this.nikMasked,
    this.branch,
    this.department,
    this.jobPosition,
    this.taxMethod = 'gross',
  });

  final String publicId;
  final String nip;
  final String fullName;
  final String? npwpMasked;
  final String? nikMasked;
  final String? branch;
  final String? department;
  final String? jobPosition;
  final String taxMethod;

  factory BupotEmployee.fromJson(Map<String, dynamic> json) {
    return BupotEmployee(
      publicId: (json['public_id'] ?? '').toString(),
      nip: (json['nip'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      npwpMasked: _nullableStr(json['npwp_masked']),
      nikMasked: _nullableStr(json['nik_masked']),
      branch: _nullableStr(json['branch']),
      department: _nullableStr(json['department']),
      jobPosition: _nullableStr(json['job_position']),
      taxMethod: (json['tax_method'] ?? 'gross').toString(),
    );
  }
}

class BupotCalculation {
  const BupotCalculation({
    required this.year,
    required this.periodStartMonth,
    required this.periodEndMonth,
    required this.workedMonths,
    required this.runsCount,
    required this.regularMonthsCount,
    required this.ptkpStatus,
    required this.ptkpAnnual,
    required this.regularEarnings,
    required this.pph21Allowance,
    required this.bpjsTaxableBenefits,
    required this.bonusAndThr,
    required this.annualGrossTaxable,
    required this.biayaJabatan,
    required this.maxBiayaJabatan,
    required this.annualPension,
    required this.totalDeductions,
    required this.netIncome,
    required this.pkp,
    required this.annualTaxDue,
    required this.pph21Withheld,
    required this.taxDifference,
  });

  final int year;
  final int periodStartMonth;
  final int periodEndMonth;
  final int workedMonths;
  final int runsCount;
  final int regularMonthsCount;
  final String ptkpStatus;
  final int ptkpAnnual;
  final int regularEarnings;
  final int pph21Allowance;
  final int bpjsTaxableBenefits;
  final int bonusAndThr;
  final int annualGrossTaxable;
  final int biayaJabatan;
  final int maxBiayaJabatan;
  final int annualPension;
  final int totalDeductions;
  final int netIncome;
  final int pkp;
  final int annualTaxDue;
  final int pph21Withheld;
  final int taxDifference;

  factory BupotCalculation.fromJson(Map<String, dynamic> json) {
    return BupotCalculation(
      year: _toInt(json['year']),
      periodStartMonth: _toInt(json['period_start_month'], fallback: 1),
      periodEndMonth: _toInt(json['period_end_month'], fallback: 12),
      workedMonths: _toInt(json['worked_months']),
      runsCount: _toInt(json['runs_count']),
      regularMonthsCount: _toInt(json['regular_months_count']),
      ptkpStatus: (json['ptkp_status'] ?? 'TK/0').toString(),
      ptkpAnnual: _toInt(json['ptkp_annual']),
      regularEarnings: _toInt(json['regular_earnings']),
      pph21Allowance: _toInt(json['pph21_allowance']),
      bpjsTaxableBenefits: _toInt(json['bpjs_taxable_benefits']),
      bonusAndThr: _toInt(json['bonus_and_thr']),
      annualGrossTaxable: _toInt(json['annual_gross_taxable']),
      biayaJabatan: _toInt(json['biaya_jabatan']),
      maxBiayaJabatan: _toInt(json['max_biaya_jabatan']),
      annualPension: _toInt(json['annual_pension']),
      totalDeductions: _toInt(json['total_deductions']),
      netIncome: _toInt(json['net_income']),
      pkp: _toInt(json['pkp']),
      annualTaxDue: _toInt(json['annual_tax_due']),
      pph21Withheld: _toInt(json['pph21_withheld']),
      taxDifference: _toInt(json['tax_difference']),
    );
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

String? _nullableStr(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}
