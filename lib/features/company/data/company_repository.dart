import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models/company_models.dart';

/// Repository ESS untuk Hub Perusahaan & Direktori Rekan Kerja (`/api/v1/company/*`).
class CompanyRepository {
  CompanyRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CompanyOverview> fetchOverview() async {
    final res = await _apiClient.get('/company/overview');
    return CompanyOverview.fromJson(res.data ?? const {});
  }

  Future<List<AnnouncementItem>> fetchAnnouncements() async {
    final res = await _apiClient.get('/company/announcements');
    final raw = res.data?['announcements'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AnnouncementItem.fromJson)
        .toList();
  }

  Future<String> markAnnouncementRead(String publicId) async {
    final res = await _apiClient.post('/company/announcements/$publicId/read');
    return (res.data?['message'] as String?)?.trim() ??
        'Pengumuman ditandai sudah dibaca.';
  }

  Future<List<CompanyFileItem>> fetchFiles() async {
    final res = await _apiClient.get('/company/files');
    final raw = res.data?['files'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(CompanyFileItem.fromJson)
        .toList();
  }

  Future<List<PollItem>> fetchPolls() async {
    final res = await _apiClient.get('/company/polls');
    final raw = res.data?['polls'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PollItem.fromJson)
        .toList();
  }

  Future<String> votePoll({
    required String pollId,
    required int optionId,
  }) async {
    final res = await _apiClient.post(
      '/company/polls/$pollId/vote',
      data: {'option_id': optionId},
    );
    return (res.data?['message'] as String?)?.trim() ??
        'Suara Anda berhasil disimpan.';
  }

  Future<List<CompanyTaskItem>> fetchTasks() async {
    final res = await _apiClient.get('/company/tasks');
    final raw = res.data?['tasks'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(CompanyTaskItem.fromJson)
        .toList();
  }

  Future<String> updateTaskStatus({
    required String taskId,
    required String status,
  }) async {
    final res = await _apiClient.post(
      '/company/tasks/$taskId/status',
      data: {'status': status},
    );
    return (res.data?['message'] as String?)?.trim() ??
        'Status tugas diperbarui.';
  }

  Future<OnboardingOverview> fetchOnboarding() async {
    final res = await _apiClient.get('/company/onboarding');
    return OnboardingOverview.fromJson(res.data ?? const {});
  }

  Future<String> submitOnboardingItem({
    required int itemId,
    String? notes,
    String? proofFilePath,
  }) async {
    final map = <String, dynamic>{
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      if (proofFilePath != null && proofFilePath.isNotEmpty)
        'proof': await MultipartFile.fromFile(
          proofFilePath,
          filename: proofFilePath.split('/').last,
        ),
    };
    final res = await _apiClient.postMultipart(
      '/company/onboarding/$itemId/submit',
      formData: FormData.fromMap(map),
    );
    return (res.data?['message'] as String?)?.trim() ??
        'Langkah onboarding berhasil diperbarui.';
  }

  Future<List<EmployeeAssetItem>> fetchAssets() async {
    final res = await _apiClient.get('/company/assets');
    final raw = res.data?['assets'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(EmployeeAssetItem.fromJson)
        .toList();
  }

  Future<String> reportAssetIssue({
    required int assetId,
    required String issueType,
    required String description,
  }) async {
    final res = await _apiClient.post(
      '/company/assets/$assetId/report',
      data: {
        'issue_type': issueType,
        'description': description.trim(),
      },
    );
    return (res.data?['message'] as String?)?.trim() ??
        'Laporan kendala aset berhasil dikirim.';
  }

  Future<List<ReprimandItem>> fetchReprimands() async {
    final res = await _apiClient.get('/company/reprimands');
    final raw = res.data?['reprimands'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ReprimandItem.fromJson)
        .toList();
  }

  Future<String> acknowledgeReprimand(String publicId) async {
    final res = await _apiClient.post(
      '/company/reprimands/$publicId/acknowledge',
    );
    return (res.data?['message'] as String?)?.trim() ??
        'Konfirmasi penerimaan surat berhasil dicatat.';
  }

  Future<List<ColleagueSummary>> fetchDirectory({String query = ''}) async {
    final q = query.trim();
    final res = await _apiClient.get(
      '/company/directory',
      queryParameters: q.isEmpty ? null : {'q': q},
    );
    final raw = res.data?['employees'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(ColleagueSummary.fromJson)
        .toList();
  }

  Future<ColleagueDetail> fetchColleagueDetail(String publicId) async {
    final res = await _apiClient.get('/company/directory/$publicId');
    final raw = res.data?['employee'];
    if (raw is! Map<String, dynamic>) {
      throw const ApiException(message: 'Data detail rekan kerja tidak valid.');
    }
    return ColleagueDetail.fromJson(raw);
  }
}

final companyRepositoryProvider = Provider<CompanyRepository>(
  (ref) => CompanyRepository(ref.watch(apiClientProvider)),
);
