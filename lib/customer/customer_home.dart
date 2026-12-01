import 'package:petcare_mobile_app/shared/load_error.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/avatar_widget.dart';
import 'package:petcare_mobile_app/shared/app_utils.dart';
import 'package:petcare_mobile_app/customer/widgets/greeting_card.dart';
import 'package:petcare_mobile_app/customer/detail_klinik.dart';
import 'package:petcare_mobile_app/customer/profil/manage_pets_screen.dart';
import 'package:petcare_mobile_app/customer/profil/riwayat_screen.dart';
import 'package:petcare_mobile_app/customer/profil/notifikasi_screen.dart';
import 'package:petcare_mobile_app/customer/profil/edit_profile_screen.dart';
import 'package:petcare_mobile_app/customer/layanan/form_booking.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';
import 'package:petcare_mobile_app/shared/services/notification_service.dart';

class CustomerHome extends StatefulWidget {
  final Function(int, {int categoryIndex})? onNavigate;
  const CustomerHome({super.key, this.onNavigate});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  String _userName = 'Andi';
  String _userAvatar = '👤';
  List<dynamic> _pets = [];
  bool _isLoadingPets = true;
  List<dynamic> _bookings = [];
  bool _isLoadingBookings = true;
  bool? _tabVisible;
  bool _fetchingPets = false, _fetchingBookings = false;
  String? _petsError, _bookingsError;

