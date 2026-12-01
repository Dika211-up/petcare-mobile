import 'package:petcare_mobile_app/shared/app_motion.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';
import 'package:petcare_mobile_app/customer/konsultasi/chat_screen.dart';
import 'package:petcare_mobile_app/customer/profil/manage_pets_screen.dart';
import 'package:petcare_mobile_app/customer/layanan/driver_tracking_screen.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';
import 'package:petcare_mobile_app/main_navigation.dart';

class FormBookingScreen extends StatefulWidget {
  final String serviceTitle;

  /// Service category: 'grooming', 'penitipan', 'antar_jemput', 'konsultasi_online', 'konsultasi'
  final String serviceCategory;
  final String? doctorName;
  final String? doctorEmoji;
  final String? doctorSpecialist;
  final int? doctorId;

  const FormBookingScreen({
    super.key,
    required this.serviceTitle,
    this.serviceCategory = 'other',
    this.doctorName,
    this.doctorEmoji,
    this.doctorSpecialist,
    this.doctorId,
  });

  @override
  State<FormBookingScreen> createState() => _FormBookingScreenState();
}

class _FormBookingScreenState extends State<FormBookingScreen> {
  List<Map<String, dynamic>> _services = [];
  Map<String, dynamic> _fees = {};
  Map<String, dynamic>? _price;
  bool _loadingCatalog = true;
  bool _quoting = false;
  String? _catalogError;
  int _currentStep = 0;
  DateTime _selectedDay = DateTime.now();
  int _selectedTimeIndex = -1;
  int _selectedPetIndex = 0;
  int _selectedDoctorIndex = -1;
  bool _simulateDriver = false;
  bool _isPaying = false;
  bool _isVerifying = false;
  String _selectedPaymentMethod = 'GoPay';
  String? _paymentTransactionId;

  List<Map<String, dynamic>> _doctors = [];
  bool _isLoadingDoctors = true;

  int _boardingDays = 1;

  List<dynamic> _pets = [];
  bool _isLoadingPets = true;
  int? _createdKonsultasiId;
  int? _createdBookingId;
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _specialNeedsController = TextEditingController();
  int _foodOption = 0; // 0 = Bawa Sendiri, 1 = Dari Pet Care
  int _consultationType = 0; // 0 = Online, 1 = Offline

  // ── Pickup address state ──
  String _pickupAddress = 'Jl. Tebet Raya No. 42, Jakarta Selatan';
  final TextEditingController _addressController = TextEditingController(
    text: 'Jl. Tebet Raya No. 42, Jakarta Selatan',
  );

  static const List<Map<String, String>> _quickAreas = [
    {'label': 'Tebet', 'address': 'Jl. Tebet Raya No. 42, Jakarta Selatan'},
    {'label': 'Kemang', 'address': 'Jl. Kemang Raya No. 18, Jakarta Selatan'},
    {
      'label': 'Kuningan',
      'address': 'Jl. HR Rasuna Said, Kuningan, Jakarta Selatan',
    },
    {
      'label': 'Menteng',
      'address': 'Jl. Cendana No. 7, Menteng, Jakarta Pusat',
    },
  ];

  static String get _baseUrl => KonfigurasiApi.baseUrl;

