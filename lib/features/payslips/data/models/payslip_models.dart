/// Model Slip Gaji owner-only (`/api/v1/payslips`).
///
/// **Jangan** menyimpan objek ini ke storage persisten tidak terenkripsi.
class PayslipSummary {
  const PayslipSummary({
    required this.publicId,
    required this.periodKey,
    required this.runType,
    required this.label,
    this.payDate,
    required this.status,
    required this.totalEarnings,
    required this.totalDeductions,
    required this.takeHomePay,
  });

  final String publicId;
  final String periodKey;
  final String runType;
  final String label;
  final String? payDate;
  final String status;
  final int totalEarnings;
  final int totalDeductions;
  final int takeHomePay;

  factory PayslipSummary.fromJson(Map<String, dynamic> json) {
    return PayslipSummary(
      publicId: (json['public_id'] ?? '').toString(),
      periodKey: (json['period_key'] ?? '').toString(),
      runType: (json['run_type'] ?? 'regular').toString(),
      label: (json['label'] ?? 'Slip Gaji').toString(),
      payDate: _toNullableString(json['pay_date']),
      status: (json['status'] ?? 'finalized').toString(),
      totalEarnings: _toInt(json['total_earnings']) ?? 0,
      totalDeductions: _toInt(json['total_deductions']) ?? 0,
      takeHomePay: _toInt(json['take_home_pay']) ?? 0,
    );
  }
}

class PayslipDetail {
  const PayslipDetail({
    required this.publicId,
    required this.periodKey,
    required this.runType,
    required this.label,
    this.payDate,
    required this.status,
    required this.isTaxReconcile,
    this.ptkpSnapshot,
    this.terCategory,
    this.terRate,
    required this.presentDays,
    required this.lateDays,
    required this.lateMinutes,
    required this.absentDays,
    required this.totalEarnings,
    required this.grossTaxable,
    required this.totalDeductions,
    required this.takeHomePay,
    required this.lines,
  });

  final String publicId;
  final String periodKey;
  final String runType;
  final String label;
  final String? payDate;
  final String status;
  final bool isTaxReconcile;
  final String? ptkpSnapshot;
  final String? terCategory;
  final double? terRate;
  final int presentDays;
  final int lateDays;
  final int lateMinutes;
  final int absentDays;
  final int totalEarnings;
  final int grossTaxable;
  final int totalDeductions;
  final int takeHomePay;
  final List<PayslipLine> lines;

  List<PayslipLine> get earnings =>
      lines.where((l) => l.lineType == 'earning').toList();

  List<PayslipLine> get deductions =>
      lines.where((l) => l.lineType == 'deduction').toList();

  List<PayslipLine> get benefits =>
      lines.where((l) => l.lineType == 'benefit').toList();

  factory PayslipDetail.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'];
    return PayslipDetail(
      publicId: (json['public_id'] ?? '').toString(),
      periodKey: (json['period_key'] ?? '').toString(),
      runType: (json['run_type'] ?? 'regular').toString(),
      label: (json['label'] ?? 'Slip Gaji').toString(),
      payDate: _toNullableString(json['pay_date']),
      status: (json['status'] ?? 'finalized').toString(),
      isTaxReconcile: json['is_tax_reconcile'] == true,
      ptkpSnapshot: _toNullableString(json['ptkp_snapshot']),
      terCategory: _toNullableString(json['ter_category']),
      terRate: _toDouble(json['ter_rate']),
      presentDays: _toInt(json['present_days']) ?? 0,
      lateDays: _toInt(json['late_days']) ?? 0,
      lateMinutes: _toInt(json['late_minutes']) ?? 0,
      absentDays: _toInt(json['absent_days']) ?? 0,
      totalEarnings: _toInt(json['total_earnings']) ?? 0,
      grossTaxable: _toInt(json['gross_taxable']) ?? 0,
      totalDeductions: _toInt(json['total_deductions']) ?? 0,
      takeHomePay: _toInt(json['take_home_pay']) ?? 0,
      lines: rawLines is List
          ? rawLines
              .whereType<Map<String, dynamic>>()
              .map(PayslipLine.fromJson)
              .toList()
          : const [],
    );
  }
}

class PayslipLine {
  const PayslipLine({
    required this.lineType,
    required this.componentCode,
    required this.label,
    required this.amount,
  });

  final String lineType;
  final String componentCode;
  final String label;
  final int amount;

  factory PayslipLine.fromJson(Map<String, dynamic> json) {
    return PayslipLine(
      lineType: (json['line_type'] ?? 'earning').toString(),
      componentCode: (json['component_code'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      amount: _toInt(json['amount']) ?? 0,
    );
  }
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

String? _toNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
