import 'package:petcare_mobile_app/shared/load_error.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<_NotificationItem> _notifications = [];
  bool _isLoading = true;
  bool _fetching = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchNotifications();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchNotifications() async {
    if (!mounted || _fetching) return;
    _fetching = true;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final response = await http
          .get(
            Uri.parse('${KonfigurasiApi.baseUrl}/notifications'),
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
          final List<dynamic> list = data['data'];
          if (mounted) {
            setState(() {
              _notifications = list.map((item) {
                final type = item['type'] ?? '';

                String category = 'Informasi';
                IconData icon = Icons.info_outline_rounded;

                if (type.contains('booking') || type.contains('consultation')) {
                  category = 'Transaksi';
                  if (type.contains('completed')) {
                    icon = Icons.check_circle_outline_rounded;
                  } else {
                    icon = Icons.calendar_month_rounded;
                  }
                }

                final createdAt =
                    DateTime.tryParse(item['created_at'] ?? '') ??
                    DateTime.now();
                final diff = DateTime.now().difference(createdAt);
                String timeStr = 'Baru saja';
                if (diff.inDays > 0) {
                  timeStr = '${diff.inDays} hari lalu';
                } else if (diff.inHours > 0) {
                  timeStr = '${diff.inHours} jam lalu';
                } else if (diff.inMinutes > 0) {
                  timeStr = '${diff.inMinutes} menit lalu';
                }

                return _NotificationItem(
                  id: item['id'].toString(),
                  icon: icon,
                  title: item['title'] ?? 'PetCare Update',
                  desc: item['message'] ?? '',
                  category: category,
                  time: timeStr,
                  isRead: item['is_read'] == 1 || item['is_read'] == true,
                );
              }).toList();
              _isLoading = false;
            });
            return;
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _loadError = 'Notifikasi gagal diperbarui. Periksa koneksi Anda.',
        );
      }
    } finally {
      _fetching = false;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<_NotificationItem> get _allNotifs => _notifications;
  List<_NotificationItem> get _transactionNotifs =>
      _notifications.where((n) => n.category == 'Transaksi').toList();
  List<_NotificationItem> get _promoNotifs =>
      _notifications.where((n) => n.category == 'Promo').toList();

  void _markAllAsRead() async {
    setState(() {
      for (var n in _notifications) {
        n.isRead = true;
      }
    });

    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) return;

      await http.post(
        Uri.parse('${KonfigurasiApi.baseUrl}/notifications/read-all'),
        headers: KonfigurasiApi.authHeaders(token),
      );
    } catch (e) {
      debugPrint('Error marking all as read: $e');
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Semua notifikasi ditandai telah dibaca.'),
        backgroundColor: AppColors.primaryPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _toggleRead(_NotificationItem item) async {
    if (item.isRead) return;
    setState(() {
      item.isRead = true;
    });

    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) return;

      await http.post(
        Uri.parse('${KonfigurasiApi.baseUrl}/notifications/${item.id}/read'),
        headers: KonfigurasiApi.authHeaders(token),
      );
    } catch (e) {
      debugPrint('Error marking notification read: $e');
    }
  }

  void _deleteNotification(_NotificationItem item) async {
    setState(() {
      _notifications.removeWhere((n) => n.id == item.id);
    });

    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) return;

      await http.delete(
        Uri.parse('${KonfigurasiApi.baseUrl}/notifications/${item.id}'),
        headers: KonfigurasiApi.authHeaders(token),
      );
    } catch (e) {
      debugPrint('Error deleting notification: $e');
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Notifikasi telah dihapus.'),
        backgroundColor: AppColors.textPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui notifikasi',
            onPressed: _fetching ? null : _fetchNotifications,
            icon: const Icon(Icons.refresh_rounded),
          ),
          if (_notifications.any((n) => !n.isRead))
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text(
                'Baca Semua',
                style: TextStyle(
                  color: AppColors.primaryPurple,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryPurple,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primaryPurple,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Transaksi'),
            Tab(text: 'Promo'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_loadError != null)
            LoadError(
              message: _loadError!,
              onRetry: _fetching ? null : _fetchNotifications,
            ),
          if (_isLoading && _notifications.isNotEmpty)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _loadError != null && _notifications.isEmpty
                ? const SizedBox()
                : _isLoading && _notifications.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryPurple,
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildList(_allNotifs),
                      _buildList(_transactionNotifs),
                      _buildList(_promoNotifs),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<_NotificationItem> list) {
    if (list.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 48,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 12),
            Text(
              'Tidak ada notifikasi',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: list.length,
      itemBuilder: (ctx, idx) {
        final item = list[idx];
        return AnimatedFadeIn(
          delay: Duration(milliseconds: idx * 80),
          child: _buildNotifCard(item),
        );
      },
    );
  }

  Widget _buildNotifCard(_NotificationItem item) {
    Color categoryColor = AppColors.info;
    if (item.category == 'Transaksi') categoryColor = AppColors.primaryPurple;
    if (item.category == 'Promo') categoryColor = AppColors.warning;

    return GestureDetector(
      onTap: () => _toggleRead(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: item.isRead
              ? AppColors.cardBg
              : AppColors.primaryUltraLight.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.cardShadow,
          border: Border.all(
            color: item.isRead
                ? Colors.transparent
                : AppColors.primaryPurple.withValues(alpha: 0.15),
            width: 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: categoryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(item.icon, size: 20, color: categoryColor),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: item.isRead
                              ? AppColors.textPrimary
                              : AppColors.primaryPurple,
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryPurple,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.desc,
                    style: TextStyle(
                      fontSize: 12,
                      color: item.isRead
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item.time,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _deleteNotification(item),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 14,
                              color: AppColors.textMuted,
                            ),
                            SizedBox(width: 2),
                            Text(
                              'Hapus',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationItem {
  final String id;
  final IconData icon;
  final String title;
  final String desc;
  final String category;
  final String time;
  bool isRead;

  _NotificationItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.desc,
    required this.category,
    required this.time,
    required this.isRead,
  });
}