  Future<void> _fetchUserPets() async {
    if (!mounted) return;
    setState(() => _isLoadingPets = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        if (mounted) setState(() => _isLoadingPets = false);
        return;
      }

      final response = await http
          .get(
            Uri.parse('$_baseUrl/pets'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          final List<dynamic> list = data['data'];
          if (mounted) {
            setState(() {
              _pets = list.map((item) {
                return {
                  'id': item['id'],
                  'name': item['name'] ?? 'Hewan',
                  'emoji': item['emoji'] ?? '🐱',
                  'type': item['breed'] ?? 'Campuran',
                };
              }).toList();
              if (_selectedPetIndex >= _pets.length) {
                _selectedPetIndex = 0;
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching pets: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingPets = false);
      }
    }
  }

  Future<void> _fetchDoctors() async {
    if (!mounted) return;
    setState(() => _isLoadingDoctors = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        if (mounted) setState(() => _isLoadingDoctors = false);
        return;
      }

      final response = await http
          .get(
            Uri.parse('$_baseUrl/doctors'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          final List<dynamic> list = data['data'];
          if (mounted) {
            setState(() {
              _doctors = list.map((item) {
                return {
                  'id': item['id'],
                  'name': item['name'] ?? 'Dokter',
                  'specialist': item['specialist'] ?? 'Spesialis Hewan',
                  'emoji': item['emoji'] ?? '👨‍⚕️',
                  'rating': 4.8,
                  'online': item['is_online'] ?? true,
                  'experience': '5+ tahun',
                };
              }).toList();

              // Auto-select doctor for Consultation
              if (widget.doctorId != null) {
                _selectedDoctorIndex = _doctors.indexWhere(
                  (doc) => doc['id'] == widget.doctorId,
                );
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching doctors: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingDoctors = false);
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _specialNeedsController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchUserPets();
    _fetchCatalog();

    if (widget.serviceCategory == 'konsultasi_online' ||
        widget.serviceCategory == 'konsultasi') {
      _fetchDoctors();
    } else {
      _isLoadingDoctors = false;
    }

    // Auto-select doctor for Consultation
    if (widget.serviceCategory == 'konsultasi_online' ||
        widget.serviceCategory == 'konsultasi') {
      _consultationType = widget.serviceCategory == 'konsultasi' ? 1 : 0;
    }
  }

  // ── Grooming Sub-types ──
  int _selectedGroomingType = -1;
  List<Map<String, dynamic>> get _groomingTypes => _services
      .where((service) => service['category'] == 'grooming')
      .map(
        (service) => {
          ...service,
          'name': service['title'],
          'icon': Icons.shower_rounded,
        },
      )
      .toList();

  // ── Penitipan Delivery Option ──
  int _deliveryOption = -1; // 0 = Dijemput Via Gojek, 1 = Antar Sendiri
  List<Map<String, dynamic>> get _deliveryOptions => [
    {
      'name': 'Dijemput Via Gojek',
      'icon': Icons.motorcycle_rounded,
      'desc': 'Driver Gojek menjemput hewan Anda',
      'price': '+ ${_formatCurrency((_fees['delivery'] as num).toDouble())}',
    },
    {
      'name': 'Antar Sendiri',
      'icon': Icons.directions_car_rounded,
      'desc': 'Anda mengantar hewan ke klinik',
      'price': 'Gratis',
    },
  ];

  final List<String> _timeSlots = [
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
  ];

  bool get _isGrooming => widget.serviceCategory == 'grooming';
  bool get _isPenitipan => widget.serviceCategory == 'penitipan';
  bool get _isKonsultasi =>
      widget.serviceCategory == 'konsultasi_online' ||
      widget.serviceCategory == 'konsultasi';
  bool get _hasGojek =>
      (_isPenitipan && _deliveryOption == 0) || _simulateDriver;

  String _formatCurrency(double value) {
    final intVal = value.toInt();
    final str = intVal.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i > 0) buffer.write('.');
    }
    return 'Rp ${buffer.toString().split('').reversed.join('')}';
  }

  Map<String, dynamic>? get _selectedService {
    if (_isGrooming) {
      return _selectedGroomingType < 0
          ? null
          : _groomingTypes[_selectedGroomingType];
    }
    final category = _isKonsultasi
        ? (_consultationType == 0 ? 'konsultasi' : 'kesehatan')
        : widget.serviceCategory;
    final matches = _services
        .where((service) => service['category'] == category)
        .toList();
    if (matches.isEmpty) return null;
    return matches.firstWhere(
      (service) => service['title'] == widget.serviceTitle,
      orElse: () => matches.first,
    );
  }

  double _priceValue(String key) => double.parse(_price![key].toString());
  double get _baseServicePrice => _priceValue('service_total');
  double get _deliveryFee => _priceValue('delivery_fee');
  double get _foodFee => _priceValue('food_fee');
  double get _totalPrice => _priceValue('total_price');
  double get _catalogPrice =>
      double.tryParse(_selectedService?['price'].toString() ?? '') ?? 0;

  Future<void> _fetchCatalog() async {
    setState(() {
      _loadingCatalog = true;
      _catalogError = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) throw StateError('Login diperlukan');
      final response = await http
          .get(
            Uri.parse('$_baseUrl/home'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw StateError('Katalog tidak tersedia');
      }
      final data = jsonDecode(response.body)['data'];
      final services = List<Map<String, dynamic>>.from(data['services']);
      final fees = Map<String, dynamic>.from(data['booking_fees']);
      if (services.isEmpty ||
          fees['delivery'] is! num ||
          fees['food_per_day'] is! num) {
        throw StateError('Harga tidak tersedia');
      }
      if (!mounted) return;
      setState(() {
        _services = services;
        _fees = fees;
        _selectedGroomingType = _groomingTypes.indexWhere(
          (service) => service['name'] == widget.serviceTitle,
        );
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _catalogError =
              'Harga layanan belum dapat dimuat. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingCatalog = false);
    }
  }

  Future<bool> _fetchQuote() async {
    if (_quoting) return false;
    setState(() => _quoting = true);
    try {
      if (_selectedService == null) throw StateError('Layanan tidak tersedia');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) throw StateError('Login diperlukan');
      final response = await http
          .post(
            Uri.parse('$_baseUrl/bookings/quote'),
            headers: KonfigurasiApi.authHeaders(token),
            body: jsonEncode({
              'service_id': _selectedService!['id'],
              'duration_days': _isPenitipan ? _boardingDays : 1,
              'delivery_option': _hasGojek ? '0' : '1',
              'notes': _bookingNotes,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) throw StateError('Harga tidak tersedia');
      final price = Map<String, dynamic>.from(
        jsonDecode(response.body)['data'],
      );
      if (!mounted) return false;
      setState(() => _price = price);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memuat rincian harga. Silakan coba lagi.'),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _quoting = false);
    }
  }

  // ══════════════════════════════════════════════════════════════
  //  PAYMENT GATEWAY FLOW (sesuai Sequence Diagram)
  //  Step: createbooking → requestpayment → instruksipembayaran
  //        → lakukanpembayaran → verifikasipembayaran → alt[Berhasil/Gagal]
  // ══════════════════════════════════════════════════════════════

  String get _bookingNotes {
    String finalNotes = 'Dipesan melalui Aplikasi Flutter Customer';
    if (_isPenitipan) {
      finalNotes =
          'Catatan Pet Care: ${_notesController.text.isNotEmpty ? _notesController.text : "-"}\n'
          'Kebutuhan Khusus: ${_specialNeedsController.text.isNotEmpty ? _specialNeedsController.text : "-"}\n'
          'Makanan: ${_foodOption == 0 ? "Bawa Sendiri" : "Dari Pet Care"}';
    } else if (_isKonsultasi && _consultationType == 1) {
      finalNotes =
          'Dokter: ${_selectedDoctorIndex >= 0 ? _doctors[_selectedDoctorIndex]['name'] : (widget.doctorName ?? 'drh. Sarah Putri')} | '
          'Emoji: ${_selectedDoctorIndex >= 0 ? _doctors[_selectedDoctorIndex]['emoji'] : (widget.doctorEmoji ?? '👩‍⚕️')} | '
          'Specialist: ${_selectedDoctorIndex >= 0 ? _doctors[_selectedDoctorIndex]['specialist'] : (widget.doctorSpecialist ?? 'Spesialis Kucing')} | '
          'Keluhan: ${_notesController.text.isNotEmpty ? _notesController.text : "-"}';
    } else if (_notesController.text.isNotEmpty) {
      finalNotes = _notesController.text;
    }

    return finalNotes;
  }

  void _pay() async {
    if (_pets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan tambahkan hewan peliharaan terlebih dahulu.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    // Prevent double-tap during payment verification
    if (_isVerifying) return;

    setState(() => _isPaying = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception(
          'Token otentikasi tidak ditemukan. Silakan login kembali.',
        );
      }

      // ── Step 2-4: createbooking(data) → simpanbooking → bookingberhasil(id) ──
      final String bookingDateStr =
          '${_selectedDay.year}-${_selectedDay.month.toString().padLeft(2, '0')}-${_selectedDay.day.toString().padLeft(2, '0')}';

      final String bookingTimeStr = _selectedTimeIndex >= 0
          ? _timeSlots[_selectedTimeIndex]
          : '09:00';

      String deliveryOpt = '1';
      if (widget.serviceCategory == 'penitipan') {
        deliveryOpt = _deliveryOption == 0 ? '0' : '1';
      } else {
        deliveryOpt = _simulateDriver ? '0' : '1';
      }

      int pId = _pets[_selectedPetIndex]['id'];

      final sId = _selectedService!['id'];

      final response = await http
          .post(
            Uri.parse('$_baseUrl/bookings'),
            headers: KonfigurasiApi.authHeaders(token),
            body: jsonEncode({
              'pet_id': pId,
              'service_id': sId,
              'booking_date': bookingDateStr,
              'booking_time': bookingTimeStr,
              'duration_days': widget.serviceCategory == 'penitipan'
                  ? _boardingDays
                  : 1,
              'delivery_option': deliveryOpt,
              'payment_method': _selectedPaymentMethod,
              'notes': _bookingNotes,
              'expected_total_price': _totalPrice,
              'doctor_id': _selectedDoctorIndex >= 0
                  ? _doctors[_selectedDoctorIndex]['id']
                  : (widget.doctorId ?? 2),
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (!mounted) return;
      setState(() => _isPaying = false);

      final data = jsonDecode(response.body);
      if (response.statusCode == 409 && data['price_breakdown'] != null) {
        setState(
          () => _price = Map<String, dynamic>.from(data['price_breakdown']),
        );
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(data['message'])));
        return;
      }

      if ((response.statusCode == 201 || response.statusCode == 200) &&
          data['success'] == true) {
        setState(
          () => _price = Map<String, dynamic>.from(
            data['data']['price_breakdown'],
          ),
        );
        if (widget.serviceCategory == 'penitipan') {
          final String userEmail = prefs.getString('user_email') ?? '';
          await prefs.setBool('is_penitipan_active_$userEmail', true);
        }
        if (data['data'] != null && data['data']['id'] != null) {
          _createdBookingId = data['data']['id'];
        }
        if (_isKonsultasi && _consultationType == 0) {
          _createdKonsultasiId = data['konsultasi_id'];
        }

        // ── Step 7-11: prosespembayaran → requestpayment → instruksipembayaran ──
        // Generate simulated transaction ID
        _paymentTransactionId = 'TRX-${DateTime.now().millisecondsSinceEpoch}';

        // Show payment instruction dialog (Step 11)
        if (mounted) {
          _showPaymentInstructionDialog();
        }
      } else {
        final errMsg = data['message'] ?? 'Gagal membuat booking di server.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $errMsg'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPaying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal terhubung ke server: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _cancelCreatedBooking() async {
    if (_createdBookingId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return;

      final response = await http
          .post(
            Uri.parse('$_baseUrl/bookings/$_createdBookingId/cancel'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        debugPrint('Booking $_createdBookingId cancelled successfully.');
      } else {
        debugPrint('Failed to cancel booking $_createdBookingId.');
      }
    } catch (e) {
      debugPrint('Error cancelling booking: $e');
    }
  }

  // ── Step 11: tampilkaninstruksipembayaran() ──
  void _showPaymentInstructionDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String vaNumber =
        '8810 ${_paymentTransactionId?.substring(_paymentTransactionId!.length - 4) ?? '0000'} ${DateTime.now().millisecond.toString().padLeft(4, '0')}';

    // Payment method specific info
    String paymentLabel;
    IconData paymentIcon;
    String paymentInstruction;
    if (_selectedPaymentMethod == 'GoPay') {
      paymentLabel = 'GoPay';
      paymentIcon = Icons.account_balance_wallet_rounded;
      paymentInstruction =
          'Buka aplikasi Gojek → GoPay → Bayar → Masukkan kode berikut:';
    } else if (_selectedPaymentMethod == 'OVO') {
      paymentLabel = 'OVO';
      paymentIcon = Icons.account_balance_wallet_rounded;
      paymentInstruction =
          'Buka aplikasi OVO → Transfer → Masukkan nomor VA berikut:';
    } else if (_selectedPaymentMethod == 'Dana') {
      paymentLabel = 'Dana';
      paymentIcon = Icons.account_balance_wallet_rounded;
      paymentInstruction =
          'Buka aplikasi Dana → Bayar → Scan atau masukkan kode:';
    } else {
      paymentLabel = 'Transfer Bank';
      paymentIcon = Icons.account_balance_rounded;
      paymentInstruction = 'Transfer ke nomor Virtual Account berikut:';
    }

    showDialog(
      context: context,
      animationStyle: AppMotion.style(context),
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: isDark ? const Color(0xFF24243C) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header icon
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryPurple.withValues(alpha: 0.15),
                      AppColors.primaryLight.withValues(alpha: 0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    paymentIcon,
                    color: AppColors.primaryPurple,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Instruksi Pembayaran',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  paymentLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryPurple,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                paymentInstruction,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white70 : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              // VA / Payment Code Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primaryPurple.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'Nomor Virtual Account',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      vaNumber,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ID Transaksi: ${_paymentTransactionId ?? "-"}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Total amount
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Pembayaran',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? Colors.white70
                            : AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      _formatCurrency(_totalPrice),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Countdown hint
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: isDark ? Colors.white54 : AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Selesaikan pembayaran dalam 15 menit',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white54 : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // ── Step 12: lakukanpembayaran() → User confirms payment ──
              SizedBox(
                width: double.infinity,
                child: CustomButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    // ── Step 13-14: verifikasipembayaran → hasilverifikasi ──
                    _simulatePaymentVerification();
                  },
                  child: const Text('Saya Sudah Bayar'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _cancelCreatedBooking();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Pembayaran dibatalkan.'),
                      backgroundColor: Colors.redAccent,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
                child: Text(
                  'Batalkan',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white54 : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step 13-14: verifikasipembayaran() → hasilverifikasi(berhasil/gagal) ──
  void _simulatePaymentVerification() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    setState(() => _isVerifying = true);

    showDialog(
      context: context,
      animationStyle: AppMotion.style(context),
      barrierDismissible: false,
      builder: (ctx) {
        // Auto-close after verification completes
        final navigator = Navigator.of(ctx);
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted && navigator.canPop()) {
            navigator.pop();
            setState(() => _isVerifying = false);
            // ── Step 15-17: alt [Berhasil] → updatestatus("Dikonfirmasi") → tampilkanbookingberhasil ──
            _showSuccessDialog();
          }
        });

        return Dialog(
          backgroundColor: isDark ? const Color(0xFF24243C) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: CircularProgressIndicator(
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primaryPurple,
                    ),
                    strokeWidth: 4,
                    backgroundColor: AppColors.primaryPurple.withValues(
                      alpha: 0.15,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Memverifikasi Pembayaran...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Menghubungi Payment Gateway untuk konfirmasi transaksi Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'ID: ${_paymentTransactionId ?? "-"}',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Step 17: tampilkanbookingberhasil() ──
  void _showSuccessDialog() {
    final bool showTracking = _hasGojek;
    final bool isKonsultasiOnline = _isKonsultasi && _consultationType == 0;
    final String bookingTimeStr = _selectedTimeIndex >= 0
        ? _timeSlots[_selectedTimeIndex]
        : '09:00';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      animationStyle: AppMotion.style(context),
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: isDark ? const Color(0xFF24243C) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                        size: 44,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Pembayaran Berhasil!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Booking ${widget.serviceTitle} untuk ${_pets.isNotEmpty ? _pets[_selectedPetIndex]['name'] : 'Hewan'} telah dikonfirmasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white70
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Payment method & status badge
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.primaryPurple.withValues(alpha: 0.2)
                              : AppColors.primaryUltraLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Dibayar via $_selectedPaymentMethod',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Dikonfirmasi ✓',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // ── Konsultasi: tampilkan jadwal dokter (Step 24-30 Konsultasi Diagram) ──
                  if (isKonsultasiOnline) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.05)
                            : AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primaryPurple.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_month_rounded,
                                size: 16,
                                color: AppColors.primaryPurple,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Jadwal Konsultasi Dikonfirmasi',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.person_rounded,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Dokter: ${_selectedDoctorIndex >= 0 ? _doctors[_selectedDoctorIndex]['name'] : (widget.doctorName ?? 'drh. Sarah Putri')}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white70
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${_selectedDay.day}/${_selectedDay.month}/${_selectedDay.year} — $bookingTimeStr WIB',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white70
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.notifications_active_rounded,
                                size: 14,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Notifikasi booking baru telah dikirim ke dokter',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: CustomButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        if (isKonsultasiOnline) {
                          final now = DateTime.now();
                          final isToday =
                              _selectedDay.year == now.year &&
                              _selectedDay.month == now.month &&
                              _selectedDay.day == now.day;

                          if (isToday) {
                            Navigator.of(context).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  konsultasiId: _createdKonsultasiId ?? 1,
                                  doctorName: _selectedDoctorIndex >= 0
                                      ? _doctors[_selectedDoctorIndex]['name']
                                      : (widget.doctorName ??
                                            'drh. Sarah Putri'),
                                  doctorEmoji: _selectedDoctorIndex >= 0
                                      ? _doctors[_selectedDoctorIndex]['emoji']
                                      : (widget.doctorEmoji ?? '👩‍⚕️'),
                                  specialist: _selectedDoctorIndex >= 0
                                      ? _doctors[_selectedDoctorIndex]['specialist']
                                      : (widget.doctorSpecialist ??
                                            'Spesialis Kucing'),
                                ),
                              ),
                            );
                          } else {
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const MainNavigation(initialIndex: 3),
                              ),
                              (route) => false,
                            );
                          }
                        } else if (_isKonsultasi && _consultationType == 1) {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const MainNavigation(initialIndex: 3),
                            ),
                            (route) => false,
                          );
                        } else if (widget.serviceCategory == 'penitipan') {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const MainNavigation(initialIndex: 2),
                            ),
                            (route) => false,
                          );
                        } else if (widget.serviceCategory == 'konsultasi') {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const MainNavigation(initialIndex: 3),
                            ),
                            (route) => false,
                          );
                        } else {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const MainNavigation(initialIndex: 0),
                            ),
                            (route) => false,
                          );
                        }
                      },
                      child: Text(
                        isKonsultasiOnline
                            ? (() {
                                final now = DateTime.now();
                                final isToday =
                                    _selectedDay.year == now.year &&
                                    _selectedDay.month == now.month &&
                                    _selectedDay.day == now.day;
                                return isToday
                                    ? 'Mulai Chat Konsultasi'
                                    : 'Lihat Jadwal Konsultasi';
                              })()
                            : (widget.serviceCategory == 'penitipan'
                                  ? 'Masuk ke Halaman Monitoring'
                                  : ((_isKonsultasi &&
                                                _consultationType == 1) ||
                                            widget.serviceCategory ==
                                                'konsultasi'
                                        ? 'Lihat Jadwal Konsultasi'
                                        : 'Kembali ke Home')),
                      ),
                    ),
                  ),
                  if (showTracking) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => DriverTrackingScreen(
                                petName: _pets.isNotEmpty
                                    ? _pets[_selectedPetIndex]['name']
                                    : 'Hewan',
                                petEmoji: _pets.isNotEmpty
                                    ? _pets[_selectedPetIndex]['emoji']
                                    : '🐾',
                                pickupAddress: _pickupAddress,
                                serviceTitle: widget.serviceTitle,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.map_rounded,
                          color: AppColors.primaryPurple,
                        ),
                        label: const Text(
                          'Lacak Antar Jemput',
                          style: TextStyle(
                            color: AppColors.primaryPurple,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: const BorderSide(
                            color: AppColors.primaryPurple,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const MainNavigation(initialIndex: 0),
                    ),
                    (route) => false,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white10
                        : Colors.black.withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    if (_isPenitipan) {
      switch (_currentStep) {
        case 0:
          return _buildStep1();
        case 1:
          return _buildStep2();
        case 2:
          return _buildStepInformasiTambahan();
        case 3:
          return _buildStep3();
        default:
          return _buildStep1();
      }
    } else if (_isGrooming) {
      switch (_currentStep) {
        case 0:
          return _buildStepGroomingPackets();
        case 1:
          return _buildStepGroomingJadwal();
        case 2:
          return _buildStep2();
        case 3:
          return _buildStep3();
        default:
          return _buildStepGroomingPackets();
      }
    } else if (_isKonsultasi) {
      switch (_currentStep) {
        case 0:
          return _buildStepKonsultasiDoctors();
        case 1:
          return _buildStepKonsultasiJadwal();
        case 2:
          return _buildStep2();
        case 3:
          return _buildStep3();
        default:
          return _buildStepKonsultasiDoctors();
      }
    } else {
      switch (_currentStep) {
        case 0:
          return _buildStep1();
        case 1:
          return _buildStep2();
        case 2:
          return _buildStep3();
        default:
          return _buildStep1();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    if (_loadingCatalog || _catalogError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking')),
        body: Center(
          child: _loadingCatalog
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_catalogError!),
                    TextButton(
                      onPressed: _fetchCatalog,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // ─── Custom AppBar ───
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cardBgColor,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: isDark ? [] : AppColors.cardShadow,
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: textPrim,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Booking',
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(color: textPrim),
                        ),
                        Text(
                          widget.serviceTitle,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: textSec),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ─── Step Indicator ───
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildStepIndicator(),
            ),
            const SizedBox(height: 20),

            // ─── Step Content ───
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AnimatedSwitcher(
                  duration: AppMotion.duration(context),
                  child: _buildStepContent(),
                ),
              ),
            ),

            // ─── Bottom Bar ───
            _buildBottomBar(isDark, cardBgColor),
          ],
        ),
      ),
    );
  }

