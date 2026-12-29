import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'models/loan_models.dart';

class LoanRepository {
  LoanRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<List<LoanItem>> fetchLoans() async {
    final response = await _apiClient.get('/loans');
    final raw = response.data?['loans'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(LoanItem.fromJson)
        .toList();
  }

  Future<String> submitLoan({
    required String loanType,
    required int principalAmount,
    required int tenorMonths,
    required String startPeriod,
    required String reason,
  }) async {
    final response = await _apiClient.post(
      '/loans',
      data: {
        'loan_type': loanType,
        'principal_amount': principalAmount,
        'tenor_months': tenorMonths,
        'start_period': startPeriod,
        'reason': reason.trim(),
      },
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Pengajuan kasbon berhasil dikirim.';
  }

  Future<String> cancelLoan(int id) async {
    final response = await _apiClient.post('/loans/$id/cancel');
    return (response.data?['message'] as String?)?.trim() ??
        'Pengajuan kasbon dibatalkan.';
  }
}

final loanRepositoryProvider = Provider<LoanRepository>(
  (ref) => LoanRepository(apiClient: ref.watch(apiClientProvider)),
);
