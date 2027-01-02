class CompanyAttachment {
  const CompanyAttachment({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
  });

  factory CompanyAttachment.fromJson(Map<String, dynamic> json) {
    return CompanyAttachment(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Lampiran').toString(),
      mimeType: json['mime_type']?.toString(),
      sizeBytes: _toInt(json['size_bytes']),
    );
  }

  final String id;
  final String name;
  final String? mimeType;
  final int sizeBytes;
}

class CompanyOverview {
  const CompanyOverview({
    this.unreadAnnouncements = 0,
    this.documentsCount = 0,
    this.activePolls = 0,
    this.openTasks = 0,
    this.pendingOnboarding = 0,
    this.assignedAssets = 0,
    this.activeReprimands = 0,
    this.directoryCount = 0,
  });

  factory CompanyOverview.fromJson(Map<String, dynamic> json) {
    return CompanyOverview(
      unreadAnnouncements: _toInt(json['unread_announcements']),
      documentsCount: _toInt(json['documents_count']),
      activePolls: _toInt(json['active_polls']),
      openTasks: _toInt(json['open_tasks']),
      pendingOnboarding: _toInt(json['pending_onboarding']),
      assignedAssets: _toInt(json['assigned_assets']),
      activeReprimands: _toInt(json['active_reprimands']),
      directoryCount: _toInt(json['directory_count']),
    );
  }

  final int unreadAnnouncements;
  final int documentsCount;
  final int activePolls;
  final int openTasks;
  final int pendingOnboarding;
  final int assignedAssets;
  final int activeReprimands;
  final int directoryCount;

  int get totalAttention =>
      unreadAnnouncements + openTasks + activePolls + pendingOnboarding + activeReprimands;
}

