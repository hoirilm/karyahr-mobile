/// Model data Reimbursement (`/api/v1/reimbursements`).
class ReimbursementsOverview {
  const ReimbursementsOverview({
    required this.categories,
    required this.claims,
  });

  final List<ReimbursementCategoryItem> categories;
  final List<ReimbursementClaimItem> claims;

  factory ReimbursementsOverview.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'];
    final rawClaims = json['claims'];
    return ReimbursementsOverview(
      categories: rawCategories is List
          ? rawCategories
              .whereType<Map<String, dynamic>>()
              .map(ReimbursementCategoryItem.fromJson)
              .toList()
          : const [],
      claims: rawClaims is List
          ? rawClaims
              .whereType<Map<String, dynamic>>()
              .map(ReimbursementClaimItem.fromJson)
              .toList()
          : const [],
    );
  }
}

class ReimbursementCategoryItem {
  const ReimbursementCategoryItem({
    required this.id,
    required this.code,
    required this.name,
    required this.requiresReceipt,
    required this.isTaxable,
    required this.monthlyUsed,
    this.monthlyLimit,
    required this.annualUsed,
    this.annualLimit,
  });

  final int id;
  final String code;
  final String name;
  final bool requiresReceipt;
  final bool isTaxable;
  final int monthlyUsed;
  final int? monthlyLimit;
  final int annualUsed;
  final int? annualLimit;

  int? get monthlyRemaining =>
      monthlyLimit != null ? (monthlyLimit! - monthlyUsed).clamp(0, monthlyLimit!) : null;

  int? get annualRemaining =>
      annualLimit != null ? (annualLimit! - annualUsed).clamp(0, annualLimit!) : null;

  double? get monthlyProgress =>
      (monthlyLimit != null && monthlyLimit! > 0)
          ? (monthlyUsed / monthlyLimit!).clamp(0.0, 1.0)
          : null;

  double? get annualProgress =>
      (annualLimit != null && annualLimit! > 0)
          ? (annualUsed / annualLimit!).clamp(0.0, 1.0)
          : null;

  factory ReimbursementCategoryItem.fromJson(Map<String, dynamic> json) {
    return ReimbursementCategoryItem(
      id: _toInt(json['id']) ?? 0,
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      requiresReceipt: json['requires_receipt'] == true,
      isTaxable: json['is_taxable'] == true,
      monthlyUsed: _toInt(json['monthly_used']) ?? 0,
      monthlyLimit: _toInt(json['monthly_limit']),
      annualUsed: _toInt(json['annual_used']) ?? 0,
      annualLimit: _toInt(json['annual_limit']),
    );
  }
}

class ReimbursementClaimItem {
  const ReimbursementClaimItem({
    required this.publicId,
    required this.categoryName,
    required this.transactionDate,
    required this.merchant,
    required this.amount,
    this.approvedAmount,
    required this.description,
    this.payoutMethod,
    required this.status,
    this.receiptId,
    this.receiptMime,
    this.receiptName,
    this.receiptUrl,
    this.managerApproverName,
    this.expectedManagerName,
    this.financeApproverName,
    this.decisionNote,
    this.paidAt,
  });

  final String publicId;
  final String categoryName;
  final String transactionDate;
  final String merchant;
  final int amount;
  final int? approvedAmount;
  final String description;

  int get effectiveAmount => approvedAmount ?? amount;

  bool get isPartiallyApproved =>
      approvedAmount != null && approvedAmount != amount;
  final String? payoutMethod;
  final String status;

  /// Temporary signed URL (TTL 15 menit) — **jangan** disimpan ke storage persisten.
  final String? receiptId;
  final String? receiptMime;
  final String? receiptName;
  final String? receiptUrl;
  final String? managerApproverName;
  final String? expectedManagerName;
  final String? financeApproverName;
  final String? decisionNote;
  final String? paidAt;

  bool get hasReceipt =>
      (receiptId != null && receiptId!.isNotEmpty) || receiptUrl != null;

  bool get isImageReceipt =>
      receiptMime != null && receiptMime!.startsWith('image/');

  bool get canCancel =>
      status == 'pending_manager' || status == 'pending_finance';

  String get payoutMethodLabel => switch (payoutMethod) {
        'payroll' => 'Gabung Gaji',
        'separate' => 'Transfer Terpisah',
        _ => 'Belum Ditentukan',
      };

  factory ReimbursementClaimItem.fromJson(Map<String, dynamic> json) {
    return ReimbursementClaimItem(
      publicId: (json['public_id'] ?? '').toString(),
      categoryName: (json['category_name'] ?? 'Reimbursement').toString(),
      transactionDate: (json['transaction_date'] ?? '').toString(),
      merchant: (json['merchant'] ?? '').toString(),
      amount: _toInt(json['amount']) ?? 0,
      approvedAmount: _toInt(json['approved_amount']),
      description: (json['description'] ?? '').toString(),
      payoutMethod: _toNullableString(json['payout_method']),
      status: (json['status'] ?? '').toString(),
      receiptId: _toNullableString(json['receipt_id']),
      receiptMime: _toNullableString(json['receipt_mime']),
      receiptName: _toNullableString(json['receipt_name']),
      receiptUrl: _toNullableString(json['receipt_url']),
      managerApproverName: _toNullableString(json['manager_approver_name']),
      expectedManagerName: _toNullableString(json['expected_manager_name']),
      financeApproverName: _toNullableString(json['finance_approver_name']),
      decisionNote: _toNullableString(json['decision_note']),
      paidAt: _toNullableString(json['paid_at']),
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
