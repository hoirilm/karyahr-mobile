import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models/reimbursement_models.dart';

class ReimbursementRepository {
  ReimbursementRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<ReimbursementsOverview> fetchOverview() async {
    final response = await _apiClient.get('/reimbursements');
    final data = response.data;
    if (data == null) {
      throw const ApiException(message: 'Respons data reimbursement kosong.');
    }
    return ReimbursementsOverview.fromJson(data);
  }

  Future<String> submitClaim({
    required int categoryId,
    required String transactionDate,
    required String merchant,
    required int amount,
    required String description,
    String? payoutMethod,
    String? receiptPath,
    String? receiptName,
  }) async {
    final fields = <String, dynamic>{
      'category_id': categoryId,
      'transaction_date': transactionDate,
      'merchant': merchant.trim(),
      'amount': amount,
      'description': description.trim(),
      'payout_method': ?payoutMethod,
    };

    if (receiptPath != null && receiptPath.isNotEmpty) {
      fields['receipt'] = await MultipartFile.fromFile(
        receiptPath,
        filename: (receiptName != null && receiptName.isNotEmpty)
            ? receiptName
            : receiptPath.split('/').last,
      );
    }

    final response = await _apiClient.postMultipart(
      '/reimbursements',
      formData: FormData.fromMap(fields),
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Klaim reimbursement berhasil diajukan.';
  }

  Future<String> cancelClaim(String publicId) async {
    final response = await _apiClient.post('/reimbursements/$publicId/cancel');
    return (response.data?['message'] as String?)?.trim() ??
        'Klaim reimbursement dibatalkan.';
  }
}

final reimbursementRepositoryProvider = Provider<ReimbursementRepository>(
  (ref) => ReimbursementRepository(apiClient: ref.watch(apiClientProvider)),
);
