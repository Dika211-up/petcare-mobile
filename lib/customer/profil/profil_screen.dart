import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/avatar_widget.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';
import 'package:petcare_mobile_app/auth/welcome_screen.dart';
import 'package:petcare_mobile_app/shared/providers/provider_autentikasi.dart';
import 'package:petcare_mobile_app/shared/providers/provider_hewan.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/profil/riwayat_screen.dart';
import 'package:petcare_mobile_app/customer/profil/manage_pets_screen.dart';
import 'package:petcare_mobile_app/customer/profil/notifikasi_screen.dart';
import 'package:petcare_mobile_app/customer/profil/pengaturan_screen.dart';
import 'package:petcare_mobile_app/customer/profil/bantuan_screen.dart';
import 'package:petcare_mobile_app/customer/profil/edit_profile_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProviderAutentikasi>().ambilDataProfil();
      context.read<ProviderHewan>().ambilDaftarHewan();
    });
  }


  void _showAppRatingSheet(BuildContext context) {
    int chosenStars = 5;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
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
                      color: isDark ? Colors.white24 : AppColors.divider,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Nilai Aplikasi PetCare',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dukungan Anda membantu kami meningkatkan layanan!',
                    style: TextStyle(
                      color: isDark ? Colors.white54 : AppColors.textSecondary,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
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
                            color: active
                                ? Colors.amber
                                : (isDark
                                      ? Colors.white24
                                      : AppColors.textMuted),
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
                      color: isDark
                          ? const Color(0xFF2E2E4A)
                          : AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const TextField(
                      decoration: InputDecoration(
                        hintText: 'Tulis saran atau kritik untuk kami...',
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
    final authProvider = context.watch<ProviderAutentikasi>();
    final petProvider = context.watch<ProviderHewan>();

    final userName = authProvider.namaUser;
    final userEmail = authProvider.emailUser;
    final userAvatar = authProvider.avatarUser;
    final petCount = petProvider.jumlahHewan;
    final visitCount = authProvider.jumlahKunjungan;
    final memberSince = authProvider.memberSejak;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 100),
          child: Column(
            children: [
              const SizedBox(height: 16),

              // ─── Unified Profile Card (Single Card) ───
              AnimatedFadeIn(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Builder(
                    builder: (context) {
                      final isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      final cardBgColor = isDark
                          ? const Color(0xFF24243C)
                          : Colors.white;
                      final textPrim = isDark
                          ? Colors.white
                          : AppColors.textPrimary;
                      final textSec = isDark
                          ? Colors.white70
                          : AppColors.textSecondary;
                      final statBg = isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : AppColors.backgroundLight.withValues(alpha: 0.6);

                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBgColor,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: isDark
                              ? []
                              : [
                                  BoxShadow(
                                    color: AppColors.primaryPurple.withValues(
                                      alpha: 0.08,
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
                        child: Stack(
                          children: [
                            // Edit Profile Icon at top-right
                            Positioned(
                              top: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: () async {
                                  final updated = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const EditProfileScreen(),
                                    ),
                                  );
                                  if (updated == true && mounted) {
                                    this.context
                                        .read<ProviderAutentikasi>()
                                        .ambilDataProfil();
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : AppColors.primaryPurple.withValues(
                                            alpha: 0.08,
                                          ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.edit_rounded,
                                    size: 18,
                                    color: isDark
                                        ? AppColors.primaryLight
                                        : AppColors.primaryPurple,
                                  ),
                                ),
                              ),
                            ),
                            // Card Content
                            Column(
                              children: [
                                const SizedBox(height: 8),
                                // Centered Avatar
                                Center(
                                  child: Container(
                                    width: 86,
                                    height: 86,
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.08)
                                          : AppColors.primaryPurple.withValues(
                                              alpha: 0.12,
                                            ),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.15,
                                              )
                                            : AppColors.primaryPurple
                                                  .withValues(alpha: 0.3),
                                        width: 3.0,
                                      ),
                                    ),
                                    child: AvatarWidget(
                                      avatar: userAvatar,
                                      size: 86,
                                      fontSize: 42,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Centered Name
                                Text(
                                  userName,
                                  style: TextStyle(
                                    color: textPrim,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                // Centered Email
                                Text(
                                  userEmail,
                                  style: TextStyle(
                                    color: textSec,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 24),
                                // Stats Row
                                Row(
                                  children: [
                                    _buildUnifiedStatCard(
                                      context,
                                      petCount.toString(),
                                      'Hewan',
                                      statBg,
                                      textPrim,
                                      textSec,
                                      () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const ManagePetsScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 12),
                                    _buildUnifiedStatCard(
                                      context,
                                      visitCount.toString(),
                                      'Kunjungan',
                                      statBg,
                                      textPrim,
                                      textSec,
                                      () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const RiwayatScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 12),
                                    _buildUnifiedStatCard(
                                      context,
                                      memberSince,
                                      'Member Sejak',
                                      statBg,
                                      textPrim,
                                      textSec,
                                      null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ─── Menu List ───
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedFadeIn(
                      delay: const Duration(milliseconds: 200),
                      child: Text(
                        'Menu',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedFadeIn(
                      delay: const Duration(milliseconds: 250),
                      child: _buildMenuSection([
                        _MenuItem(
                          Icons.pets_rounded,
                          'Hewan Peliharaan',
                          'Kelola data hewan Anda',
                          () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ManagePetsScreen(),
                              ),
                            );
                          },
                        ),
                        _MenuItem(
                          Icons.notifications_rounded,
                          'Notifikasi',
                          'Atur preferensi notifikasi',
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotifikasiScreen(),
                            ),
                          ),
                        ),
                        _MenuItem(
                          Icons.settings_rounded,
                          'Pengaturan',
                          'Bahasa, tema, keamanan',
                          () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PengaturanScreen(),
                              ),
                            );
                            // Refresh layout in case theme or settings changed
                            setState(() {});
                          },
                        ),
                        _MenuItem(
                          Icons.help_outline_rounded,
                          'Bantuan & FAQ',
                          'Pusat bantuan dan pertanyaan',
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BantuanScreen(),
                            ),
                          ),
                        ),
                        _MenuItem(
                          Icons.star_outline_rounded,
                          'Beri Rating',
                          'Bantu kami berkembang',
                          () => _showAppRatingSheet(context),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),

                    // ─── Logout ───
                    AnimatedFadeIn(
                      delay: const Duration(milliseconds: 450),
                      child: GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              title: const Text('Logout'),
                              content: const Text(
                                'Apakah Anda yakin ingin keluar?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(),
                                  child: const Text('Batal'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    Navigator.of(ctx).pop();
                                    final prefs =
                                        await SharedPreferences.getInstance();
                                    await prefs.remove('auth_token');
                                    await prefs.remove('user_name');
                                    await prefs.remove('user_avatar');
                                    await prefs.remove('user_email');
                                    await prefs.remove('remember_me');
                                    if (context.mounted) {
                                      Navigator.of(context).pushAndRemoveUntil(
                                        MaterialPageRoute(
                                          builder: (_) => const WelcomeScreen(),
                                        ),
                                        (route) => false,
                                      );
                                    }
                                  },
                                  child: const Text(
                                    'Logout',
                                    style: TextStyle(color: AppColors.coralRed),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.coralRed.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.coralRed.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.coralRed.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.logout_rounded,
                                  color: AppColors.coralRed,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Text(
                                  'Logout',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: AppColors.coralRed,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: AppColors.coralRed,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ─── Version ───
                    AnimatedFadeIn(
                      delay: const Duration(milliseconds: 500),
                      child: Center(
                        child: Column(
                          children: [
                            Text(
                              'PetCare Mobile',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'v1.0.0+1 (Stable)',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnifiedStatCard(
    BuildContext context,
    String value,
    String label,
    Color bg,
    Color textPrim,
    Color textSec,
    VoidCallback? onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: textPrim,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textSec,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuSection(List<_MenuItem> items) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: isDark ? [] : AppColors.cardShadow,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.transparent,
        ),
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return Column(
            children: [
              GestureDetector(
                onTap: item.onTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: Colors.transparent,
                        ),
                        child: Center(
                          child: Icon(
                            item.icon,
                            size: 20,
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
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (index < items.length - 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 72),
                  child: Container(
                    height: 1,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : AppColors.divider,
                  ),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  _MenuItem(this.icon, this.title, this.subtitle, this.onTap);
}
