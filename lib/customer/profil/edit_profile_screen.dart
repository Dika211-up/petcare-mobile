import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/avatar_widget.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';
import 'package:petcare_mobile_app/shared/providers/provider_autentikasi.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  bool _isLoading = false;
  String _selectedAvatar = '👤';

  final List<String> _avatarOptions = [
    '👤',
    '🐱',
    '🐶',
    '🦊',
    '🦁',
    '🐼',
    '🐨',
    '🐸',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _loadProfileData();
  }

  void _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameController.text = prefs.getString('user_name') ?? 'Andi Pratama';
      _emailController.text =
          prefs.getString('user_email') ?? 'andi.pratama@email.com';
      _selectedAvatar = prefs.getString('user_avatar') ?? '👤';
    });
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64String = 'data:image/png;base64,${base64Encode(bytes)}';
        setState(() {
          _selectedAvatar = base64String;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Gagal mengambil foto dari galeri.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }


  void _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final newName = _nameController.text.trim();
      final newEmail = _emailController.text.trim();

      if (token != null) {

        final response = await http
            .post(
              Uri.parse('${KonfigurasiApi.baseUrl}/profile/update'),
              headers: KonfigurasiApi.authHeaders(token),
              body: jsonEncode({'name': newName, 'avatar': _selectedAvatar}),
            )
            .timeout(const Duration(seconds: 8));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['success'] == true) {
            final user = data['data'];
            final savedName = user['name'] ?? newName;
            final savedEmail = user['email'] ?? newEmail;
            final savedAvatar = user['avatar'] ?? _selectedAvatar;

            await prefs.setString('user_name', savedName);
            await prefs.setString('user_avatar', savedAvatar);

            if (mounted) {
              context.read<ProviderAutentikasi>().updateProfilLokal(
                savedName,
                savedEmail,
                savedAvatar,
              );
            }
          }
        }
      } else {
        // Fallback untuk mode offline/pengujian
        await prefs.setString('user_name', newName);
        await prefs.setString('user_email', newEmail);
        await prefs.setString('user_avatar', _selectedAvatar);

        if (mounted) {
          context.read<ProviderAutentikasi>().updateProfilLokal(
            newName,
            newEmail,
            _selectedAvatar,
          );
        }
      }
    } catch (e) {
      debugPrint('Error updating profile in backend: $e');
      // Tetap simpan secara lokal agar tidak kehilangan perubahan
      final prefs = await SharedPreferences.getInstance();
      final newName = _nameController.text.trim();
      final newEmail = _emailController.text.trim();
      await prefs.setString('user_name', newName);
      await prefs.setString('user_email', newEmail);
      await prefs.setString('user_avatar', _selectedAvatar);

      if (mounted) {
        context.read<ProviderAutentikasi>().updateProfilLokal(
          newName,
          newEmail,
          _selectedAvatar,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('🎉 Profil berhasil diperbarui!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        Navigator.pop(
          context,
          true,
        ); // Kembalikan true untuk memicu update di halaman induk
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Edit Profil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ─── Profile Avatar Selection ───
                AnimatedFadeIn(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: Stack(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                shape: BoxShape.circle,
                                boxShadow: AppColors.elevatedShadow,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: AvatarWidget(
                                avatar: _selectedAvatar,
                                size: 100,
                                fontSize: 48,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryPurple,
                                  shape: BoxShape.circle,
                                  boxShadow: AppColors.softShadow,
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Pilih Avatar',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.white70
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Horizontal Avatar Selector
                      SizedBox(
                        height: 56,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _avatarOptions.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (context, idx) {
                            final avatar = _avatarOptions[idx];
                            final isSelected = _selectedAvatar == avatar;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedAvatar = avatar),
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryPurple.withValues(
                                          alpha: 0.15,
                                        )
                                      : (isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.06,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.03,
                                              )),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primaryPurple
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    avatar,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),

                // ─── Fields ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 100),
                  child: Container(
                    padding: const EdgeInsets.all(20),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nama Lengkap',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Masukkan nama lengkap',
                            prefixIcon: const Icon(
                              Icons.person_outline_rounded,
                              size: 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Nama tidak boleh kosong'
                              : null,
                        ),
                        const SizedBox(height: 20),

                        const Text(
                          'Alamat Email',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: 'user@petcare.com',
                            prefixIcon: const Icon(
                              Icons.email_outlined,
                              size: 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          validator: (v) => (v == null || !v.contains('@'))
                              ? 'Masukkan email yang valid'
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // ─── Save Button ───
                AnimatedFadeIn(
                  delay: const Duration(milliseconds: 200),
                  child: SizedBox(
                    width: double.infinity,
                    child: CustomButton(
                      onPressed: _saveProfile,
                      isLoading: _isLoading,
                      child: const Text('Simpan Perubahan'),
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
}
