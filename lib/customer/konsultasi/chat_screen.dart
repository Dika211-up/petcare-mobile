import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';
import 'package:petcare_mobile_app/shared/services/notification_service.dart';

class ChatScreen extends StatefulWidget {
  final int konsultasiId;
  final String doctorName;
  final String doctorEmoji;
  final String specialist;
  final bool showBackButton;

  const ChatScreen({
    super.key,
    this.konsultasiId = 1,
    required this.doctorName,
    required this.doctorEmoji,
    required this.specialist,
    this.showBackButton = true,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];

  bool _isConnecting = true;
  bool _showBanner = true;
  bool _isSelesai = false;
  bool _isLocked = false;
  Timer? _pollTimer;
  Map<String, dynamic>? _prescriptionData;

  static String get _baseUrl => KonfigurasiApi.baseUrl;

  Future<void> _fetchChatLogs() async {
    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) return;

      final response = await http
          .get(
            Uri.parse('$_baseUrl/konsultasi/${widget.konsultasiId}'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final session = data['data'];
          final statusQueue = session['status_queue'];
          final chatHistory = session['chat_history'] as List<dynamic>? ?? [];

          final List<_ChatMessage> newMessages = [];
          for (final item in chatHistory) {
            final isDoctor =
                item['sender'] != 'customer' && item['sender'] != 'system';
            if (isDoctor &&
                statusQueue != 'Terhubung' &&
                statusQueue != 'Aktif' &&
                statusQueue != 'Selesai' &&
                statusQueue != 'Menunggu Diagnosa') {
              continue;
            }
            String timeStr = '';
            if (item['timestamp'] != null) {
              try {
                final dt = DateTime.parse(item['timestamp']);
                timeStr = _formatTime(dt);
              } catch (_) {
                timeStr = '';
              }
            }
            String messageText = item['message'] ?? '';
            if (item['sender'] == 'system' && messageText == 'connected') {
              messageText =
                  'Sesi chat terhubung. Batas waktu obrolan adalah 30 menit.';
            }
            newMessages.add(
              _ChatMessage(
                text: messageText,
                isMe: item['sender'] == 'customer',
                isSystem: item['sender'] == 'system',
                time: timeStr,
              ),
            );
          }

          // Trigger Local Notification for new messages from doctor
          if (_messages.isNotEmpty && newMessages.length > _messages.length) {
            for (int i = _messages.length; i < newMessages.length; i++) {
              final msg = newMessages[i];
              // Only notify if it's from doctor (not me, not system)
              if (!msg.isMe && !msg.isSystem) {
                NotificationService().showNotification(
                  id: i,
                  title: 'Pesan Baru dari Dokter',
                  body: msg.text,
                );
              }
            }
          }

          if (mounted) {
            setState(() {
              _messages.clear();
              _messages.addAll(newMessages);

              if (statusQueue == 'Selesai') {
                _isSelesai = true;
                _isLocked = true;
                _showBanner = false;
                _isConnecting = false;
                _pollTimer?.cancel();
                _prescriptionData = {
                  'diagnosa':
                      session['diagnosa'] ?? 'Tidak ada diagnosa spesifik',
                  'resep': session['resep'] ?? 'Tidak ada resep obat',
                  'instruksi':
                      session['instruksi'] ??
                      'Ikuti petunjuk umum perawatan hewan peliharaan.',
                };
              } else if (statusQueue == 'Menunggu Diagnosa') {
                _isLocked = true;
                _isConnecting = false;
                _showBanner = true;
              } else if (statusQueue == 'Terhubung' || statusQueue == 'Aktif') {
                _isLocked = false;
                _isConnecting = false;
                _showBanner = true;
              } else {
                _isLocked = false;
                _isConnecting = true;
                _showBanner = true;
              }
            });
            _scrollToBottom();
          }
        }
      }
    } catch (e) {
      debugPrint('Error polling chat logs: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchChatLogs();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _fetchChatLogs();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  void _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    _msgController.clear();

    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) return;

      // Optimistically add to UI first
      setState(() {
        _messages.add(
          _ChatMessage(
            text: text,
            isMe: true,
            time: _formatTime(DateTime.now()),
          ),
        );
      });
      _scrollToBottom();

      final response = await http
          .post(
            Uri.parse('$_baseUrl/konsultasi/${widget.konsultasiId}/send'),
            headers: KonfigurasiApi.authHeaders(token),
            body: jsonEncode({'message': text}),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        _fetchChatLogs();
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerBgColor = isDark ? const Color(0xFF24243C) : Colors.white;
    final textPrimColor = isDark ? Colors.white : AppColors.textPrimary;
    final textFieldBg = isDark
        ? const Color(0xFF1A1A2E)
        : AppColors.backgroundLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // ─── Header ───
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 12),
              decoration: BoxDecoration(
                color: headerBgColor,
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                border: Border(
                  bottom: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.transparent,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  if (widget.showBackButton) ...[
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: textPrimColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.person_rounded,
                        size: 22,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.doctorName,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: textPrimColor,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Online • ${widget.specialist}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : AppColors.primaryUltraLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.more_vert_rounded,
                      color: isDark ? Colors.white : AppColors.primaryPurple,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            // ─── Prescription Card ───
            if (_isSelesai && _prescriptionData != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF24243C) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: isDark
                      ? Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                          width: 1.0,
                        )
                      : null,
                  boxShadow: isDark
                      ? []
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.description_rounded,
                          color: isDark
                              ? AppColors.primaryLight
                              : AppColors.primaryPurple,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rekam Medis & Resep Digital',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Sesi Konsultasi Telah Selesai',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.primaryLight
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(color: Colors.white24, height: 1),
                    ),
                    _buildPrescriptionRow(
                      '🩺 Diagnosa:',
                      _prescriptionData!['diagnosa']!,
                      isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildPrescriptionRow(
                      '💊 Resep Obat:',
                      _prescriptionData!['resep']!,
                      isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildPrescriptionRow(
                      '📝 Instruksi:',
                      _prescriptionData!['instruksi']!,
                      isDark,
                    ),
                  ],
                ),
              ),

            // ─── Connection/Queue Banner ───
            if (_showBanner)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _isConnecting
                      ? AppColors.orangeAccent.withValues(alpha: 0.12)
                      : AppColors.success.withValues(alpha: 0.12),
                  border: Border(
                    bottom: BorderSide(
                      color: _isConnecting
                          ? AppColors.orangeAccent.withValues(alpha: 0.3)
                          : AppColors.success.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: _isConnecting
                          ? const CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.orangeAccent,
                              ),
                            )
                          : const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.success,
                              size: 16,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _isConnecting
                            ? 'Menghubungkan... Anda dalam antrean ke-1'
                            : (_isLocked && !_isSelesai)
                            ? 'Waktu chat 30 menit telah habis. Menunggu resep dari dokter...'
                            : 'Dokter Terhubung! Silakan mulai konsultasi Anda.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _isConnecting
                              ? AppColors.orangeAccent
                              : (_isLocked && !_isSelesai)
                              ? AppColors.orangeAccent
                              : AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // ─── Chat Messages ───
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return _buildBubble(msg, isDark);
                },
              ),
            ),

            // ─── Input Area ───
            if (!_isLocked)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
                decoration: BoxDecoration(
                  color: headerBgColor,
                  boxShadow: isDark
                      ? []
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, -2),
                          ),
                        ],
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.transparent,
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    // Attachment button
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: textFieldBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.attach_file_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Text Input
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: textFieldBg,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: TextField(
                          controller: _msgController,
                          style: TextStyle(color: textPrimColor, fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Ketik pesan...',
                            hintStyle: TextStyle(
                              color: isDark
                                  ? Colors.white30
                                  : AppColors.textMuted.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Send Button
                    GestureDetector(
                      onTap: _sendMessage,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryPurple.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 16,
                ),
                width: double.infinity,
                color: isDark ? const Color(0xFF24243C) : Colors.white,
                child: Center(
                  child: Text(
                    _isSelesai
                        ? 'Sesi obrolan ditutup. Resep digital diterbitkan.'
                        : 'Waktu chat 30 menit telah habis. Menunggu resep dari dokter...',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrescriptionRow(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
            color: isDark ? Colors.white70 : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildBubble(_ChatMessage msg, bool isDark) {
    if (msg.isSystem) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : AppColors.backgroundLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : AppColors.divider,
            ),
          ),
          child: Text(
            msg.text,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final bubbleColor = msg.isMe
        ? AppColors.primaryPurple
        : (isDark ? const Color(0xFF24243C) : Colors.white);
    final bubbleTextColor = msg.isMe
        ? Colors.white
        : (isDark
              ? Colors.white.withValues(alpha: 0.9)
              : AppColors.textPrimary);
    final bubbleBorder = isDark && !msg.isMe
        ? Border.all(color: Colors.white.withValues(alpha: 0.06), width: 1)
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: msg.isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!msg.isMe) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Icon(
                  Icons.person_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: bubbleColor,
                border: bubbleBorder,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(msg.isMe ? 18 : 4),
                  bottomRight: Radius.circular(msg.isMe ? 4 : 18),
                ),
                boxShadow: msg.isMe
                    ? [
                        BoxShadow(
                          color: AppColors.primaryPurple.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : (isDark ? [] : AppColors.cardShadow),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    msg.text,
                    style: TextStyle(
                      color: bubbleTextColor,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    msg.time,
                    style: TextStyle(
                      color: msg.isMe ? Colors.white54 : AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (msg.isMe) const SizedBox(width: 38),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isMe;
  final bool isSystem;
  final String time;

  _ChatMessage({
    required this.text,
    required this.isMe,
    this.isSystem = false,
    required this.time,
  });
}
