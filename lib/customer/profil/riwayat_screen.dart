import 'package:petcare_mobile_app/shared/load_error.dart';
import 'package:petcare_mobile_app/shared/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/shared/app_utils.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<_BookingItem> _bookings = [];
  bool _isLoading = true;
  bool? _tabVisible;
  bool _fetching = false;
  String? _loadError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_tabVisible == false && visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadBookings(isRefresh: true);
      });
    }
    _tabVisible = visible;
  }

  // Pagination & Scroll states
  late ScrollController _activeScrollController;
  late ScrollController _completedScrollController;
  int _currentPage = 1;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _activeScrollController = ScrollController()..addListener(_onActiveScroll);
    _completedScrollController = ScrollController()
      ..addListener(_onCompletedScroll);
    _loadBookings(isRefresh: true);
  }

  void _onActiveScroll() {
    if (_activeScrollController.position.pixels >=
        _activeScrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _loadMoreBookings();
      }
    }
  }

  void _onCompletedScroll() {
    if (_completedScrollController.position.pixels >=
        _completedScrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && !_isLoadingMore && _hasMore) {
        _loadMoreBookings();
      }
    }
  }

  void _loadMoreBookings() {
    if (_fetching || _isLoadingMore || !_hasMore) return;
    setState(() {
      _isLoadingMore = true;
    });
    _loadBookings();
  }

  Future<void> _loadBookings({bool isRefresh = false}) async {
    if (!mounted || _fetching) return;
    _fetching = true;
    setState(() => _loadError = null);
    if (isRefresh) {
      setState(() {
        _currentPage = 1;
        _hasMore = true;
        _isLoading = true;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
        return;
      }

      final response = await http
          .get(
            Uri.parse(
              '${KonfigurasiApi.baseUrl}/bookings/my?page=$_currentPage&limit=10',
            ),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) throw StateError('Request failed');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] != true || data['data'] is! List) {
          throw const FormatException('Invalid response');
        }
        if (data['success'] == true && data['data'] is List) {
          final List rawList = data['data'];
          final List<_BookingItem> loadedBookings = [];

          for (var item in rawList) {
            final pet = item['pet'] ?? {};
            final service = item['service'] ?? {};

            String category = service['category'] ?? '';
            IconData icon = Icons.pets_rounded;
            if (category == 'grooming') icon = Icons.content_cut_rounded;
            if (category == 'penitipan') icon = Icons.home_work_rounded;
            if (category == 'kesehatan') icon = Icons.medical_services_rounded;
            if (category == 'antar_jemput') icon = Icons.local_shipping_rounded;

            // Format date: e.g. "2026-05-25" -> "25 Mei 2026"
            final formattedDate = formatTanggalId(item['booking_date'] ?? '');

            double totalPrice =
                double.tryParse(item['total_price']?.toString() ?? '0') ?? 0;
            final breakdown = item['price_breakdown'] as Map<String, dynamic>?;
            final servicePrice =
                double.tryParse(
                  breakdown?['service_total']?.toString() ?? '',
                ) ??
                totalPrice;
            final driverFee =
                double.tryParse(breakdown?['delivery_fee']?.toString() ?? '') ??
                0;
            final foodFee =
                double.tryParse(breakdown?['food_fee']?.toString() ?? '') ?? 0;

            // Parse konsultasi_result if available (for completed health bookings)
            final konsultasiResult =
                item['konsultasi_result'] as Map<String, dynamic>?;

            loadedBookings.add(
              _BookingItem(
                id: 'BK-${item['id']}',
                icon: icon,
                title: service['title'] ?? 'Layanan PetCare',
                petName: pet['name'] ?? 'Anabul',
                date: formattedDate,
                time: item['booking_time'] ?? '09:00',
                price: 'Rp ${_formatRupiah(servicePrice)}',
                driverFee: 'Rp ${_formatRupiah(driverFee)}',
                foodFee: 'Rp ${_formatRupiah(foodFee)}',
                total: 'Rp ${_formatRupiah(totalPrice)}',
                paymentMethod: item['payment_method'] ?? 'GoPay',
                status: item['status'] ?? 'Menunggu',
                rating: null,
                deliveryOption: item['delivery_option']?.toString(),
                category: category,
                diagnosa: konsultasiResult?['diagnosa']?.toString(),
                resep: konsultasiResult?['resep']?.toString(),
                instruksi: konsultasiResult?['instruksi']?.toString(),
              ),
            );
          }

          if (mounted) {
            setState(() {
              if (_currentPage == 1) {
                _bookings.clear();
              }
              _bookings.addAll(loadedBookings);

              // If the returned list is empty or smaller than limit, we reached the end
              if (rawList.length < 10) {
                _hasMore = false;
              } else {
                _currentPage++;
              }

              _isLoading = false;
              _isLoadingMore = false;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _isLoadingMore = false;
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _isLoadingMore = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading bookings: $e');
      if (mounted) {
        setState(
          () => _loadError = 'Riwayat gagal diperbarui. Periksa koneksi Anda.',
        );
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } finally {
      _fetching = false;
    }
  }

  String _formatRupiah(double amount) {
    String str = amount.toInt().toString();
    String result = '';
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      result = str[i] + result;
      count++;
      if (count == 3 && i > 0) {
        result = '.$result';
        count = 0;
      }
    }
    return result;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _activeScrollController.dispose();
    _completedScrollController.dispose();
    super.dispose();
  }

  List<_BookingItem> get _activeBookings {
    // Status aktif sesuai Sequence Diagram:
    // Grooming: Dijadwalkan / Diproses
    // Penitipan: Dijadwalkan / Menunggu Hewan / Hewan Sampai
    // Konsultasi: Dijadwalkan / Berlangsung
    // Legacy: Terjadwal / Menunggu / Dikonfirmasi
    const activeStatuses = {
      'Terjadwal',
      'Menunggu',
      'Dijadwalkan',
      'Diproses',
      'Berlangsung',
      'Menunggu Hewan',
      'Hewan Sampai',
      'Dikonfirmasi',
    };
    return _bookings.where((b) => activeStatuses.contains(b.status)).toList();
  }

  List<_BookingItem> get _completedBookings {
    return _bookings
        .where((b) => b.status == 'Selesai' || b.status == 'Dibatalkan')
        .toList();
  }

  void _showInvoice(BuildContext context, _BookingItem item) {
    final bool hasKonsultasiResult =
        (item.category == 'konsultasi' || item.category == 'kesehatan') &&
        item.status == 'Selesai' &&
        (item.diagnosa != null || item.resep != null || item.instruksi != null);

    showModalBottomSheet(
      context: context,
      sheetAnimationStyle: AppMotion.style(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: hasKonsultasiResult ? 0.85 : 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(ctx).padding.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pull Bar indicator
                  Container(
                    width: 40,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Heading
                  const Text(
                    'Resi Pemesanan',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.id,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // --- Receipt Detail Block ---
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      children: [
                        _buildInvoiceRow('Layanan', item.title, isBold: true),
                        const Divider(height: 20, color: AppColors.divider),
                        _buildInvoiceRow('Hewan', item.petName),
                        const SizedBox(height: 8),
                        _buildInvoiceRow('Tanggal', item.date),
                        const SizedBox(height: 8),
                        _buildInvoiceRow('Jam', '${item.time} WIB'),
                        const SizedBox(height: 8),
                        _buildInvoiceRow('Metode Bayar', item.paymentMethod),
                        const Divider(height: 20, color: AppColors.divider),
                        _buildInvoiceRow('Biaya Layanan', item.price),
                        const SizedBox(height: 8),
                        _buildInvoiceRow('Biaya Antar Jemput', item.driverFee),
                        if (item.foodFee != 'Rp 0') ...[
                          const SizedBox(height: 8),
                          _buildInvoiceRow('Biaya Makanan', item.foodFee),
                        ],
                        const Divider(height: 20, color: AppColors.divider),
                        _buildInvoiceRow(
                          'Total Pembayaran',
                          item.total,
                          isBold: true,
                          color: AppColors.primaryPurple,
                          fontSize: 15,
                        ),
                      ],
                    ),
                  ),

                  // --- Hasil Konsultasi Section (only for completed health bookings) ---
                  if (hasKonsultasiResult) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryPurple.withValues(alpha: 0.08),
                            AppColors.primaryPurple.withValues(alpha: 0.04),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.primaryPurple.withValues(
                            alpha: 0.25,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Section Header
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryPurple.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.medical_information_rounded,
                                  color: AppColors.primaryPurple,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Hasil Konsultasi',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: AppColors.primaryPurple,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(
                            color: AppColors.primaryPurple,
                            height: 1,
                            thickness: 0.4,
                          ),
                          const SizedBox(height: 14),

                          // Diagnosa
                          if (item.diagnosa != null &&
                              item.diagnosa!.isNotEmpty) ...[
                            _buildMedicalRow(
                              icon: '🩺',
                              label: 'Diagnosa',
                              value: item.diagnosa!,
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Resep
                          if (item.resep != null && item.resep!.isNotEmpty) ...[
                            _buildMedicalRow(
                              icon: '💊',
                              label: 'Resep Obat',
                              value: item.resep!,
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Instruksi
                          if (item.instruksi != null &&
                              item.instruksi!.isNotEmpty)
                            _buildMedicalRow(
                              icon: '📋',
                              label: 'Instruksi Perawatan',
                              value: item.instruksi!,
                            ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          onPressed: () => Navigator.pop(ctx),
                          variant: ButtonVariant.outlined,
                          child: const Text('Tutup'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMedicalRow({
    required String icon,
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 22),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
    double fontSize = 13,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  void _showCancelConfirmation(_BookingItem item) {
    showDialog(
      context: context,
      animationStyle: AppMotion.style(context),
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Text('⚠️ ', style: TextStyle(fontSize: 22)),
            Text(
              'Batalkan Pemesanan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin membatalkan pemesanan ${item.title} untuk ${item.petName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Kembali',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final error = await _cancelBookingOnServer(item.id);
              if (!mounted) return;
              if (error == null) {
                setState(() => item.status = 'Dibatalkan');
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(error ?? 'Pemesanan dibatalkan dengan sukses.'),
                  backgroundColor: AppColors.coralRed,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            child: const Text(
              'Ya, Batalkan',
              style: TextStyle(
                color: AppColors.coralRed,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _cancelBookingOnServer(String bookingId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        return 'Silakan login kembali untuk membatalkan pemesanan.';
      }

      final rawId = bookingId.replaceAll('BK-', '');
      final response = await http
          .post(
            Uri.parse('${KonfigurasiApi.baseUrl}/bookings/$rawId/cancel'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return null;
      } else {
        final body = jsonDecode(response.body);
        return body['message'] as String? ??
            'Pemesanan belum berhasil dibatalkan.';
      }
    } catch (e) {
      debugPrint('Error cancelling booking: $e');
      return 'Pembatalan belum terkonfirmasi. Periksa koneksi dan muat ulang riwayat.';
    }
  }

  void _showRescheduleDialog(_BookingItem item) {
    DateTime selectedDate = DateTime.now();
    String selectedTime = '10:00';
    final List<String> times = [
      '09:00',
      '10:00',
      '11:00',
      '13:00',
      '14:00',
      '15:00',
    ];

    showDialog(
      context: context,
      animationStyle: AppMotion.style(context),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Atur Jadwal Ulang',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih Tanggal Baru:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) {
                        setDlgState(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryUltraLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '📅 ${selectedDate.day} Mei 2026',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                          const Icon(
                            Icons.calendar_month_rounded,
                            color: AppColors.primaryPurple,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Pilih Jam Baru:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: times.map((t) {
                      final active = selectedTime == t;
                      return GestureDetector(
                        onTap: () => setDlgState(() => selectedTime = t),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryPurple
                                : AppColors.cardBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active
                                  ? AppColors.primaryPurple
                                  : AppColors.divider,
                            ),
                          ),
                          child: Text(
                            t,
                            style: TextStyle(
                              color: active
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      item.date = '${selectedDate.day} Mei 2026';
                      item.time = selectedTime;
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Jadwal berhasil diubah menjadi ${item.date} pukul ${item.time}.',
                        ),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'Simpan',
                    style: TextStyle(
                      color: AppColors.primaryPurple,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showRatingSheet(_BookingItem item) {
    int chosenStars = 5;
    showModalBottomSheet(
      context: context,
      sheetAnimationStyle: AppMotion.style(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setRatingState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(ctx).padding.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Beri Rating Layanan',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bagaimana kepuasan Anda terhadap ${item.title}?',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starNum = index + 1;
                      final active = starNum <= chosenStars;
                      return GestureDetector(
                        onTap: () =>
                            setRatingState(() => chosenStars = starNum),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            active
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: active ? Colors.amber : AppColors.textMuted,
                            size: 40,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const TextField(
                      decoration: InputDecoration(
                        hintText: 'Tulis ulasan Anda (opsional)...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                        border: InputBorder.none,
                      ),
                      maxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          child: const Text('Kirim Ulasan'),
                          onPressed: () {
                            setState(() {
                              item.rating = chosenStars;
                            });
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Terima kasih atas ulasan Anda! ❤️',
                                ),
                                backgroundColor: AppColors.primaryPurple,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Riwayat Kunjungan & Booking',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        leading: Navigator.canPop(context)
            ? GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              )
            : null,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryPurple,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primaryPurple,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'Aktif'),
            Tab(text: 'Selesai'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_loadError != null)
            LoadError(
              message: _loadError!,
              onRetry: _fetching ? null : () => _loadBookings(isRefresh: true),
            ),
          if (_isLoading && _bookings.isNotEmpty)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _loadError != null && _bookings.isEmpty
                ? const SizedBox()
                : TabBarView(
                    controller: _tabController,
                    children: [_buildActiveTab(), _buildCompletedTab()],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTab() {
    return RefreshIndicator(
      onRefresh: () => _loadBookings(isRefresh: true),
      color: AppColors.primaryPurple,
      child: _isLoading && _bookings.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryPurple,
                ),
              ),
            )
          : _activeBookings.isEmpty
          ? SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Container(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height * 0.65,
                ),
                alignment: Alignment.center,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Tidak ada booking yang aktif',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              controller: _activeScrollController,
              padding: const EdgeInsets.all(20),
              itemCount: _activeBookings.length + 1,
              itemBuilder: (ctx, idx) {
                if (idx == _activeBookings.length) {
                  if (_isLoadingMore) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primaryPurple,
                          ),
                          strokeWidth: 2.5,
                        ),
                      ),
                    );
                  }
                  if (!_hasMore && _activeBookings.isNotEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Semua booking aktif telah ditampilkan',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  }
                  return const SizedBox(height: 80);
                }
                final item = _activeBookings[idx];
                return AnimatedFadeIn(
                  delay: Duration(milliseconds: idx * 80),
                  child: _buildCard(item),
                );
              },
            ),
    );
  }

  Widget _buildCompletedTab() {
    return RefreshIndicator(
      onRefresh: () => _loadBookings(isRefresh: true),
      color: AppColors.primaryPurple,
      child: _isLoading && _bookings.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryPurple,
                ),
              ),
            )
          : _completedBookings.isEmpty
          ? SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Container(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height * 0.65,
                ),
                alignment: Alignment.center,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada riwayat kunjungan selesai',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              controller: _completedScrollController,
              padding: const EdgeInsets.all(20),
              itemCount: _completedBookings.length + 1,
              itemBuilder: (ctx, idx) {
                if (idx == _completedBookings.length) {
                  if (_isLoadingMore) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primaryPurple,
                          ),
                          strokeWidth: 2.5,
                        ),
                      ),
                    );
                  }
                  if (!_hasMore && _completedBookings.isNotEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Semua riwayat kunjungan telah ditampilkan',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  }
                  return const SizedBox(height: 80);
                }
                final item = _completedBookings[idx];
                return AnimatedFadeIn(
                  delay: Duration(milliseconds: idx * 80),
                  child: _buildCard(item),
                );
              },
            ),
    );
  }

  Widget _buildCard(_BookingItem item) {
    // Status color mapping sesuai Sequence Diagram
    final displayStatus = item.displayStatus;
    Color statusCol = AppColors.info;
    if (displayStatus == 'Selesai' ||
        displayStatus == 'Sudah Sampai' ||
        displayStatus == 'Dikonfirmasi') {
      statusCol = AppColors.success;
    }
    if (displayStatus == 'Dibatalkan') statusCol = AppColors.error;
    if (displayStatus == 'Menunggu' ||
        displayStatus == 'Menunggu Hewan' ||
        displayStatus == 'Menunggu Hewan Sampai') {
      statusCol = AppColors.warning;
    }
    if (displayStatus == 'Dijadwalkan' || displayStatus == 'Terjadwal') {
      statusCol = AppColors.info;
    }
    if (displayStatus == 'Diproses' ||
        displayStatus == 'Berlangsung' ||
        displayStatus == 'Hewan Sampai') {
      statusCol = AppColors.primaryPurple;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          // Row 1: Emoji, title, Status
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: statusCol.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Icon(item.icon, color: statusCol, size: 22),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Peliharaan: ${item.petName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusCol.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  displayStatus,
                  style: TextStyle(
                    color: statusCol,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 14),

          // Row 2: Date & Time info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    item.date,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${item.time} WIB',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Row 3: Action Buttons
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  onPressed: () => _showInvoice(context, item),
                  variant: ButtonVariant.outlined,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  child: const Text('Detail Resi'),
                ),
              ),
              const SizedBox(width: 10),
              if (item.status == 'Terjadwal' ||
                  item.status == 'Menunggu' ||
                  item.status == 'Dijadwalkan') ...[
                Expanded(
                  child: CustomButton(
                    onPressed: () => _showRescheduleDialog(item),
                    variant: ButtonVariant.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    child: const Text('Ubah Jadwal'),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => _showCancelConfirmation(item),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.coralRed.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.delete_forever_rounded,
                      color: AppColors.coralRed,
                      size: 18,
                    ),
                  ),
                ),
              ],
              if (item.status == 'Selesai') ...[
                if (item.rating == null)
                  Expanded(
                    child: CustomButton(
                      onPressed: () => _showRatingSheet(item),
                      variant: ButtonVariant.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      child: const Text('Beri Ulasan'),
                    ),
                  )
                else
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Colors.amber,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Dinilai ${item.rating}/5',
                            style: const TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BookingItem {
  final String id;
  final IconData icon;
  final String title;
  final String petName;
  String date;
  String time;
  final String price;
  final String driverFee;
  final String foodFee;
  final String total;
  final String paymentMethod;
  String status;
  int? rating;
  final String? deliveryOption;
  final String category;
  // Konsultasi result fields (only populated for completed health bookings)
  final String? diagnosa;
  final String? resep;
  final String? instruksi;

  _BookingItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.petName,
    required this.date,
    required this.time,
    required this.price,
    required this.driverFee,
    required this.foodFee,
    required this.total,
    required this.paymentMethod,
    required this.status,
    this.rating,
    this.deliveryOption,
    required this.category,
    this.diagnosa,
    this.resep,
    this.instruksi,
  });

  String get displayStatus {
    if (category == 'penitipan' && deliveryOption == '0') {
      if (status == 'Menunggu' || status == 'Menunggu Hewan') {
        return 'Menunggu Hewan Sampai';
      }
      if (status == 'Dikonfirmasi' || status == 'Hewan Sampai') {
        return 'Sudah Sampai';
      }
    }
    return status;
  }
}
