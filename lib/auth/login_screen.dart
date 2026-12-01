import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/app_text_field.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/auth/register_screen.dart';
import 'package:petcare_mobile_app/auth/forgot_password_screen.dart';
import 'package:petcare_mobile_app/main_navigation.dart';

import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String _email = '';
  String _password = '';
  bool _rememberMe = false;

  void _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    try {
      final response = await http
          .post(
            Uri.parse('${KonfigurasiApi.baseUrl}/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': _email.trim(), 'password': _password}),
          )
          .timeout(const Duration(seconds: 7));

      if (!mounted) return;
      setState(() => _isLoading = false);

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // Simpan data login ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        final userData = data['data']['user'];
        final token = data['data']['token'];

        await prefs.setString('auth_token', token);
        await prefs.setString('user_name', userData['name'] ?? 'Pelanggan');
        await prefs.setString('user_avatar', userData['avatar'] ?? '🐱');
        await prefs.setString('user_email', userData['email'] ?? '');
        await prefs.setBool('remember_me', _rememberMe);

        if (!mounted) return;

        // Tampilkan notifikasi selamat datang (emote tangan 👋 dihapus sesuai permintaan)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Selamat datang kembali, ${userData['name']}!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Arahkan ke Halaman Utama
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainNavigation()),
          (route) => false,
        );
      } else {
        // Tampilkan error dari server
        final message =
            data['message'] ?? 'Login gagal. Periksa kembali email & password.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal terhubung ke server Laravel! Pastikan server sudah dijalankan di terminal dengan: php artisan serve --host=0.0.0.0',
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final sheetColor = isDark ? const Color(0xFF24243C) : Colors.white;

    final mediaQuery = MediaQuery.of(context);
    final topPadding = mediaQuery.padding.top;

    const double headerHeight = 280.0;
    const double overlapHeight = 30.0;
    const double transitionY = headerHeight - overlapHeight; // 250.0

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : const Color(0xFFF9F9FF),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final minSheetHeight = constraints.maxHeight - transitionY;
          return SingleChildScrollView(
            child: Stack(
              children: [
                // ─── Header Green Background with Paw Prints ───
                Positioned(
                  top: -1,
                  left: -2,
                  right: -2,
                  child: Container(
                    height: headerHeight,
                    color: AppColors.primaryPurple,
                    child: ClipRect(
                      child: Stack(
                        children: [
                          // Dec orative Paw Prints
                          _buildFloatingPaw(
                            top: 30,
                            left: 40,
                            size: 28,
                            opacity: 0.12,
                            rotation: -0.2,
                          ),
                          _buildFloatingPaw(
                            top: 80,
                            left: 140,
                            size: 48,
                            opacity: 0.15,
                            rotation: 0.4,
                          ),
                          _buildFloatingPaw(
                            top: 40,
                            right: 110,
                            size: 54,
                            opacity: 0.12,
                            rotation: 0.1,
                          ),
                          _buildFloatingPaw(
                            top: 100,
                            left: 80,
                            size: 20,
                            opacity: 0.08,
                            rotation: -0.5,
                          ),
                          _buildFloatingPaw(
                            top: 120,
                            left: 200,
                            size: 36,
                            opacity: 0.15,
                            rotation: 0.3,
                          ),
                          _buildFloatingPaw(
                            top: 160,
                            right: 40,
                            size: 40,
                            opacity: 0.12,
                            rotation: -0.3,
                          ),
                          _buildFloatingPaw(
                            top: 200,
                            right: 150,
                            size: 24,
                            opacity: 0.10,
                            rotation: 0.2,
                          ),
                          _buildFloatingPaw(
                            top: 220,
                            left: 30,
                            size: 44,
                            opacity: 0.15,
                            rotation: -0.4,
                          ),
                          _buildFloatingPaw(
                            top: 235,
                            left: 250,
                            size: 32,
                            opacity: 0.12,
                            rotation: 0.5,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ─── Header Content (Logo, Text) ───
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: transitionY,
                    padding: EdgeInsets.only(
                      top: topPadding + 20,
                      left: 24,
                      right: 24,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedFadeIn(
                          delay: const Duration(milliseconds: 100),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3C2),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding: const EdgeInsets.all(8.0),
                                child: Image.asset(
                                  'assets/icons/icon.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Pet Care',
                                style: GoogleFonts.lexendDeca(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedFadeIn(
                          delay: const Duration(milliseconds: 200),
                          child: Text(
                            'Layanan kesehatan terbaik untuk anabul kesayangan anda',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ─── Form Column (Scrollable) ───
                Column(
                  children: [
                    const SizedBox(height: transitionY),
                    Container(
                      width: double.infinity,
                      constraints: BoxConstraints(minHeight: minSheetHeight),
                      decoration: BoxDecoration(
                        color: sheetColor,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(36),
                          topRight: Radius.circular(36),
                        ),
                        boxShadow: isDark
                            ? []
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 20,
                                  offset: const Offset(0, -6),
                                ),
                              ],
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 32,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 200),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Selamat Datang Kembali',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: textPrim,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Silakan masukkan email & kata sandi Anda',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: textSec,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),

                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 250),
                                  child: AppTextField(
                                    label: 'Alamat Email',
                                    hint: 'nama@contoh.com',
                                    prefixIcon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) =>
                                        (v == null || !v.contains('@'))
                                        ? 'Masukkan email valid'
                                        : null,
                                    onSaved: (v) => _email = v ?? '',
                                  ),
                                ),
                                const SizedBox(height: 16),

                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 300),
                                  child: AppTextField(
                                    label: 'Kata Sandi',
                                    hint: '••••••••',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    isPassword: true,
                                    validator: (v) =>
                                        (v == null || v.length < 6)
                                        ? 'Minimal 6 karakter'
                                        : null,
                                    onSaved: (v) => _password = v ?? '',
                                  ),
                                ),
                                const SizedBox(height: 10),

                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 350),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: Checkbox(
                                              value: _rememberMe,
                                              activeColor:
                                                  AppColors.primaryPurple,
                                              checkColor: Colors.white,
                                              side: BorderSide(
                                                color: isDark
                                                    ? Colors.white38
                                                    : Colors.grey.shade400,
                                                width: 1.5,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              onChanged: (val) {
                                                setState(() {
                                                  _rememberMe = val ?? false;
                                                });
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                _rememberMe = !_rememberMe;
                                              });
                                            },
                                            child: Text(
                                              'Tetap Masuk',
                                              style: TextStyle(
                                                color: isDark
                                                    ? Colors.white70
                                                    : const Color(0xFF4B5563),
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const ForgotPasswordScreen(),
                                            ),
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          child: Text(
                                            'Lupa kata sandi?',
                                            style: TextStyle(
                                              color: isDark
                                                  ? Colors.white70
                                                  : const Color(0xFF6B7280),
                                              fontWeight: FontWeight.w500,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Login Button
                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 400),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: GestureDetector(
                                      onTap: _isLoading ? null : _submit,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryPurple,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          boxShadow: isDark
                                              ? []
                                              : [
                                                  BoxShadow(
                                                    color: AppColors
                                                        .primaryPurple
                                                        .withValues(alpha: 0.2),
                                                    offset: const Offset(0, 4),
                                                    blurRadius: 12,
                                                  ),
                                                ],
                                        ),
                                        child: Center(
                                          child: _isLoading
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    valueColor:
                                                        AlwaysStoppedAnimation<
                                                          Color
                                                        >(Colors.white),
                                                  ),
                                                )
                                              : const Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      'Masuk',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                    SizedBox(width: 8),
                                                    Icon(
                                                      Icons
                                                          .arrow_forward_rounded,
                                                      size: 18,
                                                      color: Colors.white,
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Divider
                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 450),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          height: 1,
                                          color: dividerColor,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        child: Text(
                                          'ATAU MASUK DENGAN',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: isDark
                                                ? Colors.white38
                                                : AppColors.textMuted,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          height: 1,
                                          color: dividerColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Social Login Button
                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 500),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: _buildSocialButton(
                                      logo: Text(
                                        'G',
                                        style: GoogleFonts.lexendDeca(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                      label: 'Masuk dengan Google',
                                      isDark: isDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 28),

                                // Register Link
                                AnimatedFadeIn(
                                  delay: const Duration(milliseconds: 550),
                                  child: Center(
                                    child: GestureDetector(
                                      onTap: () =>
                                          Navigator.of(context).pushReplacement(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const RegisterScreen(),
                                            ),
                                          ),
                                      child: RichText(
                                        text: TextSpan(
                                          style: TextStyle(
                                            color: textSec,
                                            fontSize: 14,
                                          ),
                                          children: [
                                            const TextSpan(
                                              text: "Belum punya akun? ",
                                            ),
                                            TextSpan(
                                              text: 'Daftar',
                                              style: TextStyle(
                                                color: isDark
                                                    ? AppColors.primaryLight
                                                    : const Color(0xFF0A714E),
                                                fontWeight: FontWeight.bold,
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
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Floating paw print helper widget
  Widget _buildFloatingPaw({
    required double top,
    double? left,
    double? right,
    required double size,
    required double opacity,
    required double rotation,
  }) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      child: Transform.rotate(
        angle: rotation,
        child: Opacity(
          opacity: opacity,
          child: Icon(Icons.pets_rounded, size: size, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    required Widget logo,
    required String label,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF24243C) : Colors.white,
          borderRadius: BorderRadius.circular(16),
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
                    color: AppColors.primaryPurple.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            logo,
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
