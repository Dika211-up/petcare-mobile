import 'package:petcare_mobile_app/shared/load_error.dart';
import 'package:petcare_mobile_app/shared/app_motion.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/app_utils.dart';
import 'package:petcare_mobile_app/customer/konsultasi/chat_screen.dart';
import 'package:petcare_mobile_app/customer/layanan/form_booking.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';

class KonsultasiOnlineScreen extends StatefulWidget {
  const KonsultasiOnlineScreen({super.key});

  @override
  State<KonsultasiOnlineScreen> createState() => _KonsultasiOnlineScreenState();
}

class _KonsultasiOnlineScreenState extends State<KonsultasiOnlineScreen> {
  int _selectedTab = 0; // 0 = Online, 1 = Offline
  bool? _tabVisible;
  bool _fetchingOnline = false, _fetchingOffline = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_tabVisible == false && visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _fetchActiveSession();
          _fetchOfflineBooking();
        }
      });
    }
    _tabVisible = visible;
  }

  bool _isLoadingSessions = true;
  bool _hasActiveSession = false;
  List<Map<String, dynamic>> _activeSessions = [];
  String? _errorMessage;

  bool _isLoadingOffline = true;
  List<dynamic> _activeOfflineBookings = [];
  String? _offlineErrorMessage;

  static String get _baseUrl => KonfigurasiApi.baseUrl;

  Future<void> _fetchActiveSession() async {
    if (!mounted || _fetchingOnline) return;
    _fetchingOnline = true;
    setState(() {
      _isLoadingSessions = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        if (mounted) {
          setState(() {
            _isLoadingSessions = false;
            _hasActiveSession = false;
            _activeSessions = [];
          });
        }
        return;
      }

      final response = await http
          .get(
            Uri.parse('$_baseUrl/konsultasi'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] != true || data['data'] is! List) {
          throw const FormatException('Invalid response');
        }
        if (data['success'] == true && data['data'] is List) {
          final List<dynamic> list = data['data'];
          final activeList = list
              .where((session) => session['status_queue'] != 'Selesai')
              .toList();

          if (mounted) {
            setState(() {
              _activeSessions = activeList
                  .map<Map<String, dynamic>>((s) => s as Map<String, dynamic>)
                  .toList();
              _hasActiveSession = _activeSessions.isNotEmpty;
              _isLoadingSessions = false;
            });
          }
          return;
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'Gagal mengambil data dari server.';
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching active session: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal terhubung ke server.';
        });
      }
    } finally {
      _fetchingOnline = false;
      if (mounted) {
        setState(() {
          _isLoadingSessions = false;
        });
      }
    }
  }

  void _showScheduledInfoDialog(
    BuildContext context,
    String doctorName,
    String bookingDateStr,
    String? bookingTimeStr,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Text('📅 ', style: TextStyle(fontSize: 20)),
            Text(
              'Konsultasi Terjadwal',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          'Sesi chat Anda bersama $doctorName dijadwalkan pada tanggal ${_formatBookingDate(bookingDateStr)} pukul ${bookingTimeStr ?? '09:00'} WIB.\n\nSesi chat akan otomatis aktif pada jadwal tersebut.',
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tutup',
              style: TextStyle(
                color: AppColors.primaryPurple,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchActiveSession();
    _fetchOfflineBooking();
  }

  Map<String, String> _parseNotes(String? notes) {
    final result = {
      'doctorName': 'drh. Sudrajat',
      'doctorEmoji': '👨‍⚕️',
      'specialist': 'Spesialis Anjing',
      'complaint': '',
    };
    if (notes == null) return result;

    if (notes.contains('|')) {
      final parts = notes.split('|');
      for (var part in parts) {
        final kv = part.split(':');
        if (kv.length >= 2) {
          final key = kv[0].trim().toLowerCase();
          final val = kv.sublist(1).join(':').trim();
          if (key.contains('dokter')) {
            result['doctorName'] = val;
          } else if (key.contains('emoji')) {
            result['doctorEmoji'] = val;
          } else if (key.contains('specialist') || key.contains('spesialis')) {
            result['specialist'] = val;
          } else if (key.contains('keluhan')) {
            result['complaint'] = val;
          }
        }
      }
    } else {
      result['complaint'] = notes;
    }
    return result;
  }

  // Delegate ke helper app_utils.dart
  String _formatBookingDate(String? dateStr) => formatTanggalId(dateStr ?? '');

  Future<void> _fetchOfflineBooking() async {
    if (!mounted || _fetchingOffline) return;
    _fetchingOffline = true;
    setState(() {
      _isLoadingOffline = true;
      _offlineErrorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        if (mounted) {
          setState(() {
            _isLoadingOffline = false;
            _activeOfflineBookings = [];
          });
        }
        return;
      }

      final response = await http
          .get(
            Uri.parse('$_baseUrl/bookings/my'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] != true || data['data'] is! List) {
          throw const FormatException('Invalid response');
        }
        if (data['success'] == true && data['data'] is List) {
          final List<dynamic> list = data['data'];

          final offlineBookings = list.where((b) {
            final service = b['service'] ?? {};
            final sId = service['id'];
            final status = b['status'] ?? '';
            final isOfflineConsult =
                (sId == 9 ||
                service['category'] == 'kesehatan' ||
                service['title'] == 'Konsultasi Offline');
            final isActive = (status != 'Selesai' && status != 'Dibatalkan');
            return isOfflineConsult && isActive;
          }).toList();

          if (mounted) {
            setState(() {
              _activeOfflineBookings = offlineBookings;
              _isLoadingOffline = false;
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _offlineErrorMessage = 'Gagal mengambil data dari server.';
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching offline bookings: $e');
      if (mounted) {
        setState(() {
          _offlineErrorMessage = 'Gagal terhubung ke server.';
        });
      }
    } finally {
      _fetchingOffline = false;
      if (mounted) {
        setState(() {
          _isLoadingOffline = false;
        });
      }
    }
  }

  void _showOfflineInvoice(
    BuildContext context,
    Map<String, dynamic> booking,
    Map<String, String> parsedNotes,
  ) {
    final pet = booking['pet'] ?? {};
    final service = booking['service'] ?? {};
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final totalPrice =
        double.tryParse(booking['total_price']?.toString() ?? '0') ?? 0;
    final breakdown = booking['price_breakdown'] as Map<String, dynamic>?;
    final servicePrice =
        double.tryParse(breakdown?['service_total']?.toString() ?? '') ??
        totalPrice;
    final actualDriverFee =
        double.tryParse(breakdown?['delivery_fee']?.toString() ?? '') ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1A1A2E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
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
              Text(
                'Resi Pemesanan',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'BK-${booking['id']}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF24243C)
                      : AppColors.backgroundLight.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : AppColors.divider,
                  ),
                ),
                child: Column(
                  children: [
                    _buildInvoiceRow(
                      'Layanan',
                      service['title'] ?? 'Konsultasi Offline',
                      isBold: true,
                      isDark: isDark,
                    ),
                    const Divider(height: 20, color: AppColors.divider),
                    _buildInvoiceRow(
                      'Hewan',
                      pet['name'] ?? 'Anabul',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildInvoiceRow(
                      'Dokter',
                      parsedNotes['doctorName'] ?? 'Dokter',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildInvoiceRow(
                      'Spesialis',
                      parsedNotes['specialist'] ?? 'Spesialis',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildInvoiceRow(
                      'Tanggal',
                      _formatBookingDate(booking['booking_date']),
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildInvoiceRow(
                      'Jam',
                      '${booking['booking_time'] ?? '09:00'} WIB',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildInvoiceRow(
                      'Metode Bayar',
                      booking['payment_method'] ?? 'GoPay',
                      isDark: isDark,
                    ),
                    const Divider(height: 20, color: AppColors.divider),
                    _buildInvoiceRow(
                      'Biaya Layanan',
                      'Rp ${_formatRupiah(servicePrice)}',
                      isDark: isDark,
                    ),
                    if (actualDriverFee > 0) ...[
                      const SizedBox(height: 8),
                      _buildInvoiceRow(
                        'Biaya Antar Jemput',
                        'Rp ${_formatRupiah(actualDriverFee)}',
                        isDark: isDark,
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Divider(height: 20, color: AppColors.divider),
                    _buildInvoiceRow(
                      'Total Pembayaran',
                      'Rp ${_formatRupiah(totalPrice)}',
                      isBold: true,
                      color: AppColors.primaryPurple,
                      fontSize: 15,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInvoiceRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
    double fontSize = 13,
    required bool isDark,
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
            color: color ?? (isDark ? Colors.white : AppColors.textPrimary),
          ),
        ),
      ],
    );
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                      'Konsultasi',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: textPrim,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Konsultasi dengan dokter hewan berpengalaman',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: textSec),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ─── Tab Toggle ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AnimatedFadeIn(
                delay: const Duration(milliseconds: 100),
                child: Container(
                  padding: const EdgeInsets.all(4),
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
                  child: Row(
                    children: [
                      _buildTabButton(
                        Icons.chat_bubble_outline_rounded,
                        'Online',
                        0,
                      ),
                      _buildTabButton(
                        Icons.local_hospital_rounded,
                        'Offline',
                        1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ─── Content ───
            if (_selectedTab == 0 &&
                _errorMessage != null &&
                _activeSessions.isNotEmpty)
              LoadError(
                message: _errorMessage!,
                onRetry: _fetchingOnline ? null : _fetchActiveSession,
              ),
            if (_selectedTab == 1 &&
                _offlineErrorMessage != null &&
                _activeOfflineBookings.isNotEmpty)
              LoadError(
                message: _offlineErrorMessage!,
                onRetry: _fetchingOffline ? null : _fetchOfflineBooking,
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: AppMotion.duration(context),
                child: _selectedTab == 0
                    ? _buildOnlineTab()
                    : _buildOfflineTab(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(IconData icon, String label, int index) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isActive = _selectedTab == index;

    final activeBg = isDark
        ? const Color(0xFF24243C)
        : AppColors.primaryPurple.withValues(alpha: 0.1);
    final activeBorder = isDark
        ? Colors.white.withValues(alpha: 0.15)
        : AppColors.primaryPurple.withValues(alpha: 0.2);
    final activeText = isDark
        ? AppColors.primaryLight
        : AppColors.primaryPurple;
    final inactiveText = isDark ? Colors.white38 : AppColors.textSecondary;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: AppMotion.duration(context),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? activeBorder : Colors.transparent,
              width: 1.0,
            ),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isActive ? activeText : inactiveText,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: isActive ? activeText : inactiveText,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOnlineTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    if (_isLoadingSessions && _activeSessions.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryPurple),
        ),
      );
    }

    if (_errorMessage != null && _activeSessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: TextStyle(color: textSec, fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchActiveSession,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_hasActiveSession && _activeSessions.isNotEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchActiveSession,
        color: AppColors.primaryPurple,
        child: ListView.separated(
          padding: const EdgeInsets.only(
            left: 20,
            right: 20,
            top: 10,
            bottom: 100,
          ),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _activeSessions.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final session = _activeSessions[index];
            final doctor = session['doctor'];
            final doctorUser = doctor != null ? doctor['user'] : null;
            final String doctorName = doctorUser?['name'] ?? 'Dokter';
            final String doctorEmoji =
                doctor?['emoji'] ?? '\u{1F468}\u200D\u2695\uFE0F';
            final String specialist =
                doctor?['specialist'] ?? 'Spesialis Hewan';
            final statusQueue = session['status_queue'] ?? 'Antrean ke-1';

            final booking = session['booking'];
            final String? bookingDateStr = booking != null
                ? booking['booking_date']
                : null;
            final String? bookingTimeStr = booking != null
                ? booking['booking_time']
                : null;

            bool isFutureSession = false;
            if (bookingDateStr != null) {
              try {
                final bookingDate = DateTime.parse(bookingDateStr);
                final now = DateTime.now();
                final todayDate = DateTime(now.year, now.month, now.day);
                final appointmentDate = DateTime(
                  bookingDate.year,
                  bookingDate.month,
                  bookingDate.day,
                );
                if (appointmentDate.isAfter(todayDate)) {
                  isFutureSession = true;
                }
              } catch (_) {}
            }

            final bool isQueue = statusQueue.startsWith('Antrean ke-');
            final bool waitingDiagnosis = statusQueue == 'Menunggu Diagnosa';
            final Color statusColor = isFutureSession
                ? AppColors.orangeAccent
                : (isQueue ? AppColors.orangeAccent : AppColors.success);
            final String statusLabel = isFutureSession
                ? 'Konsultasi Terjadwal'
                : (isQueue
                      ? 'Dalam Antrean'
                      : waitingDiagnosis
                      ? 'Menunggu Diagnosa'
                      : 'Sesi Aktif');
            final String statusDesc = isFutureSession
                ? 'Sesi chat akan aktif sesuai jadwal.'
                : (isQueue
                      ? 'Menunggu dokter membuka sesi konsultasi.'
                      : waitingDiagnosis
                      ? 'Waktu chat selesai. Menunggu hasil medis dokter.'
                      : 'Dokter Terhubung! Silakan mulai obrolan Anda.');

            return AnimatedFadeIn(
              child: GestureDetector(
                onTap: () {
                  if (isFutureSession) {
                    _showScheduledInfoDialog(
                      context,
                      doctorName,
                      bookingDateStr!,
                      bookingTimeStr,
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          konsultasiId: session['id'],
                          doctorName: doctorName,
                          doctorEmoji: doctorEmoji,
                          specialist: specialist,
                          showBackButton: true,
                        ),
                      ),
                    ).then((_) => _fetchActiveSession());
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF24243C) : AppColors.cardBg,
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
                          ? Colors.white.withValues(alpha: 0.06)
                          : AppColors.divider,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  statusLabel,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: isDark
                                ? Colors.white30
                                : AppColors.textMuted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Doctor Info
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.person_rounded,
                                size: 24,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doctorName,
                                  style: TextStyle(
                                    color: textPrim,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  specialist,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Colors.white10, height: 1),
                      const SizedBox(height: 16),

                      // Queue Info
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                isFutureSession
                                    ? Icons.calendar_month_rounded
                                    : (isQueue
                                          ? Icons.hourglass_empty_rounded
                                          : Icons.chat_bubble_rounded),
                                size: 16,
                                color: statusColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isFutureSession
                                      ? 'Informasi Jadwal'
                                      : (isQueue
                                            ? 'Informasi Antrean'
                                            : 'Obrolan Aktif'),
                                  style: TextStyle(
                                    color: textPrim,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isFutureSession
                                      ? 'Jadwal: ${_formatBookingDate(bookingDateStr)} — ${bookingTimeStr ?? "09:00"} WIB'
                                      : statusDesc,
                                  style: TextStyle(
                                    color: textSec,
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Action Button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () {
                            if (isFutureSession) {
                              _showScheduledInfoDialog(
                                context,
                                doctorName,
                                bookingDateStr!,
                                bookingTimeStr,
                              );
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    konsultasiId: session['id'],
                                    doctorName: doctorName,
                                    doctorEmoji: doctorEmoji,
                                    specialist: specialist,
                                    showBackButton: true,
                                  ),
                                ),
                              ).then((_) => _fetchActiveSession());
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isFutureSession
                                ? (isDark
                                      ? const Color(0xFF2E2E4A)
                                      : Colors.grey.shade200)
                                : AppColors.primaryPurple,
                            foregroundColor: isFutureSession
                                ? (isDark
                                      ? Colors.white38
                                      : Colors.grey.shade600)
                                : Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 0,
                            ),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isFutureSession) ...[
                                const Icon(Icons.lock_clock_rounded, size: 16),
                                const SizedBox(width: 8),
                              ],
                              Text(
                                isFutureSession
                                    ? 'Belum Dimulai'
                                    : 'Masuk ke Ruang Chat',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              if (!isFutureSession) ...[
                                const SizedBox(width: 8),
                                const Icon(Icons.forum_rounded, size: 18),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    // Empty state: "belum ada jadwal konsultasi"
    return RefreshIndicator(
      onRefresh: _fetchActiveSession,
      color: AppColors.primaryPurple,
      child: ListView(
        padding: const EdgeInsets.only(
          left: 24,
          right: 24,
          top: 40,
          bottom: 100,
        ),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 40),
          Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF24243C) : AppColors.cardBg,
                borderRadius: BorderRadius.circular(28),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: AppColors.primaryPurple.withValues(
                            alpha: 0.06,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : AppColors.divider,
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.primaryPurple.withValues(alpha: 0.15)
                          : AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 32,
                        color: isDark
                            ? AppColors.primaryLight
                            : AppColors.primaryPurple,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Belum ada jadwal konsultasi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textPrim,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Anda tidak memiliki sesi konsultasi online yang sedang berlangsung saat ini.',
                    style: TextStyle(fontSize: 13, color: textSec, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FormBookingScreen(
                              serviceTitle: 'Konsultasi Dokter',
                              serviceCategory: 'konsultasi_online',
                            ),
                          ),
                        ).then((_) => _fetchActiveSession());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Konsultasi Sekarang',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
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
    );
  }

  Widget _buildOfflineTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    if (_isLoadingOffline && _activeOfflineBookings.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryPurple),
        ),
      );
    }

    if (_offlineErrorMessage != null && _activeOfflineBookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              _offlineErrorMessage!,
              style: TextStyle(color: textSec, fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchOfflineBooking,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_activeOfflineBookings.isNotEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchOfflineBooking,
        color: AppColors.primaryPurple,
        child: ListView.separated(
          padding: const EdgeInsets.only(
            left: 20,
            right: 20,
            top: 10,
            bottom: 100,
          ),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _activeOfflineBookings.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final booking = _activeOfflineBookings[index];
            final notes = booking['notes'] as String?;
            final parsed = _parseNotes(notes);

            final doctorName = parsed['doctorName'] ?? 'drh. Sudrajat';
            final doctorEmoji = parsed['doctorEmoji'] ?? '👨‍⚕️';
            final specialist = parsed['specialist'] ?? 'Spesialis Anjing';

            final dateStr = _formatBookingDate(booking['booking_date']);
            final timeStr = booking['booking_time'] ?? '09:00';
            final status = booking['status'] ?? 'Menunggu';

            final Color statusColor =
                (status == 'Dikonfirmasi' || status == 'Selesai')
                ? AppColors.success
                : (status == 'Dibatalkan'
                      ? AppColors.error
                      : AppColors.orangeAccent);

            return AnimatedFadeIn(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF24243C) : AppColors.cardBg,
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
                        ? Colors.white.withValues(alpha: 0.06)
                        : AppColors.divider,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                status,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Doctor Info
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              doctorEmoji,
                              style: const TextStyle(fontSize: 26),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doctorName,
                                style: TextStyle(
                                  color: textPrim,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                specialist,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white10, height: 1),
                    const SizedBox(height: 16),

                    // Appointment Info
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primaryPurple.withValues(
                              alpha: 0.1,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.calendar_month_rounded,
                              size: 16,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Jadwal Konsultasi',
                                style: TextStyle(
                                  color: textPrim,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$dateStr • $timeStr WIB',
                                style: TextStyle(color: textSec, fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Action Button (Detail Pemesanan)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          _showOfflineInvoice(context, booking, parsed);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryPurple,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 0,
                          ),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Lihat Detail Booking',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.receipt_long_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    // Empty state: "belum ada jadwal konsultasi"
    return RefreshIndicator(
      onRefresh: _fetchOfflineBooking,
      color: AppColors.primaryPurple,
      child: ListView(
        padding: const EdgeInsets.only(
          left: 24,
          right: 24,
          top: 40,
          bottom: 100,
        ),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 40),
          Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF24243C) : AppColors.cardBg,
                borderRadius: BorderRadius.circular(28),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: AppColors.primaryPurple.withValues(
                            alpha: 0.06,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : AppColors.divider,
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.primaryPurple.withValues(alpha: 0.15)
                          : AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.local_hospital_rounded,
                        size: 32,
                        color: isDark
                            ? AppColors.primaryLight
                            : AppColors.primaryPurple,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Belum ada jadwal konsultasi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textPrim,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Anda tidak memiliki sesi konsultasi offline yang sedang berlangsung saat ini.',
                    style: TextStyle(fontSize: 13, color: textSec, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FormBookingScreen(
                              serviceTitle: 'Konsultasi Offline',
                              serviceCategory: 'konsultasi',
                            ),
                          ),
                        ).then((_) => _fetchOfflineBooking());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Konsultasi Sekarang',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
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
    );
  }
}