  // ─── Bottom Bar: sticky total + pay button on step 3 ───
  Widget _buildBottomBar(bool isDark, Color cardBgColor) {
    final bool isFinalStep =
        _currentStep ==
        ((_isPenitipan || _isGrooming || _isKonsultasi) ? 3 : 2);
    if (isFinalStep) {
      // Step 3: show total + "Bayar Sekarang" button
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: cardBgColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Total left side
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Pembayaran',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatCurrency(_totalPrice),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryPurple,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // Bayar Sekarang button
            Expanded(
              child: GestureDetector(
                onTap: _isPaying ? null : _pay,
                child: AnimatedContainer(
                  duration: AppMotion.duration(context),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: _isPaying ? null : AppColors.primaryGradient,
                    color: _isPaying
                        ? (isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : AppColors.divider)
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: null,
                  ),
                  child: Center(
                    child: _isPaying
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.primaryPurple,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Bayar Sekarang',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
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
      );
    }

    // Steps 1 & 2: standard "Lanjutkan" button
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: cardBgColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: CustomButton(
          isLoading: _quoting,
          onPressed: () async {
            if (_quoting) return;
            if (_currentStep == 0) {
              if (_isGrooming) {
                if (_selectedGroomingType == -1) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih jenis grooming terlebih dahulu'),
                    ),
                  );
                  return;
                }
              } else if (_isKonsultasi) {
                if (_selectedDoctorIndex == -1) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih dokter terlebih dahulu'),
                    ),
                  );
                  return;
                }
              } else {
                if (_selectedTimeIndex == -1) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih waktu terlebih dahulu'),
                    ),
                  );
                  return;
                }
              }
            }
            if (_currentStep == 1) {
              if (_isGrooming || _isKonsultasi) {
                if (_selectedTimeIndex == -1) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih waktu terlebih dahulu'),
                    ),
                  );
                  return;
                }
              } else {
                if (_pets.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Silakan tambahkan hewan peliharaan terlebih dahulu.',
                      ),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return;
                }
                if (_isPenitipan && _deliveryOption == -1) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih opsi pengantaran terlebih dahulu'),
                    ),
                  );
                  return;
                }
              }
            }
            if (_currentStep == 2) {
              if (_isGrooming || _isKonsultasi) {
                if (_pets.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Silakan tambahkan hewan peliharaan terlebih dahulu.',
                      ),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return;
                }
              }
            }
            final nextStep = _currentStep + 1;
            if (nextStep ==
                ((_isPenitipan || _isGrooming || _isKonsultasi) ? 3 : 2)) {
              if (!await _fetchQuote()) return;
            }
            if (mounted) setState(() => _currentStep = nextStep);
          },
          child: const Text('Lanjutkan'),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;
    final steps = _isPenitipan
        ? [
            'Jadwal',
            'Pilih Hewan & Pengantaran',
            'Informasi Tambahan',
            'Detail & Pembayaran',
          ]
        : (_isGrooming
              ? [
                  'Paket Grooming',
                  'Jadwal',
                  'Pilih Hewan',
                  'Detail & Pembayaran',
                ]
              : (_isKonsultasi
                    ? [
                        'Pilih Dokter',
                        'Jadwal',
                        'Pilih Hewan',
                        'Detail & Pembayaran',
                      ]
                    : ['Jadwal', 'Pilih Hewan', 'Detail & Pembayaran']));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(steps.length, (i) {
        final isActive = i <= _currentStep;
        final isCurrent = i == _currentStep;
        return Expanded(
          child: GestureDetector(
            onTap: !_quoting && !_isPaying && i < _currentStep
                ? () => setState(() => _currentStep = i)
                : null,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 3,
                        color: i > 0
                            ? (isActive
                                  ? AppColors.primaryPurple
                                  : dividerColor)
                            : Colors.transparent,
                      ),
                    ),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primaryPurple : cardBgColor,
                        shape: BoxShape.circle,
                        border: isActive
                            ? null
                            : Border.all(color: dividerColor, width: 1.5),
                        boxShadow: isCurrent ? AppColors.softShadow : null,
                      ),
                      child: Center(
                        child: isActive && i < _currentStep
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Colors.white,
                              )
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  color: isActive ? Colors.white : textMut,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 3,
                        color: i < steps.length - 1
                            ? (i < _currentStep
                                  ? AppColors.primaryPurple
                                  : dividerColor)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  steps[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: isActive ? AppColors.primaryPurple : textMut,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ─── Konsultasi Steps: Doctors & Jadwal ───
  Widget _buildStepKonsultasiDoctors() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;

    if (_isLoadingDoctors) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.primaryPurple,
                  ),
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Memuat daftar dokter...',
                style: TextStyle(color: textSec, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    if (_doctors.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline, size: 48, color: textMut),
              const SizedBox(height: 12),
              Text(
                'Tidak ada dokter aktif saat ini.',
                style: TextStyle(
                  color: textSec,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('stepKonsultasiDoctors'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Dokter Hewan',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 12),
        ...List.generate(_doctors.length, (i) {
          final doc = _doctors[i];
          final isSelected = _selectedDoctorIndex == i;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedDoctorIndex = i);
            },
            child: AnimatedContainer(
              duration: AppMotion.duration(context),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark
                          ? AppColors.primaryPurple.withValues(alpha: 0.15)
                          : AppColors.primaryUltraLight)
                    : cardBgColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.primaryPurple : dividerColor,
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? AppColors.softShadow
                    : (isDark ? [] : AppColors.cardShadow),
              ),
              child: Row(
                children: [
                  // Avatar with Online indicator
                  Stack(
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
                            doc['emoji']!,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: doc['online']
                                ? AppColors.success
                                : AppColors.textMuted,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF24243C)
                                  : Colors.white,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc['name']!,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: isSelected
                                ? AppColors.primaryPurple
                                : textPrim,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${doc['specialist']} • ${doc['experience']}',
                          style: TextStyle(fontSize: 12, color: textMut),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.orangeAccent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${doc['rating']}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: textSec,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _formatCurrency(_catalogPrice),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: isSelected
                                    ? AppColors.primaryPurple
                                    : AppColors.primaryPurple,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Radio selection indicator
                  AnimatedContainer(
                    duration: AppMotion.duration(context),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppColors.primaryPurple : textMut,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 20),
        // ── Jenis Konsultasi (Online / Offline) ──
        Text(
          'Jenis Konsultasi',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textPrim,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _consultationType = 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _consultationType == 0
                        ? AppColors.primaryPurple.withValues(alpha: 0.08)
                        : cardBgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _consultationType == 0
                          ? AppColors.primaryPurple
                          : dividerColor,
                      width: _consultationType == 0 ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _consultationType == 0
                                ? AppColors.primaryPurple
                                : textMut,
                            width: 2,
                          ),
                          color: _consultationType == 0
                              ? AppColors.primaryPurple
                              : Colors.transparent,
                        ),
                        child: _consultationType == 0
                            ? const Icon(
                                Icons.circle,
                                size: 8,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Online',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _consultationType == 0
                              ? AppColors.primaryPurple
                              : textSec,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _consultationType = 1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _consultationType == 1
                        ? AppColors.primaryPurple.withValues(alpha: 0.08)
                        : cardBgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _consultationType == 1
                          ? AppColors.primaryPurple
                          : dividerColor,
                      width: _consultationType == 1 ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _consultationType == 1
                                ? AppColors.primaryPurple
                                : textMut,
                            width: 2,
                          ),
                          color: _consultationType == 1
                              ? AppColors.primaryPurple
                              : Colors.transparent,
                        ),
                        child: _consultationType == 1
                            ? const Icon(
                                Icons.circle,
                                size: 8,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Offline',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _consultationType == 1
                              ? AppColors.primaryPurple
                              : textSec,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildStepKonsultasiJadwal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    return Column(
      key: const ValueKey('stepKonsultasiJadwal'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Tanggal Konsultasi',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? [] : AppColors.cardShadow,
          ),
          child: TableCalendar(
            firstDay: DateTime.now(),
            lastDay: DateTime.now().add(const Duration(days: 90)),
            focusedDay: _selectedDay,
            selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
            onDaySelected: (selected, focused) {
              setState(() => _selectedDay = selected);
            },
            calendarStyle: CalendarStyle(
              selectedDecoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: isDark
                    ? AppColors.primaryPurple.withValues(alpha: 0.2)
                    : AppColors.primaryUltraLight,
                shape: BoxShape.circle,
              ),
              todayTextStyle: const TextStyle(
                color: AppColors.primaryPurple,
                fontWeight: FontWeight.w700,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              defaultTextStyle: TextStyle(color: textPrim),
              weekendTextStyle: TextStyle(
                color: textPrim.withValues(alpha: 0.8),
              ),
              outsideDaysVisible: false,
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: textPrim,
              ),
              leftChevronIcon: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.primaryPurple,
              ),
              rightChevronIcon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primaryPurple,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Pilih Waktu Konsultasi',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AppColors.primaryPurple,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Durasi konsultasi maksimal adalah 30 menit.',
                  style: TextStyle(
                    fontSize: 12,
                    color: textSec,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: List.generate(_timeSlots.length, (i) {
            final isSelected = _selectedTimeIndex == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedTimeIndex = i),
              child: AnimatedContainer(
                duration: AppMotion.duration(context),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryPurple : cardBgColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? AppColors.softShadow
                      : (isDark ? [] : AppColors.cardShadow),
                ),
                child: Text(
                  _timeSlots[i],
                  style: TextStyle(
                    color: isSelected ? Colors.white : textSec,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ─── Grooming Steps: Packets & Jadwal ───
  Widget _buildStepGroomingPackets() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final innerBgColor = isDark
        ? const Color(0xFF1E1E30)
        : AppColors.backgroundLight;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;

    return Column(
      key: const ValueKey('stepGroomingPackets'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Paket Grooming',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 12),
        ...List.generate(_groomingTypes.length, (i) {
          final g = _groomingTypes[i];
          final isSelected = _selectedGroomingType == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedGroomingType = i),
            child: AnimatedContainer(
              duration: AppMotion.duration(context),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark
                          ? AppColors.primaryPurple.withValues(alpha: 0.15)
                          : AppColors.primaryUltraLight)
                    : cardBgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppColors.primaryPurple : dividerColor,
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? AppColors.softShadow
                    : (isDark ? [] : AppColors.cardShadow),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryPurple.withValues(alpha: 0.15)
                          : innerBgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Icon(
                        g['icon'] as IconData,
                        size: 22,
                        color: isSelected
                            ? AppColors.primaryPurple
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g['name']!,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: isSelected
                                ? AppColors.primaryPurple
                                : textPrim,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          g['desc']!,
                          style: TextStyle(fontSize: 12, color: textMut),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatCurrency(double.parse(g['price'].toString())),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: isSelected ? AppColors.primaryPurple : textSec,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildStepGroomingJadwal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    return Column(
      key: const ValueKey('stepGroomingJadwal'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Tanggal',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? [] : AppColors.cardShadow,
          ),
          child: TableCalendar(
            firstDay: DateTime.now(),
            lastDay: DateTime.now().add(const Duration(days: 90)),
            focusedDay: _selectedDay,
            selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
            onDaySelected: (selected, focused) {
              setState(() => _selectedDay = selected);
            },
            calendarStyle: CalendarStyle(
              selectedDecoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: isDark
                    ? AppColors.primaryPurple.withValues(alpha: 0.2)
                    : AppColors.primaryUltraLight,
                shape: BoxShape.circle,
              ),
              todayTextStyle: const TextStyle(
                color: AppColors.primaryPurple,
                fontWeight: FontWeight.w700,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              defaultTextStyle: TextStyle(color: textPrim),
              weekendTextStyle: TextStyle(
                color: textPrim.withValues(alpha: 0.8),
              ),
              outsideDaysVisible: false,
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: textPrim,
              ),
              leftChevronIcon: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.primaryPurple,
              ),
              rightChevronIcon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primaryPurple,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Pilih Waktu',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: List.generate(_timeSlots.length, (i) {
            final isSelected = _selectedTimeIndex == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedTimeIndex = i),
              child: AnimatedContainer(
                duration: AppMotion.duration(context),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryPurple : cardBgColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? AppColors.softShadow
                      : (isDark ? [] : AppColors.cardShadow),
                ),
                child: Text(
                  _timeSlots[i],
                  style: TextStyle(
                    color: isSelected ? Colors.white : textSec,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ─── Step 1: Calendar + Grooming Type (if applicable) + Time ───
  Widget _buildStep1() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final innerBgColor = isDark
        ? const Color(0xFF1E1E30)
        : AppColors.backgroundLight;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;

    return Column(
      key: const ValueKey('step1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Grooming Sub-type Selection ──
        if (_isGrooming) ...[
          Text(
            'Jenis Grooming',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: textPrim),
          ),
          const SizedBox(height: 12),
          ...List.generate(_groomingTypes.length, (i) {
            final g = _groomingTypes[i];
            final isSelected = _selectedGroomingType == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedGroomingType = i),
              child: AnimatedContainer(
                duration: AppMotion.duration(context),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark
                            ? AppColors.primaryPurple.withValues(alpha: 0.15)
                            : AppColors.primaryUltraLight)
                      : cardBgColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryPurple : dividerColor,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? AppColors.softShadow
                      : (isDark ? [] : AppColors.cardShadow),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryPurple.withValues(alpha: 0.15)
                            : innerBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          g['icon'] as IconData,
                          size: 22,
                          color: isSelected
                              ? AppColors.primaryPurple
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g['name']!,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isSelected
                                  ? AppColors.primaryPurple
                                  : textPrim,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            g['desc']!,
                            style: TextStyle(fontSize: 12, color: textMut),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _formatCurrency(double.parse(g['price'].toString())),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isSelected ? AppColors.primaryPurple : textSec,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
        ],

        Text(
          'Pilih Tanggal',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? [] : AppColors.cardShadow,
          ),
          child: TableCalendar(
            firstDay: DateTime.now(),
            lastDay: DateTime.now().add(const Duration(days: 90)),
            focusedDay: _selectedDay,
            selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
            onDaySelected: (selected, focused) {
              setState(() => _selectedDay = selected);
            },
            calendarStyle: CalendarStyle(
              selectedDecoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: isDark
                    ? AppColors.primaryPurple.withValues(alpha: 0.2)
                    : AppColors.primaryUltraLight,
                shape: BoxShape.circle,
              ),
              todayTextStyle: const TextStyle(
                color: AppColors.primaryPurple,
                fontWeight: FontWeight.w700,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              defaultTextStyle: TextStyle(color: textPrim),
              weekendTextStyle: TextStyle(
                color: textPrim.withValues(alpha: 0.8),
              ),
              outsideDaysVisible: false,
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: textPrim,
              ),
              leftChevronIcon: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.primaryPurple,
              ),
              rightChevronIcon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primaryPurple,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        if (_isPenitipan) ...[
          Text(
            'Durasi Penitipan',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: textPrim),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: dividerColor),
              boxShadow: isDark ? [] : AppColors.cardShadow,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 24,
                      color: AppColors.primaryPurple,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lama Penitipan',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: textPrim,
                          ),
                        ),
                        Text(
                          '${_formatCurrency(_catalogPrice)} / hari',
                          style: TextStyle(fontSize: 12, color: textMut),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_boardingDays > 1) setState(() => _boardingDays--);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2E2E4A)
                              : AppColors.primaryUltraLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.remove_rounded,
                          color: AppColors.primaryPurple,
                          size: 20,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$_boardingDays Hari',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textPrim,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _boardingDays++),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2E2E4A)
                              : AppColors.primaryUltraLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: AppColors.primaryPurple,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Info Denda Keterlambatan
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.amber,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Waktu penjemputan maksimal adalah keesokan harinya di jam yang sama. Keterlambatan lebih dari 1 jam akan dikenakan denda sebesar tarif penginapan 1 hari.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.amber.shade200
                          : Colors.amber.shade900,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],

        Text(
          'Pilih Waktu',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        if (_isPenitipan) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryPurple.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primaryPurple.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.primaryPurple,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Waktu (jam) yang dipilih adalah waktu kedatangan Anda ke Pet Care (toko).',
                    style: TextStyle(
                      fontSize: 12,
                      color: textSec,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: List.generate(_timeSlots.length, (i) {
            final isSelected = _selectedTimeIndex == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedTimeIndex = i),
              child: AnimatedContainer(
                duration: AppMotion.duration(context),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryPurple : cardBgColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? AppColors.softShadow
                      : (isDark ? [] : AppColors.cardShadow),
                ),
                child: Text(
                  _timeSlots[i],
                  style: TextStyle(
                    color: isSelected ? Colors.white : textSec,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildEmptyPetState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            'Belum Ada Anabul Terdaftar',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textPrim,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Anda harus mendaftarkan hewan peliharaan Anda terlebih dahulu sebelum melakukan pemesanan layanan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: textSec),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: CustomButton(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        const ManagePetsScreen(autoOpenAddForm: true),
                  ),
                );
                _fetchUserPets();
              },
              child: const Text('Tambah Anabul Baru'),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Step 2: Pet Selection + Delivery + Notes ───
  Widget _buildStep2() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final innerBgColor = isDark
        ? const Color(0xFF1E1E30)
        : AppColors.backgroundLight;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;

    return Column(
      key: const ValueKey('step2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pilih Hewan',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: textPrim),
        ),
        const SizedBox(height: 12),
        if (_isLoadingPets)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryPurple,
                ),
              ),
            ),
          )
        else if (_pets.isEmpty)
          _buildEmptyPetState()
        else
          ...List.generate(_pets.length, (i) {
            final pet = _pets[i];
            final isSelected = _selectedPetIndex == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedPetIndex = i),
              child: AnimatedContainer(
                duration: AppMotion.duration(context),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBgColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryPurple : dividerColor,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? AppColors.softShadow
                      : (isDark ? [] : AppColors.cardShadow),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (isDark
                                  ? AppColors.primaryPurple.withValues(
                                      alpha: 0.15,
                                    )
                                  : AppColors.primaryUltraLight)
                            : innerBgColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          pet['emoji']!,
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pet['name']!,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: textPrim,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pet['type']!,
                            style: TextStyle(fontSize: 13, color: textMut),
                          ),
                        ],
                      ),
                    ),
                    AnimatedContainer(
                      duration: AppMotion.duration(context),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryPurple
                            : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppColors.primaryPurple : textMut,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 20),

        // ── Penitipan Delivery Options ──
        if (_isPenitipan) ...[
          Text(
            'Opsi Pengantaran',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: textPrim),
          ),
          const SizedBox(height: 12),
          ...List.generate(_deliveryOptions.length, (i) {
            final opt = _deliveryOptions[i];
            final isSelected = _deliveryOption == i;
            return GestureDetector(
              onTap: () => setState(() => _deliveryOption = i),
              child: AnimatedContainer(
                duration: AppMotion.duration(context),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark
                            ? AppColors.primaryPurple.withValues(alpha: 0.15)
                            : AppColors.primaryUltraLight)
                      : cardBgColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryPurple : dividerColor,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? AppColors.softShadow
                      : (isDark ? [] : AppColors.cardShadow),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (isDark
                                  ? AppColors.primaryPurple.withValues(
                                      alpha: 0.2,
                                    )
                                  : AppColors.primaryPurple.withValues(
                                      alpha: 0.1,
                                    ))
                            : innerBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          opt['icon'] as IconData,
                          size: 22,
                          color: isSelected
                              ? AppColors.primaryPurple
                              : textPrim,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            opt['name']!,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isSelected
                                  ? AppColors.primaryPurple
                                  : textPrim,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            opt['desc']!,
                            style: TextStyle(fontSize: 12, color: textMut),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      opt['price']!,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isSelected ? AppColors.primaryPurple : textSec,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
        ],

        // ── Non-Penitipan, Non-Grooming Driver Toggle (sesuai Sequence Diagram Grooming: tidak ada driver) ──
        if (!_isPenitipan && !_isKonsultasi && !_isGrooming) ...[
          Text(
            'Layanan Antar Jemput',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: textPrim),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(18),
              boxShadow: isDark ? [] : AppColors.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1DA462).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.motorcycle_rounded,
                      size: 24,
                      color: Color(0xFF1DA462),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dijemput via Gojek',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: textPrim,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _simulateDriver
                            ? 'Driver akan menjemput hewan Anda (+ ${_formatCurrency((_fees['delivery'] as num).toDouble())})'
                            : 'Aktifkan untuk pemesanan driver Gojek',
                        style: TextStyle(fontSize: 12, color: textMut),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _simulateDriver,
                  activeThumbColor: AppColors.primaryPurple,
                  onChanged: (v) => setState(() => _simulateDriver = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        // ── Pickup Address (if Gojek active) ──
        if (_hasGojek) ...[
          const SizedBox(height: 8),
          _buildPickupAddressWidget(
            isDark,
            cardBgColor,
            dividerColor,
            textPrim,
            textMut,
            innerBgColor,
          ),
          const SizedBox(height: 8),
        ],

        // ── Informasi Keluhan / Catatan (Sembunyikan untuk penitipan karena akan diisi pada step Informasi Tambahan) ──
        if (!_isPenitipan) ...[
          const SizedBox(height: 8),
          Text(
            _isKonsultasi
                ? 'Informasi Keluhan (Opsional)'
                : 'Catatan Tambahan (Opsional)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: textPrim),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(14),
              boxShadow: isDark ? [] : AppColors.cardShadow,
            ),
            child: Column(
              children: [
                TextField(
                  controller: _notesController,
                  maxLines: 4,
                  style: TextStyle(color: textPrim),
                  onChanged: (text) {
                    final words = text.trim().split(RegExp(r'\s+'));
                    if (text.trim().isEmpty) {
                      setState(() {});
                      return;
                    }
                    if (words.length > 200) {
                      final wordsToKeep = words.take(200).toList();
                      final truncated = wordsToKeep.join(' ');
                      _notesController.value = TextEditingValue(
                        text: truncated,
                        selection: TextSelection.fromPosition(
                          TextPosition(offset: truncated.length),
                        ),
                      );
                    }
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    hintText: _isKonsultasi
                        ? 'Tuliskan keluhan atau gejala yang dialami anabul Anda secara detail...'
                        : 'Contoh: Bobby takut sama suara keras, dll...',
                    hintStyle: TextStyle(
                      color: textMut.withValues(alpha: 0.6),
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, right: 16),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${_notesController.text.trim().isEmpty ? 0 : _notesController.text.trim().split(RegExp(r"\s+")).length}/200 kata',
                      style: TextStyle(
                        fontSize: 12,
                        color: textMut.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildStepInformasiTambahan() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;

    return Column(
      key: const ValueKey('stepInformasiTambahan'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title: Informasi Tambahan (Opsional)
        Text(
          'Informasi Tambahan (Opsional)',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: textPrim,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Berikan Informasi tambahan untuk kenyamanan hewan anda',
          style: TextStyle(fontSize: 12, color: textSec),
        ),
        const SizedBox(height: 20),

        // Catatan untuk pet care (Opsional)
        Text(
          'Catatan untuk pet care (Opsional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textPrim,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isDark ? [] : AppColors.cardShadow,
            border: Border.all(color: dividerColor),
          ),
          child: TextField(
            controller: _notesController,
            maxLines: 4,
            maxLength: 200,
            style: TextStyle(color: textPrim),
            decoration: InputDecoration(
              hintText:
                  'Contoh: Coco tidak suka keramaian, harus makan pagi dan sore, dll.',
              hintStyle: TextStyle(
                color: textMut.withValues(alpha: 0.6),
                fontSize: 13,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
              counterText: '',
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 4, right: 4),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _notesController,
              builder: (context, value, child) {
                return Text(
                  '${value.text.length}/200',
                  style: TextStyle(color: textMut, fontSize: 12),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Kebutuhan Khusus (Opsional)
        Text(
          'Kebutuhan Khusus (Opsional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textPrim,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isDark ? [] : AppColors.cardShadow,
            border: Border.all(color: dividerColor),
          ),
          child: TextField(
            controller: _specialNeedsController,
            maxLines: 4,
            maxLength: 200,
            style: TextStyle(color: textPrim),
            decoration: InputDecoration(
              hintText:
                  'Contoh: Alergi makanan, minum obat, kebiasaan khusus, dll.',
              hintStyle: TextStyle(
                color: textMut.withValues(alpha: 0.6),
                fontSize: 13,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
              counterText: '',
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 4, right: 4),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _specialNeedsController,
              builder: (context, value, child) {
                return Text(
                  '${value.text.length}/200',
                  style: TextStyle(color: textMut, fontSize: 12),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Makanan yang Dibawa
        Text(
          'Makanan yang Dibawa',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textPrim,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _foodOption = 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _foodOption == 0
                        ? AppColors.primaryPurple.withValues(alpha: 0.08)
                        : cardBgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _foodOption == 0
                          ? AppColors.primaryPurple
                          : dividerColor,
                      width: _foodOption == 0 ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _foodOption == 0
                                ? AppColors.primaryPurple
                                : textMut,
                            width: 2,
                          ),
                          color: _foodOption == 0
                              ? AppColors.primaryPurple
                              : Colors.transparent,
                        ),
                        child: _foodOption == 0
                            ? const Icon(
                                Icons.circle,
                                size: 8,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Bawa Sendiri',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _foodOption == 0
                              ? AppColors.primaryPurple
                              : textSec,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _foodOption = 1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _foodOption == 1
                        ? AppColors.primaryPurple.withValues(alpha: 0.08)
                        : cardBgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _foodOption == 1
                          ? AppColors.primaryPurple
                          : dividerColor,
                      width: _foodOption == 1 ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _foodOption == 1
                                ? AppColors.primaryPurple
                                : textMut,
                            width: 2,
                          ),
                          color: _foodOption == 1
                              ? AppColors.primaryPurple
                              : Colors.transparent,
                        ),
                        child: _foodOption == 1
                            ? const Icon(
                                Icons.circle,
                                size: 8,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Dari Pet Care',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _foodOption == 1
                              ? AppColors.primaryPurple
                              : textSec,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_foodOption == 1) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryPurple.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.primaryPurple.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.primaryPurple,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pilihan Makanan dari Pet Care dikenakan ${_formatCurrency((_fees['food_per_day'] as num).toDouble())}/hari.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.primaryLight
                          : AppColors.primaryPurple,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _buildPickupAddressWidget(
    bool isDark,
    Color cardBgColor,
    Color dividerColor,
    Color textPrim,
    Color textMut,
    Color innerBgColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: isDark ? [] : AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Lokasi Penjemputan',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: textPrim,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Quick area chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickAreas.map((area) {
              final isSelected = _pickupAddress == area['address'];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _pickupAddress = area['address']!;
                    _addressController.text = area['address']!;
                  });
                },
                child: AnimatedContainer(
                  duration: AppMotion.duration(context),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryPurple
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : AppColors.primaryUltraLight),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : (isDark
                                ? Colors.white.withValues(alpha: 0.15)
                                : AppColors.primaryPurple.withValues(
                                    alpha: 0.25,
                                  )),
                    ),
                  ),
                  child: Text(
                    area['label']!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : AppColors.primaryPurple,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          // Custom address TextField
          Container(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1E1E30)
                  : AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: dividerColor),
            ),
            child: TextField(
              controller: _addressController,
              style: TextStyle(color: textPrim, fontSize: 13),
              maxLines: 2,
              onChanged: (v) => setState(() => _pickupAddress = v),
              decoration: InputDecoration(
                prefixIcon: Icon(
                  Icons.edit_location_alt_rounded,
                  color: AppColors.primaryPurple.withValues(alpha: 0.7),
                  size: 18,
                ),
                hintText: 'Masukkan alamat lengkap penjemputan...',
                hintStyle: TextStyle(
                  color: textMut.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Step 3: Order Summary + Cost Breakdown + Payment Methods ───
  Widget _buildStep3() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final textMut = isDark ? Colors.white38 : AppColors.textMuted;
    final innerBg = isDark
        ? const Color(0xFF1E1E30)
        : AppColors.backgroundLight;

    final pet = _pets.isNotEmpty
        ? _pets[_selectedPetIndex]
        : {'emoji': '🐾', 'name': 'Hewan', 'type': '-'};

    final String dateStr =
        '${_selectedDay.day} ${_monthName(_selectedDay.month)} ${_selectedDay.year}';
    final String timeStr = _selectedTimeIndex >= 0
        ? _timeSlots[_selectedTimeIndex]
        : '-';

    return Column(
      key: const ValueKey('step3'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ══ RINGKASAN PESANAN ══
        _buildSectionLabel('RINGKASAN PESANAN', isDark),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? [] : AppColors.cardShadow,
          ),
          child: Column(
            children: [
              // Pet + Service Header
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.primaryPurple.withValues(alpha: 0.15)
                          : AppColors.primaryUltraLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        pet['emoji']!,
                        style: const TextStyle(fontSize: 30),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pet['name']!,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            color: textPrim,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.serviceTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: dividerColor, height: 1),
              const SizedBox(height: 14),

              // Date + Time row
              Row(
                children: [
                  Expanded(
                    child: _buildInfoTile(
                      icon: Icons.calendar_month_rounded,
                      label: 'Tanggal',
                      value: dateStr,
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildInfoTile(
                      icon: Icons.access_time_rounded,
                      label: 'Waktu',
                      value: timeStr,
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Duration + Pickup row
              Row(
                children: [
                  Expanded(
                    child: _buildInfoTile(
                      icon: Icons.hourglass_bottom_rounded,
                      label: 'Estimasi',
                      value: _isPenitipan ? '$_boardingDays Hari' : '± 2 Jam',
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildInfoTile(
                      icon: Icons.location_on_rounded,
                      label: 'Lokasi',
                      value: _hasGojek ? _pickupAreaLabel() : 'Klinik PetCare',
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                      valueColor: _hasGojek ? AppColors.primaryPurple : null,
                    ),
                  ),
                ],
              ),

              // Grooming type if applicable
              if (_isGrooming && _selectedGroomingType >= 0) ...[
                const SizedBox(height: 10),
                _buildInfoTile(
                  icon: Icons.content_cut_rounded,
                  label: 'Jenis Grooming',
                  value: _groomingTypes[_selectedGroomingType]['name']!,
                  isDark: isDark,
                  textPrim: textPrim,
                  textMut: textMut,
                ),
              ],

              // Doctor if applicable for Consultation
              if (_isKonsultasi && _selectedDoctorIndex >= 0) ...[
                const SizedBox(height: 10),
                _buildInfoTile(
                  icon: Icons.person_rounded,
                  label: 'Dokter',
                  value: _doctors[_selectedDoctorIndex]['name']!,
                  isDark: isDark,
                  textPrim: textPrim,
                  textMut: textMut,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ══ RINCIAN BIAYA ══
        _buildSectionLabel('RINCIAN BIAYA', isDark),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? [] : AppColors.cardShadow,
          ),
          child: Column(
            children: [
              _buildCostRow(
                label: _isPenitipan
                    ? '${_formatCurrency(_priceValue('unit_price'))} x $_boardingDays hari'
                    : _selectedService!['title'],
                amount: _baseServicePrice,
                textPrim: textPrim,
                textSec: textSec,
              ),
              if (_deliveryFee > 0) ...[
                Divider(color: dividerColor, height: 20),
                _buildCostRow(
                  label: 'Biaya Antar Jemput (Gojek)',
                  amount: _deliveryFee,
                  textPrim: textPrim,
                  textSec: textSec,
                ),
              ],
              if (_foodFee > 0) ...[
                Divider(color: dividerColor, height: 20),
                _buildCostRow(
                  label: 'Biaya Makanan (Dari Pet Care)',
                  amount: _foodFee,
                  textPrim: textPrim,
                  textSec: textSec,
                ),
              ],
              Divider(color: dividerColor, height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Bayar',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: textPrim,
                    ),
                  ),
                  Text(
                    _formatCurrency(_totalPrice),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ══ METODE PEMBAYARAN ══
        _buildSectionLabel('METODE PEMBAYARAN', isDark),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? [] : AppColors.cardShadow,
          ),
          child: Column(
            children: [
              _buildPaymentGroupHeader('💳 Digital Wallet', isDark, textSec),
              _buildPaymentOption(
                id: 'GoPay',
                label: 'GoPay',
                sublabel: 'Saldo GoPay',
                isDark: isDark,
                textPrim: textPrim,
                textMut: textMut,
                innerBg: innerBg,
                dividerColor: dividerColor,
                logoWidget: _buildPaymentLogo(
                  color: const Color(0xFF00AA13),
                  child: const Text(
                    'G',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              _buildPaymentOption(
                id: 'OVO',
                label: 'OVO',
                sublabel: 'Saldo OVO',
                isDark: isDark,
                textPrim: textPrim,
                textMut: textMut,
                innerBg: innerBg,
                dividerColor: dividerColor,
                logoWidget: _buildPaymentLogo(
                  color: const Color(0xFF4C3494),
                  child: const Text(
                    'O',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              _buildPaymentGroupHeader('🏦 Transfer Bank', isDark, textSec),
              _buildPaymentOption(
                id: 'BCA Virtual Account',
                label: 'BCA Virtual Account',
                sublabel: 'Transfer via ATM / m-Banking',
                isDark: isDark,
                textPrim: textPrim,
                textMut: textMut,
                innerBg: innerBg,
                dividerColor: dividerColor,
                logoWidget: _buildPaymentLogo(
                  color: const Color(0xFF003399),
                  child: const Text(
                    'BCA',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              _buildPaymentGroupHeader(
                '💳 Kartu Kredit / Debit',
                isDark,
                textSec,
              ),
              _buildPaymentOption(
                id: 'Visa/Mastercard',
                label: 'Visa / Mastercard',
                sublabel: 'Kartu kredit atau debit',
                isDark: isDark,
                textPrim: textPrim,
                textMut: textMut,
                innerBg: innerBg,
                dividerColor: dividerColor,
                isLast: true,
                logoWidget: _buildPaymentLogo(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A1F71), Color(0xFFEB001B)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  child: const Icon(
                    Icons.credit_card_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),
      ],
    );
  }

  Widget _buildPaymentLogo({
    Color? color,
    LinearGradient? gradient,
    required Widget child,
  }) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color,
        gradient: gradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(child: child),
    );
  }

  Widget _buildPaymentGroupHeader(String title, bool isDark, Color textSec) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textSec,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String id,
    required String label,
    required String sublabel,
    required bool isDark,
    required Color textPrim,
    required Color textMut,
    required Color innerBg,
    required Color dividerColor,
    required Widget logoWidget,
    bool isLast = false,
  }) {
    final isSelected = _selectedPaymentMethod == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = id),
      child: Container(
        margin: EdgeInsets.fromLTRB(12, 4, 12, isLast ? 12 : 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark
                    ? AppColors.primaryPurple.withValues(alpha: 0.12)
                    : AppColors.primaryUltraLight)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: isSelected
              ? Border.all(color: AppColors.primaryPurple, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            logoWidget,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isSelected ? AppColors.primaryPurple : textPrim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sublabel,
                    style: TextStyle(fontSize: 12, color: textMut),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: AppMotion.duration(context),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryPurple
                    : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primaryPurple : textMut,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label, bool isDark) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: isDark ? Colors.white38 : AppColors.textMuted,
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
    required Color textPrim,
    required Color textMut,
    Color? valueColor,
  }) {
    final innerBg = isDark
        ? const Color(0xFF1E1E30)
        : AppColors.backgroundLight;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: innerBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryPurple),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: textMut)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? textPrim,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostRow({
    required String label,
    required double amount,
    required Color textPrim,
    required Color textSec,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label, style: TextStyle(fontSize: 14, color: textSec)),
        ),
        Text(
          _formatCurrency(amount),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textPrim,
          ),
        ),
      ],
    );
  }

  String _pickupAreaLabel() {
    for (final area in _quickAreas) {
      if (_pickupAddress == area['address']) return area['label']!;
    }
    // Return first word group of custom address
    final parts = _pickupAddress.split(',');
    return parts.isNotEmpty ? parts[0].trim() : 'Lokasi Kamu';
  }

  String _monthName(int month) {
    const names = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return names[month];
  }
}
