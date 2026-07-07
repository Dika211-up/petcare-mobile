import 'dart:convert';
import 'package:flutter/material.dart';

/// Widget avatar reusable yang menangani tiga jenis format avatar:
/// - Base64 (`data:image/...`) dari galeri
/// - URL HTTP (termasuk konversi SVG → PNG untuk DiceBear)
/// - Emoji / teks (fallback default)
///
/// Menggantikan method `_buildAvatarWidget` yang sebelumnya duplikat
/// di customer_home.dart, profil_screen.dart, dan edit_profile_screen.dart.
class AvatarWidget extends StatelessWidget {
  final String avatar;
  final double size;
  final double fontSize;

  const AvatarWidget({
    super.key,
    required this.avatar,
    this.size = 48,
    this.fontSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    // ─── Base64 image ───
    if (avatar.startsWith('data:image')) {
      try {
        final base64Str = avatar.split(',')[1];
        final bytes = base64Decode(base64Str);
        return ClipOval(
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      } catch (e) {
        debugPrint('Error loading base64 avatar: $e');
      }
    }

    // ─── HTTP URL image ───
    if (avatar.startsWith('http')) {
      String imageUrl = avatar;
      if (imageUrl.contains('api.dicebear.com') &&
          imageUrl.contains('/svg?')) {
        imageUrl = imageUrl.replaceAll('/svg?', '/png?');
      }
      return ClipOval(
        child: Image.network(
          imageUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Center(
              child: Text('👤', style: TextStyle(fontSize: fontSize)),
            );
          },
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            );
          },
        ),
      );
    }

    // ─── Emoji / fallback ───
    return Center(
      child: Text(avatar, style: TextStyle(fontSize: fontSize)),
    );
  }
}
