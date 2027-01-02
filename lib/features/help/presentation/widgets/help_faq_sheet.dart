import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_hero_card.dart';

class _FaqEntry {
  const _FaqEntry({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
    this.keywords = const [],
  });

  final String id;
  final String category;
  final String question;
  final String answer;
  final List<String> keywords;
}

const List<({String key, String label})> _faqCategories = [
  (key: 'all', label: 'Semua'),
  (key: 'akun', label: 'Akun & Keamanan'),
  (key: 'kehadiran', label: 'Kehadiran & Cuti'),
  (key: 'reimbursement', label: 'Reimbursement'),
  (key: 'payroll', label: 'Slip & Kasbon'),
  (key: 'perusahaan', label: 'Perusahaan'),
];

const List<_FaqEntry> _faqEntries = [
  _FaqEntry(
    id: 'akun-foto',
    category: 'akun',
    question: 'Bagaimana cara mengganti foto profil?',
    answer:
        'Buka tab Profil lalu ketuk ikon kamera pada foto Anda. Pilih foto dari kamera atau galeri, atur posisi dengan crop 1×1 (geser & zoom), lalu tekan "Gunakan Foto".',
    keywords: ['avatar', 'crop', 'gambar', 'upload'],
  ),
  _FaqEntry(
    id: 'akun-lock',
    category: 'akun',
    question: 'Bagaimana fungsi Kunci Aplikasi (biometrik/PIN)?',
    answer:
        'Aktifkan "Kunci Aplikasi" di menu Pengaturan agar KaryaHR meminta sidik jari/wajah/PIN perangkat saat dibuka ulang setelah tidak aktif selama 30 detik.',
    keywords: ['biometrik', 'sidik jari', 'face', 'pin', 'keamanan'],
  ),
  _FaqEntry(
    id: 'akun-tema',
    category: 'akun',
    question: 'Di mana mengubah tema Terang / Gelap?',
    answer:
        'Ketuk ikon matahari/bulan di pojok kanan atas Beranda, atau atur lewat Profil → Pengaturan → Tema Tampilan.',
    keywords: ['dark', 'light', 'malam', 'warna'],
  ),
  _FaqEntry(
    id: 'hadir-gps',
    category: 'kehadiran',
    question: 'Kenapa Clock-In WFO ditolak karena di luar radius?',
    answer:
        'Mode WFO memverifikasi koordinat GPS terhadap radius cabang yang diatur HR. Pastikan izin lokasi aktif dan tunggu akurasi GPS stabil, atau pilih mode WFA bila diizinkan.',
    keywords: ['absen', 'geofence', 'lokasi', 'wfo', 'wfa', 'fake gps'],
  ),
  _FaqEntry(
    id: 'hadir-selfie',
    category: 'kehadiran',
    question: 'Apakah foto selfie absensi terlihat karyawan lain?',
    answer:
        'Tidak. Foto selfie, koordinat GPS, dan jam detail absensi bersifat privat dan hanya dapat diakses oleh Anda, atasan langsung, serta HR sesuai cakupan cabang.',
    keywords: ['privasi', 'kamera', 'selfie'],
  ),
  _FaqEntry(
    id: 'hadir-cuti',
    category: 'kehadiran',
    question: 'Bagaimana alur persetujuan cuti, izin, dan lembur?',
    answer:
        'Ajukan melalui tab Layanan → Cuti & Izin atau Lembur. Pengajuan diteruskan berurutan ke Atasan Langsung dan HR, lengkap dengan linimasa status & nama approver.',
    keywords: ['sakit', 'tahunan', 'delegasi', 'approval', 'lembur'],
  ),
  _FaqEntry(
    id: 'reimb-alur',
    category: 'reimbursement',
    question: 'Berapa tahap persetujuan klaim reimbursement?',
    answer:
        'Klaim berjalan dari Menunggu Atasan → Menunggu Finance → Disetujui → Dibayar. Unggah foto struk JPG/PNG/WEBP atau PDF yang jelas agar verifikasi lebih cepat.',
    keywords: ['struk', 'nota', 'pdf', 'klaim', 'pencairan'],
  ),
  _FaqEntry(
    id: 'payroll-sensor',
    category: 'payroll',
    question: 'Mengapa nominal slip gaji dan 1721-A1 disembunyikan?',
    answer:
        'Demi privasi, nominal gaji disembunyikan secara default. Ketuk ikon mata dan verifikasi biometrik/PIN untuk melihat atau mengunduh PDF slip gaji milik Anda sendiri.',
    keywords: ['gaji', 'bupot', 'pajak', 'pdf', 'kasbon', 'cicilan'],
  ),
  _FaqEntry(
    id: 'perusahaan-sync',
    category: 'perusahaan',
    question: 'Apakah notifikasi & pengumuman sinkron dengan versi web?',
    answer:
        'Ya. Membaca pengumuman atau menandai notifikasi di aplikasi mobile otomatis memperbarui status di web KaryaHR, begitu juga sebaliknya.',
    keywords: ['notifikasi', 'pengumuman', 'polling', 'tugas', 'onboarding', 'direktori'],
  ),
  _FaqEntry(
    id: 'perusahaan-direktori',
    category: 'perusahaan',
    question: 'Data apa saja yang tampil di Direktori Rekan Kerja?',
    answer:
        'Hanya informasi kolaborasi kerja yang aman (nama, NIP, jabatan, departemen, cabang, email kerja, mode kerja, dan status hadir hari ini). Data sensitif seperti NIK, NPWP, alamat, dan gaji tidak pernah ditampilkan.',
    keywords: ['uu pdp', 'kontak', 'tim', 'rekan'],
  ),
];

