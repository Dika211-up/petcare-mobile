import 'package:flutter/material.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;
    final cardBgColor = isDark ? const Color(0xFF24243C) : AppColors.cardBg;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.softGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),

                // ─── Back Button ───
                AnimatedFadeIn(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cardBgColor,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: isDark ? [] : AppColors.cardShadow,
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.transparent,
                        ),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: textPrim,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // ─── Header Illustration ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 100),
                  child: Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryPurple.withValues(
                              alpha: 0.3,
                            ),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text('🔑', style: TextStyle(fontSize: 48)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // ─── Title ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lupa Password? 🔒',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(height: 1.3, color: textPrim),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Pemulihan kata sandi mandiri belum tersedia. Hubungi admin klinik untuk bantuan terkait akun Anda. Kata sandi Anda tidak diubah.',
                        style: TextStyle(color: textSec, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 300),
                  child: SizedBox(
                    width: double.infinity,
                    child: CustomButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Kembali ke Login'),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
