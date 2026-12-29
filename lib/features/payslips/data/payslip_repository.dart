import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models/payslip_models.dart';

/// Repository slip gaji owner-only. Tidak melakukan caching persisten.
class PayslipRepository {
  PayslipRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<List<PayslipSummary>> fetchPayslips() async {
    final response = await _apiClient.get('/payslips');
    final raw = response.data?['payslips'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PayslipSummary.fromJson)
        .toList();
  }

  Future<PayslipDetail> fetchPayslipDetail(String publicId) async {
    final response = await _apiClient.get('/payslips/$publicId');
    final raw = response.data?['payslip'];
    if (raw is! Map<String, dynamic>) {
      throw const ApiException(message: 'Detail slip gaji tidak ditemukan.');
    }
    return PayslipDetail.fromJson(raw);
  }
}

final payslipRepositoryProvider = Provider<PayslipRepository>(
  (ref) => PayslipRepository(apiClient: ref.watch(apiClientProvider)),
);
