import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/main.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  bool _pushNotif = true;
  bool _emailPromo = false;
  bool _biometric = true;
  String _currentLanguage = 'Bahasa Indonesia';

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Pilih Bahasa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLanguageOption(ctx, 'Bahasa Indonesia'),
            const SizedBox(height: 8),
            _buildLanguageOption(ctx, 'English (US)'),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageOption(BuildContext ctx, String langName) {
    final active = _currentLanguage == langName;
    return GestureDetector(
      onTap: () {
        setState(() {
          _currentLanguage = langName;
        });
        Navigator.pop(ctx);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bahasa berhasil diubah ke $langName.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryUltraLight : Theme.of(ctx).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.primaryPurple : AppColors.divider,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              langName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: active
                    ? AppColors.primaryPurple
                    : (Theme.of(ctx).brightness == Brightness.dark
                          ? Colors.white70
                          : AppColors.textSecondary),
              ),
            ),
            if (active)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryPurple,
              ),
          ],
        ),
      ),
    );
  }

  void _showPasswordDialog() {
    final formKey = GlobalKey<FormState>();
    String newPass = '';
    bool showOld = false;
    bool showNew = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text(
                'Ganti Kata Sandi',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Old Pass
                      const Text(
                        'Kata Sandi Lama',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        obscureText: !showOld,
                        decoration: InputDecoration(
                          hintText: 'Sandi saat ini',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              showOld
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              size: 18,
                            ),
                            onPressed: () =>
                                setDlgState(() => showOld = !showOld),
                          ),
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Harus diisi' : null,
                      ),
                      const SizedBox(height: 14),

                      // New Pass
                      const Text(
                        'Kata Sandi Baru',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        obscureText: !showNew,
                        decoration: InputDecoration(
                          hintText: 'Sandi baru',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              showNew
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              size: 18,
                            ),
                            onPressed: () =>
                                setDlgState(() => showNew = !showNew),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.length < 6) {
                            return 'Minimal 6 karakter';
                          }
                          newPass = v;
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Confirm Pass
                      const Text(
                        'Konfirmasi Sandi',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        obscureText: !showNew,
                        decoration: InputDecoration(
                          hintText: 'Ulangi sandi baru',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        validator: (v) =>
                            v != newPass ? 'Sandi tidak cocok' : null,
                      ),
                    ],
                  ),
                ),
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
                    if (formKey.currentState!.validate()) {
                      formKey.currentState!.save();
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Perubahan kata sandi belum tersedia. Kata sandi Anda tidak diubah.',
                          ),
                          backgroundColor: AppColors.info,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    }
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

  void _showActionToast(String action) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Simulasi membuka: $action'),
        backgroundColor: AppColors.primaryPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Pengaturan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1: Notifications
            _buildSectionHeader('Notifikasi'),
            const SizedBox(height: 10),
            _buildSettingsContainer([
              _buildSwitchTile(
                'Notifikasi Push',
                'Dapatkan pemberitahuan langsung di ponsel',
                _pushNotif,
                (v) => setState(() => _pushNotif = v),
              ),
              _buildSwitchTile(
                'Email Promosi',
                'Info produk terbaru dan potongan harga',
                _emailPromo,
                (v) => setState(() => _emailPromo = v),
              ),
            ]),
            const SizedBox(height: 24),

            // Section 2: Security & Accounts
            _buildSectionHeader('Keamanan & Akun'),
            const SizedBox(height: 10),
            _buildSettingsContainer([
              _buildClickTile(
                'Ganti Kata Sandi',
                'Perbarui sandi akun Anda secara berkala',
                Icons.lock_outline_rounded,
                _showPasswordDialog,
              ),
              _buildSwitchTile(
                'Masuk dengan Biometrik',
                'Gunakan Sidik Jari / Face ID untuk masuk cepat',
                _biometric,
                (v) => setState(() => _biometric = v),
              ),
            ]),
            const SizedBox(height: 24),

            // Section 3: Preferences
            _buildSectionHeader('Preferensi'),
            const SizedBox(height: 10),
            _buildSettingsContainer([
              _buildClickTile(
                'Bahasa',
                _currentLanguage,
                Icons.language_rounded,
                _showLanguageDialog,
              ),
              _buildSwitchTile(
                'Tema Gelap (Dark Mode)',
                'Aktifkan tampilan malam dengan aksen indigo premium',
                themeNotifier.value == ThemeMode.dark,
                (val) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('is_dark_mode', val);
                  themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                  setState(() {});
                },
              ),
            ]),
            const SizedBox(height: 24),

            // Section 4: Info
            _buildSectionHeader('Lainnya'),
            const SizedBox(height: 10),
            _buildSettingsContainer([
              _buildClickTile(
                'Ketentuan Layanan',
                'Syarat legal penggunaan aplikasi',
                Icons.description_outlined,
                () => _showActionToast('Ketentuan Layanan'),
              ),
              _buildClickTile(
                'Kebijakan Privasi',
                'Bagaimana kami menjaga privasi data Anda',
                Icons.privacy_tip_outlined,
                () => _showActionToast('Kebijakan Privasi'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return AnimatedFadeIn(
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 13,
          color: AppColors.primaryPurple,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsContainer(List<Widget> children) {
    return AnimatedFadeIn(
      delay: const Duration(milliseconds: 100),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: Theme.of(context).brightness == Brightness.dark
              ? []
              : AppColors.cardShadow,
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.transparent,
          ),
        ),
        child: Column(
          children: List.generate(children.length, (idx) {
            return Column(
              children: [
                children[idx],
                if (idx < children.length - 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      height: 1,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.08)
                          : AppColors.divider,
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    String desc,
    bool val,
    Function(bool) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white54
                        : AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: val,
            onChanged: onChanged,
            activeThumbColor: AppColors.primaryPurple,
            activeTrackColor: AppColors.primaryPurple.withValues(alpha: 0.5),
          ),
        ],
      ),
    );
  }

  Widget _buildClickTile(
    String title,
    String desc,
    IconData icon,
    VoidCallback onTap,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2E2E4A)
                    : AppColors.primaryUltraLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primaryPurple, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white54 : AppColors.textMuted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: isDark ? Colors.white30 : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