  // Banner Slider States
  late PageController _pageController;
  final _currentBannerIndex = ValueNotifier<int>(0);
  Timer? _bannerTimer;
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    _fetchUserPets();
    _fetchRecentBookings();
    // Polling background notifications eagerly every 3 seconds (real-time responsiveness)
    _notificationTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!TickerMode.valuesOf(context).enabled ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      _checkAndTriggerPushNotifications();
    });

    _pageController = PageController(initialPage: 0);
    _startBannerTimer();
  }

  Future<void> _fetchUserPets() async {
    if (!mounted || _fetchingPets) return;
    _fetchingPets = true;
    setState(() {
      _isLoadingPets = true;
      _petsError = null;
    });
    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) {
        if (mounted) setState(() => _isLoadingPets = false);
        return;
      }

      final response = await http
          .get(
            Uri.parse('${KonfigurasiApi.baseUrl}/pets'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) throw StateError('Request failed');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] != true || data['data'] is! List) {
          throw const FormatException('Invalid response');
        }
        if (data['success'] == true && data['data'] is List) {
          if (mounted) setState(() => _pets = data['data'] as List<dynamic>);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _petsError = 'Data hewan gagal diperbarui. Periksa koneksi Anda.',
        );
      }
      debugPrint('Error fetching pets in home: $e');
    } finally {
      _fetchingPets = false;
      if (mounted) setState(() => _isLoadingPets = false);
    }
  }

  Future<void> _checkAndTriggerPushNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${KonfigurasiApi.baseUrl}/notifications'),
        headers: KonfigurasiApi.authHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          final List<dynamic> list = data['data'];
          bool hasNewNotification = false;

          for (var notif in list) {
            final int id = notif['id'];
            final String title = notif['title'] ?? 'PetCare Update';
            final String message = notif['message'] ?? '';
            final bool isRead = notif['is_read'] ?? false;

            if (!isRead) {
              final key = 'notif_shown_local_$id';
              final hasShown = prefs.getBool(key) ?? false;

              if (!hasShown) {
                hasNewNotification = true;
                await NotificationService().showNotification(
                  id: id,
                  title: title,
                  body: message,
                  payload: 'notif_$id',
                );
                await prefs.setBool(key, true);
              }
            }
          }

          // If a new notification has arrived, eagerly refresh the booking status cards on the dashboard!
          if (hasNewNotification) {
            _fetchRecentBookings();
          }
        }
      }
    } catch (e) {
      debugPrint('Error triggering push notifications: $e');
    }
  }

  Future<void> _fetchRecentBookings() async {
    if (!mounted || _fetchingBookings) return;
    _fetchingBookings = true;
    setState(() {
      _isLoadingBookings = true;
      _bookingsError = null;
    });
    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) {
        if (mounted) setState(() => _isLoadingBookings = false);
        return;
      }

      final response = await http
          .get(
            Uri.parse('${KonfigurasiApi.baseUrl}/bookings/my'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) throw StateError('Request failed');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] != true || data['data'] is! List) {
          throw const FormatException('Invalid response');
        }
        if (data['success'] == true && data['data'] is List) {
          if (mounted) {
            setState(() => _bookings = data['data'] as List<dynamic>);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _bookingsError =
              'Riwayat booking gagal diperbarui. Periksa koneksi Anda.',
        );
      }
      debugPrint('Error fetching bookings in home: $e');
    } finally {
      _fetchingBookings = false;
      if (mounted) setState(() => _isLoadingBookings = false);
    }
  }

  void _startBannerTimer() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!TickerMode.valuesOf(context).enabled ||
          MediaQuery.disableAnimationsOf(context) ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      if (_pageController.hasClients) {
        int next = _currentBannerIndex.value + 1;
        if (next >= 3) next = 0;
        _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _currentBannerIndex.dispose();
    _bannerTimer?.cancel();
    _notificationTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_tabVisible == false && visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshHomeData();
      });
    }
    _tabVisible = visible;
  }

  void _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('user_name') ?? 'Andi Pratama';
    if (!mounted) return;
    setState(() {
      _userName = name.split(' ')[0]; // Get the first name
      _userAvatar = prefs.getString('user_avatar') ?? '👤';
    });
  }

  Future<void> _refreshHomeData() async {
    _loadProfileData();
    await Future.wait([_fetchUserPets(), _fetchRecentBookings()]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refreshHomeData,
          color: AppColors.primaryPurple,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Top Header ───
                _buildHeader(context),
                if (_petsError != null && _pets.isNotEmpty)
                  LoadError(
                    message: _petsError!,
                    onRetry: _fetchingPets ? null : _fetchUserPets,
                  ),
                if (_bookingsError != null && _bookings.isNotEmpty)
                  LoadError(
                    message: _bookingsError!,
                    onRetry: _fetchingBookings ? null : _fetchRecentBookings,
                  ),
                const SizedBox(height: 20),

                // ─── Search Bar ───
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AnimatedFadeIn(
                    delay: const Duration(milliseconds: 200),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: isDark ? [] : AppColors.cardShadow,
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.transparent,
                        ),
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
                              enabled: false,
                              decoration: InputDecoration(
                                hintText: 'Cari layanan, dokter, info...',
                                hintStyle: TextStyle(
                                  color: isDark
                                      ? Colors.white38
                                      : AppColors.textMuted.withValues(
                                          alpha: 0.6,
                                        ),
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2E2E4A)
                                  : AppColors.primaryUltraLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.tune_rounded,
                              size: 18,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // ─── Greeting Card ───
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AnimatedFadeIn(
                    delay: const Duration(milliseconds: 300),
                    child: GreetingCard(userName: _userName),
                  ),
                ),
                const SizedBox(height: 24),

                // ─── Promo Sliding Banner ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 350),
                  child: _buildPromoSlider(context),
                ),
                const SizedBox(height: 24),

                // ─── Fitur Utama ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 400),
                  child: _buildFeatureGrid(context),
                ),
                const SizedBox(height: 14),

                // ─── Hewan Peliharaan ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 500),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hewan Peliharaan',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            TextButton(
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ManagePetsScreen(),
                                  ),
                                );
                                _fetchUserPets();
                              },
                              child: const Text(
                                'Lihat Semua',
                                style: TextStyle(
                                  color: AppColors.primaryPurple,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _petsError != null && _pets.isEmpty
                          ? LoadError(
                              message: _petsError!,
                              onRetry: _fetchUserPets,
                            )
                          : _isLoadingPets && _pets.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.primaryPurple,
                                  ),
                                ),
                              ),
                            )
                          : SizedBox(
                              height: 140,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                children: [
                                  if (_pets.isNotEmpty) ...[
                                    ..._pets.map((pet) {
                                      final index = _pets.indexOf(pet);
                                      final grad = index % 2 == 0
                                          ? AppColors.primaryGradient
                                          : AppColors.cardGradient;

                                      return GestureDetector(
                                        key: ValueKey('pet_card_${pet['id']}'),
                                        onTap: () {
                                          _showPetDetailBottomSheet(context, {
                                            'name': pet['name'] ?? 'Anabul',
                                            'emoji': pet['emoji'] ?? '🐱',
                                            'breed': pet['breed'] ?? 'Campuran',
                                            'age': pet['age'] ?? '1 tahun',
                                            'weight':
                                                pet['weight'] ?? 'Unknown',
                                            'gender': pet['gender'] ?? 'Jantan',
                                            'color':
                                                pet['color'] ?? 'Warna-warni',
                                            'allergies':
                                                pet['allergies'] ?? 'Tidak ada',
                                            'lastVisit': 'Belum ada kunjungan',
                                          });
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            right: 12,
                                          ),
                                          child: _buildPetMiniCard(
                                            pet['name'] ?? 'Anabul',
                                            pet['emoji'] ?? '🐱',
                                            pet['breed'] ?? 'Campuran',
                                            pet['age'] ?? '1 tahun',
                                            grad,
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                  _buildAddPetCard(context),
                                ],
                              ),
                            ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ─── Riwayat Kunjungan ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 600),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Riwayat Kunjungan',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const RiwayatScreen(),
                                  ),
                                ).then((_) => _fetchRecentBookings());
                              },
                              child: const Text(
                                'Lihat Semua',
                                style: TextStyle(
                                  color: AppColors.primaryPurple,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _bookingsError != null && _bookings.isEmpty
                            ? LoadError(
                                message: _bookingsError!,
                                onRetry: _fetchRecentBookings,
                              )
                            : _isLoadingBookings && _bookings.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.primaryPurple,
                                    ),
                                  ),
                                ),
                              )
                            : _bookings.isEmpty
                            ? Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 24,
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: isDark ? [] : AppColors.cardShadow,
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryPurple
                                            .withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 32,
                                        color: AppColors.primaryPurple,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Belum Ada Kunjungan',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Anda belum memiliki riwayat kunjungan. Mulai pesan layanan untuk anabul kesayangan Anda!',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? Colors.white70
                                            : AppColors.textSecondary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                children: _bookings.take(3).map((item) {
                                  final pet = item['pet'] ?? {};
                                  final service = item['service'] ?? {};

                                  String category = service['category'] ?? '';
                                  IconData icon = Icons.pets_rounded;
                                  if (category == 'grooming') {
                                    icon = Icons.content_cut_rounded;
                                  }
                                  if (category == 'penitipan') {
                                    icon = Icons.home_work_rounded;
                                  }
                                  if (category == 'kesehatan') {
                                    icon = Icons.medical_services_rounded;
                                  }
                                  if (category == 'antar_jemput') {
                                    icon = Icons.local_shipping_rounded;
                                  }
                                  if (category == 'konsultasi' ||
                                      category == 'konsultasi_online') {
                                    icon = Icons.chat_bubble_rounded;
                                  }

                                  // Format date: e.g. "2026-05-25" -> "25 Mei 2026"
                                  final formattedDate = formatTanggalId(
                                    item['booking_date'] ?? '',
                                  );

                                  final title =
                                      service['title'] ?? 'Layanan PetCare';
                                  final subtitle =
                                      '${pet['name'] ?? 'Anabul'} — $formattedDate';
                                  String status = item['status'] ?? 'Menunggu';
                                  final deliveryOption = item['delivery_option']
                                      ?.toString();
                                  if (category == 'penitipan' &&
                                      deliveryOption == '0') {
                                    if (status == 'Menunggu' ||
                                        status == 'Menunggu Hewan') {
                                      status = 'Menunggu Hewan Sampai';
                                    } else if (status == 'Dikonfirmasi' ||
                                        status == 'Hewan Sampai') {
                                      status = 'Sudah Sampai';
                                    }
                                  }

                                  Color statusCol = AppColors.info;
                                  if (status == 'Selesai' ||
                                      status == 'Sudah Sampai' ||
                                      status == 'Dikonfirmasi') {
                                    statusCol = AppColors.success;
                                  }
                                  if (status == 'Dibatalkan') {
                                    statusCol = AppColors.error;
                                  }
                                  if (status == 'Menunggu' ||
                                      status == 'Menunggu Hewan Sampai') {
                                    statusCol = AppColors.warning;
                                  }

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _buildVisitCard(
                                      context,
                                      icon,
                                      title,
                                      subtitle,
                                      status,
                                      statusCol,
                                    ),
                                  );
                                }).toList(),
                              ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // ─── Info Klinik Banner ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 700),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const DetailKlinik()),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primaryPurple,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: null,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Info Klinik',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Lihat detail lokasi, jam operasional, dan kontak klinik',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPetDetailBottomSheet(
    BuildContext context,
    Map<String, dynamic> pet,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E38) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pull Bar
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Emoji, Name & Breed Header
              Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        pet['emoji']!,
                        style: const TextStyle(fontSize: 40),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pet['name']!,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPurple.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            pet['breed']!,
                            style: const TextStyle(
                              color: AppColors.primaryPurple,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Healthy badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.emeraldGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Sehat',
                          style: TextStyle(
                            color: AppColors.emeraldGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                'Informasi Detail',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              // Details Grid (Age, Weight, Gender, Color)
              Row(
                children: [
                  _buildDetailTile(
                    context,
                    Icons.calendar_today_rounded,
                    'Umur',
                    pet['age']!,
                  ),
                  const SizedBox(width: 12),
                  _buildDetailTile(
                    context,
                    Icons.scale_rounded,
                    'Berat',
                    pet['weight']!,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildDetailTile(
                    context,
                    Icons.wc_rounded,
                    'Gender',
                    pet['gender']!,
                  ),
                  const SizedBox(width: 12),
                  _buildDetailTile(
                    context,
                    Icons.palette_rounded,
                    'Warna',
                    pet['color']!,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Extra Details (Allergies & Last Visit)
              _buildLargeDetailTile(
                context,
                Icons.warning_amber_rounded,
                'Alergi Makanan',
                pet['allergies']!,
                Colors.redAccent,
              ),
              const SizedBox(height: 12),
              _buildLargeDetailTile(
                context,
                Icons.medical_services_rounded,
                'Kunjungan Terakhir',
                pet['lastVisit']!,
                AppColors.primaryPurple,
              ),
              const SizedBox(height: 28),
              // Close button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Tutup Detail',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailTile(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF24243C) : AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.03),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: AppColors.primaryPurple),
                const SizedBox(width: 4),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLargeDetailTile(
    BuildContext context,
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF24243C) : AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.03),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoSlider(BuildContext context) {
    final promos = [
      {
        'icon': Icons.content_cut_rounded,
        'title': 'Promo Grooming!',
        'subtitle': 'Diskon 20% untuk grooming pertama hewan kesayanganmu.',
        'tag': 'FIRST-GROOM',
        'color': AppColors.primaryGradient,
      },
      {
        'icon': Icons.home_work_rounded,
        'title': 'Bebas Khawatir!',
        'subtitle': 'Titip 3 hari gratis antar jemput aman terpercaya.',
        'tag': 'FREE-SHUTTLE',
        'color': AppColors.primaryGradient,
      },
      {
        'icon': Icons.vaccines_rounded,
        'title': 'Vaksin Sehat Ceria',
        'subtitle': 'Paket Vaksin Lengkap + Vitamin diskon Rp 30.000.',
        'tag': 'VAKSIN-HEMAT',
        'color': AppColors.primaryGradient,
      },
    ];

    return Container(
      height: 140,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (idx) {
              _currentBannerIndex.value = idx;
            },
            itemCount: promos.length,
            itemBuilder: (ctx, i) {
              final promo = promos[i];
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: promo['color'] as Gradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: (promo['color'] as LinearGradient).colors[0]
                          .withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              promo['tag'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            promo['title'] as String,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            promo['subtitle'] as String,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      promo['icon'] as IconData,
                      size: 44,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ],
                ),
              );
            },
          ),
          // Dot Indicators
          Positioned(
            bottom: 12,
            left: 18,
            child: ValueListenableBuilder<int>(
              valueListenable: _currentBannerIndex,
              builder: (context, currentIndex, _) => Row(
                children: List.generate(promos.length, (idx) {
                  final isSelected = currentIndex == idx;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.only(right: 6),
                    width: isSelected ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: AnimatedFadeIn(
        child: Row(
          children: [
            // Avatar
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                ).then((value) {
                  if (value == true) {
                    _loadProfileData();
                  }
                });
              },
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: null,
                ),
                child: AvatarWidget(
                  avatar: _userAvatar,
                  size: 48,
                  fontSize: 24,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PetCare',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryPurple,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Klinik Hewan Cel Pet Care',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            // Notification Bell
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotifikasiScreen()),
                );
              },
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: isDark ? [] : AppColors.cardShadow,
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.transparent,
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        Icons.notifications_outlined,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        size: 24,
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.coralRed,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF1A1A2E)
                                : Colors.white,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureGrid(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fitur Utama', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildFeatureCard(
                  context,
                  'Grooming',
                  Icons.shower_rounded,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FormBookingScreen(
                        serviceTitle: 'Grooming',
                        serviceCategory: 'grooming',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFeatureCard(
                  context,
                  'Penitipan',
                  Icons.home_work_rounded,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FormBookingScreen(
                        serviceTitle: 'Penitipan Harian',
                        serviceCategory: 'penitipan',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFeatureCard(
                  context,
                  'Konsultasi',
                  Icons.medical_services_rounded,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FormBookingScreen(
                        serviceTitle: 'Konsultasi Dokter',
                        serviceCategory: 'konsultasi_online',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // White card design system with soft shadow and light border
    final cardBgColor = isDark ? const Color(0xFF24243C) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFECEDF6);
    final iconBgColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.primaryPurple.withValues(alpha: 0.12);
    final primaryColor = isDark ? Colors.white : AppColors.primaryPurple;
    final titleColor = isDark
        ? Colors.white.withValues(alpha: 0.95)
        : AppColors.textPrimary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 145,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardBgColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: AppColors.primaryPurple.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Centered & Enlarged Icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Center(child: Icon(icon, color: primaryColor, size: 28)),
            ),
            const SizedBox(height: 16),
            // Centered Title (Description removed)
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: titleColor,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetMiniCard(
    String name,
    String emoji,
    String breed,
    String age,
    Gradient gradient,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 170,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF24243C) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.primaryPurple.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFECEDF6),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top: Avatar + Pill Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: gradient,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 20)),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primaryPurple.withValues(alpha: 0.15)
                      : const Color(0xFFF2F3FC),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  'Aktif',
                  style: TextStyle(
                    color: isDark
                        ? AppColors.primaryLight
                        : AppColors.primaryPurple,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Middle: Name & Breed
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF1A1A2E),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                breed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? Colors.white54 : AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Bottom: weight detail card (suhu/temperature removed)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E30) : const Color(0xFFF8F9FE),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : const Color(0xFFF0F1FA),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.scale_rounded,
                  size: 10,
                  color: AppColors.primaryPurple,
                ),
                const SizedBox(width: 2),
                Text(
                  '4.2kg',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddPetCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ManagePetsScreen(autoOpenAddForm: true),
          ),
        );
        _fetchUserPets();
      },
      child: Container(
        width: 110,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF24243C) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFECEDF6),
            width: 1.5,
          ),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: AppColors.primaryPurple.withValues(alpha: 0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2E2E4A)
                    : AppColors.primaryUltraLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_rounded,
                color: AppColors.primaryPurple,
                size: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tambah',
              style: TextStyle(
                color: isDark ? Colors.white70 : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisitCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    String status,
    Color statusColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: isDark ? [] : AppColors.cardShadow,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: Icon(icon, color: statusColor, size: 22)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
