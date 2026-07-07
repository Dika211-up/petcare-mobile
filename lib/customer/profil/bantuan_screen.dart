import 'package:flutter/material.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';

class BantuanScreen extends StatefulWidget {
  const BantuanScreen({super.key});

  @override
  State<BantuanScreen> createState() => _BantuanScreenState();
}

class _BantuanScreenState extends State<BantuanScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _expandedFAQIndex;

  final List<_FAQItem> _faqData = [
    _FAQItem(
      question: 'Bagaimana cara melakukan booking layanan?',
      answer:
          'Anda dapat langsung memilih salah satu menu layanan utama (seperti Penitipan, Grooming, atau Kesehatan) di halaman Beranda (Home), pilih jenis layanan/dokter yang Anda inginkan, lalu isi tanggal, jam, serta hewan peliharaan Anda. Konfirmasi pemesanan di langkah terakhir.',
    ),
    _FAQItem(
      question: 'Apa itu fitur Monitoring Kamera Live?',
      answer:
          'Fitur Monitoring memungkinkan Anda melihat kondisi hewan peliharaan secara langsung (LIVE) di area penitipan. Anda juga dapat memantau indikator lingkungan kandang seperti suhu, kelembapan, dan status lampu melalui sensor IoT terintegrasi. Semua data ini sekarang tersaji dalam satu kartu terpadu di halaman "Monitoring".',
    ),
    _FAQItem(
      question: 'Apakah ada layanan antar jemput hewan?',
      answer:
          'Ya, kami menyediakan layanan antar jemput hewan peliharaan Anda. Saat mengisi form booking, aktifkan opsi "Gunakan Driver Antar Jemput" untuk mengaktifkan driver.',
    ),
    _FAQItem(
      question: 'Bagaimana metode pembayaran yang tersedia?',
      answer:
          'Kami menerima pembayaran digital (GoPay, OVO, Dana) serta Transfer Bank (Virtual Account). Setelah Anda memilih metode pembayaran pada form booking, instruksi pembayaran akan muncul di layar. Konfirmasi pembayaran dilakukan secara otomatis oleh sistem kami setelah pembayaran diselesaikan.',
    ),
    _FAQItem(
      question: 'Bagaimana cara membatalkan atau mengubah jadwal booking?',
      answer:
          'Masuk ke profil Anda, lalu ketuk tombol "Kunjungan" di dalam kartu utama profil Anda untuk membuka Riwayat Kunjungan & Booking. Pada tab "Aktif", pilih pemesanan yang ingin diubah jadwalnya (Ubah Jadwal) atau dibatalkan (Batalkan Pemesanan).',
    ),
    _FAQItem(
      question:
          'Bagaimana cara melakukan konsultasi online dengan dokter hewan?',
      answer:
          'Masuk ke halaman utama (Home), pilih menu "Konsultasi Online", lalu pilih dokter hewan yang tersedia serta jadwal konsultasi yang diinginkan. Setelah menyelesaikan pembayaran, tombol "Mulai Chat Konsultasi" akan aktif untuk langsung menghubungkan Anda ke ruang chat dengan dokter.',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_FAQItem> get _filteredFAQs {
    if (_searchQuery.trim().isEmpty) return _faqData;
    return _faqData
        .where(
          (faq) =>
              faq.question.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              faq.answer.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  void _showHelplineToast(String channel) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.phone_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('Simulasi membuka kontak: $channel')),
          ],
        ),
        backgroundColor: AppColors.primaryPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Bantuan & FAQ',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ─── Header Search Area ───
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: AnimatedFadeIn(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        color: AppColors.textMuted,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            hintText: 'Cari pertanyaan Anda...',
                            border: InputBorder.none,
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: AppColors.textMuted,
                            ),
                          ),
                          onChanged: (v) {
                            setState(() {
                              _searchQuery = v;
                              _expandedFAQIndex =
                                  null; // collapse all on search
                            });
                          },
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                          child: const Icon(
                            Icons.clear_rounded,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Direct Contact Channels ───
                  AnimatedFadeIn(
                    delay: const Duration(milliseconds: 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hubungi Layanan Pelanggan',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _buildHelplineCard(
                              Icons.chat_bubble_outline_rounded,
                              'WhatsApp',
                              'Tanya jawab instan',
                              'Tersedia 24 jam',
                              () => _showHelplineToast(
                                'WhatsApp Customer Service',
                              ),
                            ),
                            const SizedBox(width: 12),
                            _buildHelplineCard(
                              Icons.phone_rounded,
                              'Hotline',
                              'Hubungi call center',
                              'Jam 08:00 - 20:00',
                              () => _showHelplineToast(
                                'Call Center Cel Pet Care',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ─── FAQ Accordion ───
                  AnimatedFadeIn(
                    delay: const Duration(milliseconds: 200),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pertanyaan Umum (FAQ)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _filteredFAQs.isEmpty
                            ? _buildEmptySearch()
                            : Column(
                                children: List.generate(_filteredFAQs.length, (
                                  idx,
                                ) {
                                  final faq = _filteredFAQs[idx];
                                  final isExpanded = _expandedFAQIndex == idx;
                                  return _buildFAQCard(faq, idx, isExpanded);
                                }),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySearch() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      width: double.infinity,
      child: const Column(
        children: [
          Icon(Icons.search_rounded, size: 32, color: AppColors.textMuted),
          SizedBox(height: 12),
          Text(
            'Pertanyaan tidak ditemukan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Coba gunakan kata kunci lainnya.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildHelplineCard(
    IconData icon,
    String title,
    String subtitle,
    String hour,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: AppColors.primaryPurple),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hour,
                style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFAQCard(_FAQItem faq, int index, bool isExpanded) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.cardShadow,
        border: Border.all(
          color: isExpanded
              ? AppColors.primaryPurple.withValues(alpha: 0.2)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: ValueKey(faq.question),
          initiallyExpanded: isExpanded,
          onExpansionChanged: (expanded) {
            setState(() {
              _expandedFAQIndex = expanded ? index : null;
            });
          },
          title: Text(
            faq.question,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: isExpanded
                  ? AppColors.primaryPurple
                  : AppColors.textPrimary,
            ),
          ),
          trailing: Icon(
            isExpanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            color: isExpanded ? AppColors.primaryPurple : AppColors.textMuted,
            size: 20,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(color: AppColors.divider, height: 1),
                  const SizedBox(height: 10),
                  Text(
                    faq.answer,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FAQItem {
  final String question;
  final String answer;

  _FAQItem({required this.question, required this.answer});
}