/// Membuka bottom sheet **Bantuan & FAQ** yang dapat dicari dan difilter.
Future<void> showHelpFaqSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => const _HelpFaqSheetContent(),
  );
}

class _HelpFaqSheetContent extends StatefulWidget {
  const _HelpFaqSheetContent();

  @override
  State<_HelpFaqSheetContent> createState() => _HelpFaqSheetContentState();
}

class _HelpFaqSheetContentState extends State<_HelpFaqSheetContent> {
  final _searchController = TextEditingController();
  String _category = 'all';
  String _query = '';
  String? _expandedId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_FaqEntry> get _filtered {
    final q = _query.trim().toLowerCase();
    return _faqEntries.where((item) {
      if (_category != 'all' && item.category != _category) return false;
      if (q.isEmpty) return true;
      return item.question.toLowerCase().contains(q) ||
          item.answer.toLowerCase().contains(q) ||
          item.keywords.any((kw) => kw.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final items = _filtered;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    color: theme.colorScheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bantuan & FAQ',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Panduan penggunaan KaryaHR Mobile',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari pertanyaan atau kata kunci…',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: _faqCategories.map((cat) {
                  final selected = _category == cat.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat.label),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: theme.colorScheme.primary,
                      labelStyle: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _category = cat.key);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            Divider(height: 1, color: colors.border),
            Expanded(
              child: items.isEmpty
                  ? ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      children: [
                        BalancedEmptyCard(
                          icon: Icons.search_off_rounded,
                          tintBg: colors.infoBg,
                          tintFg: colors.infoFg,
                          title: 'Topik tidak ditemukan',
                          description:
                              'Coba kata kunci lain atau pilih kategori "Semua".',
                        ),
                      ],
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = items[index];
                        final expanded = _expandedId == entry.id;
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          color: theme.scaffoldBackgroundColor,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _expandedId = expanded ? null : entry.id;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          entry.question,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      AnimatedRotation(
                                        turns: expanded ? 0.5 : 0,
                                        duration:
                                            const Duration(milliseconds: 180),
                                        curve: Curves.easeOutCubic,
                                        child: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: colors.mutedForeground,
                                        ),
                                      ),
                                    ],
                                  ),
                                  AnimatedCrossFade(
                                    firstChild: const SizedBox.shrink(),
                                    secondChild: Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        entry.answer,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: colors.mutedForeground,
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                    crossFadeState: expanded
                                        ? CrossFadeState.showSecond
                                        : CrossFadeState.showFirst,
                                    duration:
                                        const Duration(milliseconds: 180),
                                    sizeCurve: Curves.easeOutCubic,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
