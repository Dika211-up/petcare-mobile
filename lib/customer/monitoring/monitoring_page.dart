import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';
import 'package:petcare_mobile_app/customer/layanan/form_booking.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';
import 'package:petcare_mobile_app/shared/services/notification_service.dart';

class MonitoringPage extends StatefulWidget {
  const MonitoringPage({super.key});

  @override
  State<MonitoringPage> createState() => _MonitoringPageState();
}

class _MonitoringPageState extends State<MonitoringPage>
    with TickerProviderStateMixin {
  // ─── State ───
  bool _isLoading = true;
  bool _hasActiveBoarding = false;
  bool _isSwitchingPet = false;

  List<Map<String, dynamic>> _activeBoardings = [];
  int _selectedPetIndex = 0;
  int? _previewedUpdateIndex;

  // ── Life Update state (sesuai Sequence Diagram Penitipan) ──
  List<Map<String, dynamic>> _lifeUpdates = [];

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  late AnimationController _switchController;
  late Animation<double> _switchFadeAnimation;

  Timer? _monitoringTimer;

  String get _baseUrl => KonfigurasiApi.baseUrl;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _switchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _switchFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _switchController, curve: Curves.easeOut),
    );
    _switchController.value = 1.0;

    _fetchMonitoringData();
    _fetchLifeUpdates();

    // Eager Polling: Check for updates every 3 seconds dynamically (real-time responsiveness)
    _monitoringTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!TickerMode.valuesOf(context).enabled ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      _fetchMonitoringData();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    _switchController.duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 200);
    if (reduced) {
      _pulseController.stop();
      _pulseController.value = 1;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _switchController.dispose();
    _monitoringTimer?.cancel();
    super.dispose();
  }

  // ─── API Connection ───
  Future<void> _fetchMonitoringData() async {
    try {
      final token = await KonfigurasiApi.getToken() ?? '';

      final response = await http.get(
        Uri.parse('$_baseUrl/monitoring/active'),
        headers: KonfigurasiApi.authHeaders(token),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['has_active_boarding'] == true) {
          final data = body['data'];
          final List<dynamic> boardings = data['active_boardings'] ?? [];

          final oldHasActive = _hasActiveBoarding;
          final oldLength = _activeBoardings.length;

          setState(() {
            _hasActiveBoarding = true;
            _activeBoardings = boardings.map<Map<String, dynamic>>((b) {
              return {
                'booking': b['booking'] ?? {},
                'cctv': b['cctv_kandang'] ?? {},
              };
            }).toList();

            if (!oldHasActive || boardings.length != oldLength) {
              _selectedPetIndex = 0;
              _previewedUpdateIndex = null;
            }
            _isLoading = false;
          });
          _showLifeUpdateNotificationOnce();
        } else {
          setState(() {
            _hasActiveBoarding = false;
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _hasActiveBoarding = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasActiveBoarding = false;
        _isLoading = false;
      });
    }
  }

  // ─── Pet Switching Logic ───
  void _switchPet(int index) async {
    if (index == _selectedPetIndex || _isSwitchingPet) return;

    setState(() {
      _isSwitchingPet = true;
      _previewedUpdateIndex = null;
    });

    // Fade out
    await _switchController.reverse();

    if (!mounted) return;
    setState(() {
      _selectedPetIndex = index;
    });

    // Fade in
    await _switchController.forward();

    if (!mounted) return;
    setState(() => _isSwitchingPet = false);
  }

  // ─── Helpers ───
  Map<String, dynamic> get _currentBoarding =>
      _activeBoardings.isNotEmpty ? _activeBoardings[_selectedPetIndex] : {};

  Map<String, dynamic> get _currentBooking =>
      (_currentBoarding['booking'] as Map<String, dynamic>?) ?? {};

  String get _petName {
    final pet = _currentBooking['pet'];
    if (pet is Map<String, dynamic>) return pet['name'] ?? 'Anabul';
    return 'Anabul';
  }

  String get _petBreed {
    final pet = _currentBooking['pet'];
    if (pet is Map<String, dynamic>) return pet['breed'] ?? '';
    return '';
  }

  String get _serviceName {
    final service = _currentBooking['service'];
    if (service is Map<String, dynamic>) return service['title'] ?? 'Penitipan';
    return 'Penitipan';
  }

  // ─── Navigation ───
  void _bookPenitipan() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const FormBookingScreen(
          serviceTitle: 'Penitipan Hewan',
          serviceCategory: 'penitipan',
        ),
      ),
    );
    // Refresh when returning
    setState(() => _isLoading = true);
    _fetchMonitoringData();
  }

  // ══════════════════════════════════════════════
  // LIFE UPDATE (sesuai Sequence Diagram Penitipan)
  // Loop: [Setiap 1 jam selama masa penitipan]
  //  captureimage() → kirimcapturedimage(img, timestamp)
  //  → simpanlifeupdate(id, img, timestamp) → tampilkanlifeupdate(id, foto)
  // ══════════════════════════════════════════════

  Future<void> _fetchLifeUpdates() async {
    // Simulasi data life update karena belum ada backend endpoint
    // Pada production, ini akan memanggil GET /monitoring/life-updates/{booking_id}
    await Future.delayed(const Duration(milliseconds: 300));

    final now = DateTime.now();
    if (mounted) {
      setState(() {
        _lifeUpdates = [
          {
            'timestamp': DateTime(
              now.year,
              now.month,
              now.day,
              8,
              0,
            ).toIso8601String(),
            'icon': Icons.photo_camera_rounded,
            'color': AppColors.primaryPurple,
            'dog_image':
                'https://images.unsplash.com/photo-1543466835-00a7907e9de1?w=600&auto=format&fit=crop',
            'cat_image':
                'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=600&auto=format&fit=crop',
          },
          {
            'timestamp': DateTime(
              now.year,
              now.month,
              now.day,
              9,
              0,
            ).toIso8601String(),
            'icon': Icons.photo_camera_rounded,
            'color': AppColors.primaryPurple,
            'dog_image':
                'https://images.unsplash.com/photo-1534361960057-19889db9621e?w=600&auto=format&fit=crop',
            'cat_image':
                'https://images.unsplash.com/photo-1533738363-b7f9aef128ce?w=600&auto=format&fit=crop',
          },
          {
            'timestamp': DateTime(
              now.year,
              now.month,
              now.day,
              10,
              0,
            ).toIso8601String(),
            'icon': Icons.photo_camera_rounded,
            'color': AppColors.primaryPurple,
            'dog_image':
                'https://images.unsplash.com/photo-1583511655857-d19b40a7a54e?w=600&auto=format&fit=crop',
            'cat_image': 'assets/images/persian_cat.png',
          },
          {
            'timestamp': DateTime(
              now.year,
              now.month,
              now.day,
              11,
              0,
            ).toIso8601String(),
            'icon': Icons.photo_camera_rounded,
            'color': AppColors.primaryPurple,
            'dog_image':
                'https://images.unsplash.com/photo-1517849845537-4d257902454a?w=600&auto=format&fit=crop',
            'cat_image': 'assets/images/calico_cat.jpg',
          },
          {
            'timestamp': DateTime(
              now.year,
              now.month,
              now.day,
              12,
              0,
            ).toIso8601String(),
            'icon': Icons.photo_camera_rounded,
            'color': AppColors.primaryPurple,
            'dog_image':
                'https://images.unsplash.com/photo-1507146426996-ef05306b995a?w=600&auto=format&fit=crop',
            'cat_image': 'assets/images/funny_cat.jpg',
          },
        ];
      });
      _showLifeUpdateNotificationOnce();
    }
  }

  Future<void> _showLifeUpdateNotificationOnce() async {
    try {
      if (_currentBooking.isEmpty || _currentBooking['id'] == null) return;
      final prefs = await SharedPreferences.getInstance();
      final key = 'life_update_notif_shown_${_currentBooking['id']}';
      final hasShown = prefs.getBool(key) ?? false;

      if (!hasShown) {
        await NotificationService().showNotification(
          id: 99,
          title: 'Life Update Tersedia!',
          body:
              'Foto terbaru untuk $_petName di kandang sudah bisa diakses sekarang.',
          payload: 'life_update',
        );
        await prefs.setBool(key, true);
      }
    } catch (e) {
      debugPrint('Error showing life update notification: $e');
    }
  }

  Widget _buildLifeUpdateSection(
    bool isDark,
    Color cardBgColor,
    Color textPrim,
    Color textSec,
  ) {
    if (_lifeUpdates.isEmpty) return const SizedBox.shrink();

    final pet = _currentBooking['pet'];
    final breed = pet is Map<String, dynamic> ? (pet['breed'] ?? '') : '';
    final name = pet is Map<String, dynamic>
        ? (pet['name'] ?? 'Anabul')
        : 'Anabul';

    final isDog =
        breed.toLowerCase().contains('retriever') ||
        breed.toLowerCase().contains('poodle') ||
        breed.toLowerCase().contains('bulldog') ||
        breed.toLowerCase().contains('anjing') ||
        name.toLowerCase().contains('rocky');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : AppColors.softShadow,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Life Update',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrim,
                      ),
                    ),
                    Text(
                      'Foto otomatis setiap 1 jam',
                      style: TextStyle(fontSize: 11, color: textSec),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryPurple,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Auto',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Life Update Timeline
          ...List.generate(_lifeUpdates.length, (index) {
            final update = _lifeUpdates[index];
            final timestamp = DateTime.tryParse(update['timestamp'] ?? '');
            final timeStr = timestamp != null
                ? '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}'
                : '--:--';
            final isLast = index == _lifeUpdates.length - 1;
            final color = AppColors.primaryPurple;
            final icon =
                update['icon'] as IconData? ?? Icons.photo_camera_rounded;

            // Highlight status
            final currentPreviewIndex =
                _previewedUpdateIndex ??
                (_lifeUpdates.isNotEmpty ? _lifeUpdates.length - 1 : null);
            final isCurrentPreview = currentPreviewIndex == index;

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Timeline connector
                  SizedBox(
                    width: 32,
                    child: Column(
                      children: [
                        // Top line
                        Expanded(
                          child: Container(
                            width: 2,
                            color: index > 0
                                ? (isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : AppColors.divider)
                                : Colors.transparent,
                          ),
                        ),
                        // Circle
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: isCurrentPreview
                                ? color
                                : color.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCurrentPreview
                                  ? color
                                  : color.withValues(alpha: 0.4),
                              width: isCurrentPreview ? 2.0 : 1.5,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              icon,
                              size: 14,
                              color: isCurrentPreview ? Colors.white : color,
                            ),
                          ),
                        ),
                        // Bottom line
                        Expanded(
                          child: Container(
                            width: 2,
                            color: index < _lifeUpdates.length - 1
                                ? (isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : AppColors.divider)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Content
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _previewedUpdateIndex = index;
                        });
                      },
                      child: Container(
                        margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrentPreview
                              ? (isDark
                                    ? color.withValues(alpha: 0.12)
                                    : color.withValues(alpha: 0.08))
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.04)
                                    : AppColors.backgroundLight.withValues(
                                        alpha: 0.7,
                                      )),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrentPreview
                                ? color
                                : (isDark
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : AppColors.divider),
                            width: isCurrentPreview ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Mini thumbnail of the hourly image
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isCurrentPreview
                                      ? color
                                      : color.withValues(alpha: 0.2),
                                  width: isCurrentPreview ? 1.5 : 1.0,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child:
                                    ((isDog
                                                ? update['dog_image']
                                                : update['cat_image']) ??
                                            '')
                                        .startsWith('assets/')
                                    ? Image.asset(
                                        (isDog
                                                ? update['dog_image']
                                                : update['cat_image']) ??
                                            '',
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Center(
                                                  child: Icon(
                                                    Icons.photo_rounded,
                                                    size: 20,
                                                    color: color,
                                                  ),
                                                ),
                                      )
                                    : Image.network(
                                        (isDog
                                                ? update['dog_image']
                                                : update['cat_image']) ??
                                            '',
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Center(
                                                  child: Icon(
                                                    Icons.photo_rounded,
                                                    size: 20,
                                                    color: color,
                                                  ),
                                                ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.access_time_rounded,
                                        size: 13,
                                        color: isCurrentPreview
                                            ? (isDark
                                                  ? Colors.white70
                                                  : AppColors.textPrimary)
                                            : textSec,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$timeStr WIB',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isCurrentPreview
                                              ? (isDark
                                                    ? Colors.white
                                                    : AppColors.textPrimary)
                                              : textSec,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (index == _lifeUpdates.length - 1) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.success.withValues(
                                              alpha: 0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Text(
                                            'Terbaru',
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: AppColors.success,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── Build ───
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : Colors.white;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ───
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: AnimatedFadeIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Live Monitoring',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pantau hewan kesayanganmu secara real-time',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ─── Content Area ───
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primaryPurple,
                        ),
                      ),
                    )
                  : !_hasActiveBoarding
                  ? _buildEducationalView(cardBgColor, textPrim, textSec)
                  : _buildActiveMonitoringView(
                      isDark,
                      cardBgColor,
                      textPrim,
                      textSec,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // EDUCATIONAL VIEW (No active boarding)
  // ══════════════════════════════════════════════
  Widget _buildEducationalView(Color cardColor, Color textPrim, Color textSec) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RefreshIndicator(
      onRefresh: _fetchMonitoringData,
      color: AppColors.primaryPurple,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: Container(
          constraints: BoxConstraints(
            minHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          alignment: Alignment.center,
          child: AnimatedFadeIn(
            delay: const Duration(milliseconds: 100),
            child: Container(
              padding: const EdgeInsets.all(28.0),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(28),
                boxShadow: isDark ? [] : AppColors.elevatedShadow,
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPurple.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.videocam_rounded,
                        size: 48,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'CCTV Monitoring Kandang',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: textPrim,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Fitur ini dirancang khusus agar Anda dapat memantau kondisi hewan kesayangan secara langsung (LIVE) selama mereka dititipkan di klinik kami.',
                    style: TextStyle(fontSize: 14, color: textSec, height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryUltraLight.withValues(
                        alpha: isDark ? 0.05 : 0.6,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 20,
                          color: isDark
                              ? Colors.white70
                              : AppColors.primaryPurple,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kamera kandang akan otomatis terbuka setelah Anda memesan penitipan aktif.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.primaryPurple,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: CustomButton(
                      onPressed: _bookPenitipan,
                      child: const Text('Pesan Penitipan Sekarang'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // ACTIVE MONITORING VIEW (Multi-Pet)
  // ══════════════════════════════════════════════
  Widget _buildActiveMonitoringView(
    bool isDark,
    Color cardBgColor,
    Color textPrim,
    Color textSec,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cameraHeight = (screenWidth - 72) * 9 / 16;

    return RefreshIndicator(
      onRefresh: _fetchMonitoringData,
      color: AppColors.primaryPurple,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(left: 20, right: 20, bottom: 100),
        child: Column(
          children: [
            // ─── Single Unified Monitoring Card ───
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBgColor,
                borderRadius: BorderRadius.circular(24),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: AppColors.primaryPurple.withValues(
                            alpha: 0.06,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.transparent,
                  width: 1.2,
                ),
              ),
              child: Column(
                children: [
                  // ─── Pet Selector (only if >1 pet) ───
                  if (_activeBoardings.length > 1) ...[
                    _buildPetSelector(isDark, cardBgColor, textPrim, textSec),
                    const SizedBox(height: 16),
                  ],

                  // ─── Latest Photo Container ───
                  FadeTransition(
                    opacity: _switchFadeAnimation,
                    child: _isSwitchingPet
                        ? SizedBox(
                            height: cameraHeight,
                            child: _buildSwitchingOverlay(),
                          )
                        : _buildLatestPhotoView(isDark, cameraHeight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Life Update Section (sesuai Sequence Diagram Penitipan) ──
            // Flow: captureimage() → kirimcapturedimage(img, timestamp)
            //       → simpanlifeupdate(id, img, timestamp) → tampilkanlifeupdate(id, foto)
            FadeTransition(
              opacity: _switchFadeAnimation,
              child: _buildLifeUpdateSection(
                isDark,
                cardBgColor,
                textPrim,
                textSec,
              ),
            ),
            const SizedBox(height: 12),

            // ── Active Pet Info Card ──
            FadeTransition(
              opacity: _switchFadeAnimation,
              child: _buildActivePetCard(
                isDark,
                cardBgColor,
                textPrim,
                textSec,
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ─── Premium Horizontal Pet Selector ───
  Widget _buildPetSelector(
    bool isDark,
    Color cardBgColor,
    Color textPrim,
    Color textSec,
  ) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : AppColors.backgroundLight.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            child: Row(
              children: [
                Icon(Icons.swap_horiz_rounded, size: 16, color: textSec),
                const SizedBox(width: 6),
                Text(
                  'Pilih Anabul yang Dipantau',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textSec,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              itemCount: _activeBoardings.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final boarding = _activeBoardings[index];
                final booking =
                    (boarding['booking'] as Map<String, dynamic>?) ?? {};
                final pet = (booking['pet'] as Map<String, dynamic>?) ?? {};
                final petName = pet['name'] ?? 'Pet ${index + 1}';
                final isSelected = index == _selectedPetIndex;

                return GestureDetector(
                  onTap: () => _switchPet(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : (isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : Colors.white),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryPurple
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : AppColors.primaryPurple.withValues(
                                      alpha: 0.15,
                                    )),
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.primaryPurple.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : [],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.pets_rounded,
                          size: 18,
                          color: isSelected
                              ? Colors.white
                              : AppColors.primaryPurple,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          petName,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white70 : textPrim),
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.softGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Switching Overlay (Buffering Animation) ───
  Widget _buildSwitchingOverlay() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 1,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: _pulseAnimation,
              child: Icon(
                Icons.linked_camera_rounded,
                size: 56,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Berpindah ke kamera kandang lain...',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 140,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primaryLight,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Latest Photo Box ───
  Widget _buildLatestPhotoView(bool isDark, double height) {
    final pet = _currentBooking['pet'];
    final breed = pet is Map<String, dynamic> ? (pet['breed'] ?? '') : '';
    final name = pet is Map<String, dynamic>
        ? (pet['name'] ?? 'Anabul')
        : 'Anabul';

    final isDog =
        breed.toLowerCase().contains('retriever') ||
        breed.toLowerCase().contains('poodle') ||
        breed.toLowerCase().contains('bulldog') ||
        breed.toLowerCase().contains('anjing') ||
        name.toLowerCase().contains('rocky');

    final previewIndex =
        _previewedUpdateIndex ??
        (_lifeUpdates.isNotEmpty ? _lifeUpdates.length - 1 : null);
    final hasPreview = previewIndex != null;
    final isViewingHistory =
        _previewedUpdateIndex != null &&
        _previewedUpdateIndex != _lifeUpdates.length - 1;

    String imageUrl = '';
    String timeStr = '--:--';

    if (hasPreview && _lifeUpdates.isNotEmpty) {
      final update = _lifeUpdates[previewIndex];
      imageUrl = (isDog ? update['dog_image'] : update['cat_image']) ?? '';
      final timestamp = DateTime.tryParse(update['timestamp'] ?? '');
      if (timestamp != null) {
        timeStr =
            '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
      }
    } else {
      imageUrl = isDog
          ? 'https://images.unsplash.com/photo-1543466835-00a7907e9de1?w=600&auto=format&fit=crop'
          : 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=600&auto=format&fit=crop';
    }

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E30) : Colors.grey[100],
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.divider,
          width: 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // 1. Image background
            imageUrl.startsWith('assets/')
                ? Image.asset(
                    imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Icon(
                          Icons.broken_image_rounded,
                          size: 48,
                          color: isDark ? Colors.white24 : Colors.black26,
                        ),
                      );
                    },
                  )
                : Image.network(
                    imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primaryPurple,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Icon(
                          Icons.broken_image_rounded,
                          size: 48,
                          color: isDark ? Colors.white24 : Colors.black26,
                        ),
                      );
                    },
                  ),

            // 2. Gradient overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                  ),
                ),
              ),
            ),

            // 3. Info Badge (Auto Capture Status)
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isViewingHistory
                      ? Colors.amber[800]
                      : AppColors.primaryPurple,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color:
                          (isViewingHistory
                                  ? Colors.amber[800]!
                                  : AppColors.primaryPurple)
                              .withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isViewingHistory
                          ? Icons.history_rounded
                          : Icons.photo_camera_rounded,
                      size: 11,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isViewingHistory ? 'FOTO RIWAYAT' : 'CCTV AUTO-CAPTURE',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 9,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Camera ID / Cage Name
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Kandang $name',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            // 5. Time update description at the bottom
            Positioned(
              bottom: 14,
              left: 14,
              right: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Diambil hari ini pukul $timeStr WIB',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (isViewingHistory)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _previewedUpdateIndex = null;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryPurple,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryPurple.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.history_toggle_off_rounded,
                              size: 11,
                              color: Colors.white,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'LIHAT TERBARU',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 9,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Setiap 1 Jam',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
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

  // ─── Active Pet Info Card ───
  Widget _buildActivePetCard(
    bool isDark,
    Color cardBgColor,
    Color textPrim,
    Color textSec,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(18),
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
              color: AppColors.primaryUltraLight.withValues(
                alpha: isDark ? 0.08 : 1.0,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Icon(
                Icons.pets_rounded,
                size: 24,
                color: AppColors.primaryPurple,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_petName${_petBreed.isNotEmpty ? ' — $_petBreed' : ''}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: textPrim,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$_serviceName Aktif',
                  style: TextStyle(fontSize: 12, color: textSec),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'AKTIF',
              style: TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