class AnnouncementItem {
  const AnnouncementItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.isPinned,
    required this.isRead,
    required this.creatorName,
    this.publishedAt,
    this.attachment,
  });

  factory AnnouncementItem.fromJson(Map<String, dynamic> json) {
    return AnnouncementItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      category: (json['category'] ?? 'info').toString(),
      isPinned: json['is_pinned'] == true,
      isRead: json['is_read'] == true,
      publishedAt: json['published_at']?.toString(),
      creatorName: (json['creator_name'] ?? 'HR').toString(),
      attachment: json['attachment'] is Map<String, dynamic>
          ? CompanyAttachment.fromJson(
              json['attachment'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  final String id;
  final String title;
  final String body;
  final String category;
  final bool isPinned;
  final bool isRead;
  final String? publishedAt;
  final String creatorName;
  final CompanyAttachment? attachment;

  String get categoryLabel => switch (category) {
        'policy' => 'Kebijakan',
        'holiday' => 'Hari Libur',
        'urgent' => 'Penting',
        _ => 'Info',
      };
}

class CompanyFileItem {
  const CompanyFileItem({
    required this.id,
    required this.title,
    required this.category,
    required this.uploadedBy,
    this.description,
    this.version,
    this.createdAt,
    this.attachment,
  });

  factory CompanyFileItem.fromJson(Map<String, dynamic> json) {
    return CompanyFileItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      category: (json['category'] ?? 'other').toString(),
      version: json['version']?.toString(),
      uploadedBy: (json['uploaded_by'] ?? 'HR').toString(),
      createdAt: json['created_at']?.toString(),
      attachment: json['attachment'] is Map<String, dynamic>
          ? CompanyAttachment.fromJson(
              json['attachment'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  final String id;
  final String title;
  final String? description;
  final String category;
  final String? version;
  final String uploadedBy;
  final String? createdAt;
  final CompanyAttachment? attachment;

  String get categoryLabel => switch (category) {
        'sop' => 'SOP',
        'policy' => 'Kebijakan',
        'template' => 'Template',
        'handbook' => 'Buku Pegangan',
        _ => 'Lainnya',
      };
}

class PollOptionItem {
  const PollOptionItem({
    required this.id,
    required this.label,
    required this.votesCount,
    required this.percentage,
  });

  factory PollOptionItem.fromJson(Map<String, dynamic> json) {
    return PollOptionItem(
      id: _toInt(json['id']),
      label: (json['label'] ?? '').toString(),
      votesCount: _toInt(json['votes_count']),
      percentage: _toDouble(json['percentage']),
    );
  }

  final int id;
  final String label;
  final int votesCount;
  final double percentage;
}

class PollItem {
  const PollItem({
    required this.id,
    required this.question,
    required this.status,
    required this.isAnonymous,
    required this.totalVotes,
    required this.creatorName,
    required this.options,
    this.description,
    this.closesAt,
    this.myOptionId,
  });

  factory PollItem.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['options'];
    return PollItem(
      id: (json['id'] ?? '').toString(),
      question: (json['question'] ?? '').toString(),
      description: json['description']?.toString(),
      status: (json['status'] ?? 'closed').toString(),
      isAnonymous: json['is_anonymous'] == true,
      closesAt: json['closes_at']?.toString(),
      totalVotes: _toInt(json['total_votes']),
      myOptionId:
          json['my_option_id'] != null ? _toInt(json['my_option_id']) : null,
      creatorName: (json['creator_name'] ?? 'HR').toString(),
      options: rawOpts is List
          ? rawOpts
              .whereType<Map<String, dynamic>>()
              .map(PollOptionItem.fromJson)
              .toList()
          : const [],
    );
  }

  final String id;
  final String question;
  final String? description;
  final String status;
  final bool isAnonymous;
  final String? closesAt;
  final int totalVotes;
  final int? myOptionId;
  final String creatorName;
  final List<PollOptionItem> options;

  bool get isActive => status == 'active';
}

class CompanyTaskItem {
  const CompanyTaskItem({
    required this.id,
    required this.title,
    required this.priority,
    required this.status,
    required this.isMine,
    required this.creatorName,
    required this.canUpdateStatus,
    this.canComplete = false,
    this.isOverdue = false,
    this.description,
    this.assigneeName,
    this.dueDate,
    this.completedAt,
    this.createdAt,
  });

  factory CompanyTaskItem.fromJson(Map<String, dynamic> json) {
    final dueDate = json['due_date']?.toString();
    final status = (json['status'] ?? 'todo').toString();
    final serverOverdue = json['is_overdue'];
    final computedOverdue = serverOverdue is bool
        ? serverOverdue
        : (dueDate != null &&
            status != 'done' &&
            DateTime.tryParse('${dueDate}T23:59:59')
                    ?.isBefore(DateTime.now()) ==
                true);

    return CompanyTaskItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      assigneeName: json['assignee_name']?.toString(),
      isMine: json['is_mine'] == true,
      creatorName: (json['creator_name'] ?? 'Sistem').toString(),
      dueDate: dueDate,
      isOverdue: computedOverdue,
      priority: (json['priority'] ?? 'medium').toString(),
      status: status,
      completedAt: json['completed_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      canComplete: json['can_complete'] == true,
      canUpdateStatus: json['can_update_status'] == true,
    );
  }

  final String id;
  final String title;
  final String? description;
  final String? assigneeName;
  final bool isMine;
  final String creatorName;
  final String? dueDate;
  final bool isOverdue;
  final String priority;
  final String status;
  final String? completedAt;
  final String? createdAt;
  final bool canComplete;
  final bool canUpdateStatus;

  int get stageIndex => switch (status) {
        'todo' => 0,
        'in_progress' => 1,
        'in_review' => 2,
        'done' => 3,
        _ => 0,
      };

  bool get isDueSoon {
    if (dueDate == null || status == 'done' || isOverdue) return false;
    final parsed = DateTime.tryParse('${dueDate!}T23:59:59');
    if (parsed == null) return false;
    final diffHours = parsed.difference(DateTime.now()).inHours;
    return diffHours >= 0 && diffHours <= 72;
  }

  String get priorityLabel => switch (priority) {
        'high' => 'Tinggi',
        'low' => 'Rendah',
        _ => 'Sedang',
      };

  String get statusLabel => switch (status) {
        'done' => 'Selesai',
        'in_review' => 'Menunggu Review',
        'in_progress' => 'Dikerjakan',
        _ => 'Belum Mulai',
      };

  String get statusShortLabel => switch (status) {
        'done' => 'Selesai',
        'in_review' => 'Review',
        'in_progress' => 'Dikerjakan',
        _ => 'Belum',
      };
}

class OnboardingItem {
  const OnboardingItem({
    required this.id,
    required this.title,
    required this.category,
    required this.verificationMode,
    required this.status,
    required this.isCompleted,
    required this.isAuto,
    required this.canSubmit,
    required this.canReplaceProof,
    this.description,
    this.summary,
    this.missing = const [],
    this.notes,
    this.reviewNote,
    this.dueDate,
    this.proof,
  });

  factory OnboardingItem.fromJson(Map<String, dynamic> json) {
    final rawMissing = json['missing'];
    return OnboardingItem(
      id: _toInt(json['id']),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      category: (json['category'] ?? 'admin').toString(),
      verificationMode: (json['verification_mode'] ?? 'manual_note').toString(),
      status: (json['status'] ?? 'pending').toString(),
      isCompleted: json['is_completed'] == true,
      isAuto: json['is_auto'] == true,
      summary: json['summary']?.toString(),
      missing: rawMissing is List
          ? rawMissing.map((e) => e.toString()).toList()
          : const [],
      notes: json['notes']?.toString(),
      reviewNote: json['review_note']?.toString(),
      dueDate: json['due_date']?.toString(),
      canSubmit: json['can_submit'] == true,
      canReplaceProof: json['can_replace_proof'] == true,
      proof: json['proof'] is Map<String, dynamic>
          ? CompanyAttachment.fromJson(json['proof'] as Map<String, dynamic>)
          : null,
    );
  }

  final int id;
  final String title;
  final String? description;
  final String category;
  final String verificationMode;
  final String status;
  final bool isCompleted;
  final bool isAuto;
  final String? summary;
  final List<String> missing;
  final String? notes;
  final String? reviewNote;
  final String? dueDate;
  final bool canSubmit;
  final bool canReplaceProof;
  final CompanyAttachment? proof;

  String get statusLabel => switch (status) {
        'completed' => 'Selesai',
        'submitted' => 'Menunggu HR',
        'rejected' => 'Ditolak',
        _ => 'Belum Selesai',
      };

  String get modeLabel => switch (verificationMode) {
        'require_proof' => 'Upload Bukti',
        'hr_only' => 'Verifikasi HR',
        'manual_note' => 'Catatan',
        _ => 'Otomatis',
      };
}

class OnboardingOverview {
  const OnboardingOverview({
    required this.items,
    required this.completedCount,
    required this.totalCount,
  });

  factory OnboardingOverview.fromJson(Map<String, dynamic> json) {
    final raw = json['items'];
    final items = raw is List
        ? raw
            .whereType<Map<String, dynamic>>()
            .map(OnboardingItem.fromJson)
            .toList()
        : <OnboardingItem>[];
    return OnboardingOverview(
      items: items,
      completedCount: _toInt(json['completed_count']),
      totalCount: _toInt(json['total_count'], fallback: items.length),
    );
  }

  final List<OnboardingItem> items;
  final int completedCount;
  final int totalCount;

  double get progress =>
      totalCount > 0 ? (completedCount / totalCount).clamp(0.0, 1.0) : 0.0;
}

class AssetHandoverItem {
  const AssetHandoverItem({
    required this.id,
    required this.eventType,
    required this.actorName,
    this.condition,
    this.notes,
    this.fromName,
    this.toName,
    this.createdAt,
  });

  factory AssetHandoverItem.fromJson(Map<String, dynamic> json) {
    return AssetHandoverItem(
      id: _toInt(json['id']),
      eventType: (json['event_type'] ?? '').toString(),
      condition: json['condition']?.toString(),
      notes: json['notes']?.toString(),
      fromName: json['from_name']?.toString(),
      toName: json['to_name']?.toString(),
      actorName: (json['actor_name'] ?? 'Sistem').toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  final int id;
  final String eventType;
  final String? condition;
  final String? notes;
  final String? fromName;
  final String? toName;
  final String actorName;
  final String? createdAt;

  String get eventLabel => switch (eventType) {
        'created' => 'Aset Dicatat',
        'assigned' => 'Diserahkan',
        'returned' => 'Dikembalikan',
        'transferred' => 'Dipindahtangankan',
        'status_changed' => 'Status Diperbarui',
        _ => eventType,
      };

  String? get conditionLabel => _assetConditionLabel(condition);
}

class EmployeeAssetItem {
  const EmployeeAssetItem({
    required this.id,
    required this.name,
    required this.status,
    this.assetCode,
    this.category,
    this.serialNumber,
    this.condition,
    this.branchName,
    this.assignedDate,
    this.returnedDate,
    this.notes,
    this.handovers = const [],
  });

  factory EmployeeAssetItem.fromJson(Map<String, dynamic> json) {
    final rawHandovers = json['handovers'];
    return EmployeeAssetItem(
      id: _toInt(json['id']),
      assetCode: json['asset_code']?.toString(),
      name: (json['name'] ?? json['asset_name'] ?? '').toString(),
      category: json['category']?.toString(),
      serialNumber: json['serial_number']?.toString(),
      condition: json['condition']?.toString(),
      branchName: json['branch_name']?.toString(),
      status: (json['status'] ?? 'borrowed').toString(),
      assignedDate: json['assigned_date']?.toString(),
      returnedDate: json['returned_date']?.toString(),
      notes: json['notes']?.toString(),
      handovers: rawHandovers is List
          ? rawHandovers
              .whereType<Map<String, dynamic>>()
              .map(AssetHandoverItem.fromJson)
              .toList()
          : const [],
    );
  }

  final int id;
  final String? assetCode;
  final String name;
  final String? category;
  final String? serialNumber;
  final String? condition;
  final String? branchName;
  final String status;
  final String? assignedDate;
  final String? returnedDate;
  final String? notes;
  final List<AssetHandoverItem> handovers;

  String get statusLabel => switch (status) {
        'borrowed' => 'Dipinjam',
        'returned' => 'Dikembalikan',
        'damaged' => 'Rusak',
        'lost' => 'Hilang',
        _ => status,
      };

  String? get conditionLabel => _assetConditionLabel(condition);

  String? get categoryLabel => switch (category) {
        'laptop' => 'Laptop',
        'phone' => 'Ponsel',
        'monitor' => 'Monitor',
        'peripheral' => 'Aksesori',
        'vehicle' => 'Kendaraan',
        'access_card' => 'Kartu Akses',
        'uniform' => 'Seragam',
        'other' => 'Lainnya',
        null => null,
        _ => category,
      };
}

String? _assetConditionLabel(String? condition) => switch (condition) {
      'good' => 'Baik',
      'fair' => 'Cukup Baik',
      'damaged' => 'Rusak',
      'lost' => 'Hilang',
      null => null,
      _ => condition,
    };

class ReprimandItem {
  const ReprimandItem({
    required this.id,
    required this.type,
    required this.category,
    required this.description,
    required this.status,
    required this.issuerName,
    this.issuedDate,
    this.validUntil,
    this.acknowledgedAt,
    this.attachment,
  });

  factory ReprimandItem.fromJson(Map<String, dynamic> json) {
    return ReprimandItem(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'verbal').toString(),
      category: (json['category'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'active').toString(),
      issuedDate: json['issued_date']?.toString(),
      validUntil: json['valid_until']?.toString(),
      acknowledgedAt: json['acknowledged_at']?.toString(),
      issuerName: (json['issuer_name'] ?? 'HR').toString(),
      attachment: json['attachment'] is Map<String, dynamic>
          ? CompanyAttachment.fromJson(
              json['attachment'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  final String id;
  final String type;
  final String category;
  final String description;
  final String status;
  final String? issuedDate;
  final String? validUntil;
  final String? acknowledgedAt;
  final String issuerName;
  final CompanyAttachment? attachment;

  bool get isAcknowledged => acknowledgedAt != null && acknowledgedAt!.isNotEmpty;

  String get typeLabel => switch (type) {
        'verbal' => 'Teguran Lisan',
        'written' => 'Teguran Tertulis',
        'sp1' => 'SP 1',
        'sp2' => 'SP 2',
        'sp3' => 'SP 3',
        _ => type.toUpperCase(),
      };

  String get statusLabel => switch (status) {
        'active' => 'Aktif',
        'revoked' => 'Dicabut',
        'expired' => 'Kedaluwarsa',
        _ => status,
      };
}

class ColleagueSummary {
  const ColleagueSummary({
    required this.publicId,
    required this.fullName,
    required this.nip,
    required this.workMode,
    required this.isSelf,
    this.jobPosition,
    this.department,
    this.branchName,
    this.branchCode,
    this.workEmail,
    this.avatarAttachmentId,
  });

  factory ColleagueSummary.fromJson(Map<String, dynamic> json) {
    return ColleagueSummary(
      publicId: (json['public_id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      nip: (json['nip'] ?? '').toString(),
      jobPosition: json['job_position']?.toString(),
      department: json['department']?.toString(),
      branchName: json['branch_name']?.toString(),
      branchCode: json['branch_code']?.toString(),
      workMode: (json['work_mode'] ?? 'wfo').toString(),
      workEmail: json['work_email']?.toString(),
      avatarAttachmentId: json['avatar_attachment_id']?.toString(),
      isSelf: json['is_self'] == true,
    );
  }

  final String publicId;
  final String fullName;
  final String nip;
  final String? jobPosition;
  final String? department;
  final String? branchName;
  final String? branchCode;
  final String workMode;
  final String? workEmail;
  final String? avatarAttachmentId;
  final bool isSelf;

  String get workModeLabel => switch (workMode) {
        'wfa' => 'WFA',
        'hybrid' => 'Hybrid',
        _ => 'WFO',
      };
}

class ColleagueDetail extends ColleagueSummary {
  const ColleagueDetail({
    required super.publicId,
    required super.fullName,
    required super.nip,
    required super.workMode,
    required super.isSelf,
    super.jobPosition,
    super.department,
    super.branchName,
    super.branchCode,
    super.workEmail,
    super.avatarAttachmentId,
    this.todayStatus,
    this.tenureLabel,
    this.managerName,
    this.subordinates = const [],
  });

  factory ColleagueDetail.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['subordinates'];
    return ColleagueDetail(
      publicId: (json['public_id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      nip: (json['nip'] ?? '').toString(),
      jobPosition: json['job_position']?.toString(),
      department: json['department']?.toString(),
      branchName: json['branch_name']?.toString(),
      branchCode: json['branch_code']?.toString(),
      workMode: (json['work_mode'] ?? 'wfo').toString(),
      workEmail: json['work_email']?.toString(),
      avatarAttachmentId: json['avatar_attachment_id']?.toString(),
      isSelf: json['is_self'] == true,
      todayStatus: json['today_status']?.toString(),
      tenureLabel: json['tenure_label']?.toString(),
      managerName: json['manager_name']?.toString(),
      subordinates: rawSubs is List
          ? rawSubs
              .whereType<Map<String, dynamic>>()
              .map(ColleagueSummary.fromJson)
              .toList()
          : const [],
    );
  }

  final String? todayStatus;
  final String? tenureLabel;
  final String? managerName;
  final List<ColleagueSummary> subordinates;

  String? get todayStatusLabel => switch (todayStatus) {
        'hadir' => 'Hadir',
        'wfa' => 'WFA',
        'cuti' => 'Sedang Cuti',
        _ => null,
      };
}

int _toInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _toDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}
