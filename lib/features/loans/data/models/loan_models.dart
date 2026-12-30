/// Model Kasbon & Cicilan Karyawan (`/api/v1/loans`).
class LoanItem {
  const LoanItem({
    required this.id,
    required this.loanType,
    required this.principalAmount,
    required this.tenorMonths,
    required this.installmentAmount,
    required this.remainingAmount,
    required this.startPeriod,
    required this.reason,
    required this.status,
    this.approverName,
    this.approvedAt,
    required this.installments,
  });

  final int id;
  final String loanType;
  final int principalAmount;
  final int tenorMonths;
  final int installmentAmount;
  final int remainingAmount;
  final String startPeriod;
  final String reason;
  final String status;
  final String? approverName;
  final String? approvedAt;
  final List<LoanInstallment> installments;

  bool get canCancel => status == 'pending';

  String get typeLabel => loanType == 'loan' ? 'Pinjaman' : 'Kasbon';

  double get paidProgress {
    if (principalAmount <= 0) return 0;
    final paid = principalAmount - remainingAmount;
    return (paid / principalAmount).clamp(0.0, 1.0);
  }

  factory LoanItem.fromJson(Map<String, dynamic> json) {
    final rawInstallments = json['installments'];
    return LoanItem(
      id: _toInt(json['id']) ?? 0,
      loanType: (json['loan_type'] ?? 'kasbon').toString(),
      principalAmount: _toInt(json['principal_amount']) ?? 0,
      tenorMonths: _toInt(json['tenor_months']) ?? 1,
      installmentAmount: _toInt(json['installment_amount']) ?? 0,
      remainingAmount: _toInt(json['remaining_amount']) ?? 0,
      startPeriod: (json['start_period'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      approverName: _toNullableString(json['approver_name']),
      approvedAt: _toNullableString(json['approved_at']),
      installments: rawInstallments is List
          ? rawInstallments
              .whereType<Map<String, dynamic>>()
              .map(LoanInstallment.fromJson)
              .toList()
          : const [],
    );
  }
}

class LoanInstallment {
  const LoanInstallment({
    required this.sequenceNo,
    required this.periodKey,
    required this.amount,
    required this.status,
  });

  final int sequenceNo;
  final String periodKey;
  final int amount;
  final String status;

  factory LoanInstallment.fromJson(Map<String, dynamic> json) {
    return LoanInstallment(
      sequenceNo: _toInt(json['sequence_no']) ?? 0,
      periodKey: (json['period_key'] ?? '').toString(),
      amount: _toInt(json['amount']) ?? 0,
      status: (json['status'] ?? 'scheduled').toString(),
    );
  }
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String? _toNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
