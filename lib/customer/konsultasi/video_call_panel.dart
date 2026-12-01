import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';
import '../../shared/konfigurasi_api.dart';

class VideoCallPanel extends StatefulWidget {
  const VideoCallPanel({
    super.key,
    required this.sessionId,
    this.sdk,
    this.doctorName = 'Dokter',
  });
  final int sessionId;
  final String doctorName;
  final JitsiMeet? sdk;

  @override
  State<VideoCallPanel> createState() => _VideoCallPanelState();
}

class _VideoCallPanelState extends State<VideoCallPanel>
    with WidgetsBindingObserver {
  late final JitsiMeet _sdk = widget.sdk ?? JitsiMeet();
  final _client = http.Client();
  Map<String, dynamic>? _state;
  Timer? _pollTimer, _watchdog;
  DateTime? _deadline, _verified;
  bool _busy = false, _opening = false, _conference = false, _foreground = true;
  bool _closing = false;
  int _attempt = 0;
  int _revision = 0;
  bool _polling = false;
  String? _message;
  final _menu = MenuController();
  Object? _notifiedCallId;
  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _active =>
      _state?['active'] == true &&
      _deadline != null &&
      DateTime.now().isBefore(_deadline!);
  Map? get _call => _state?['call'] as Map?;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_supported) {
      _poll();
      _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
      _watchdog = Timer.periodic(const Duration(seconds: 1), (_) {
        if ((_conference || _opening) &&
            (!_active ||
                _verified == null ||
                DateTime.now().difference(_verified!).inSeconds >= 15)) {
          _leave(
            'Video ditutup karena sesi berakhir atau akses tidak dapat diverifikasi.',
          );
        }
      });
    }
  }

  Future<Map<String, dynamic>> _request([String action = '', Map? body]) async {
    final revision = _revision;
    final token = await KonfigurasiApi.getToken();
    if (token == null) throw StateError('Login required');
    final url = Uri.parse(
      '${KonfigurasiApi.baseUrl}/konsultasi/${widget.sessionId}/video${action.isEmpty ? '' : '/$action'}',
    );
    final response =
        await (action.isEmpty
                ? _client.get(url, headers: KonfigurasiApi.authHeaders(token))
                : _client.post(
                    url,
                    headers: KonfigurasiApi.authHeaders(token),
                    body: jsonEncode(body),
                  ))
            .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      if (mounted &&
          revision == _revision &&
          [401, 403, 404, 409].contains(response.statusCode)) {
        _state = null;
        await _leave('Akses video tidak tersedia. Periksa status sesi.');
      }
      throw StateError('Video unavailable');
    }
    final data = jsonDecode(response.body);
    if (data is! Map || data['data'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid video response');
    }
    return data['data'] as Map<String, dynamic>;
  }

  void _update(Map<String, dynamic> state) {
    _state = state;
    _deadline = DateTime.tryParse(state['expires_at'] as String? ?? '');
    _verified = DateTime.now();
    // Notify once per request; dismissing the menu must survive later polls.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_foreground ||
          !_active ||
          ModalRoute.of(context)?.isCurrent == false ||
          _call?['status'] != 'pending' ||
          _call?['requested_by'] == _state?['role'] ||
          _call?['id'] == null ||
          _call?['id'] == _notifiedCallId) {
        return;
      }
      _notifiedCallId = _call!['id'];
      _menu.open();
    });
  }

  Future<void> _poll() async {
    if (!mounted ||
        _busy ||
        _polling ||
        (!_foreground && !_conference && !_opening)) {
      return;
    }
    _polling = true;
    final revision = _revision;
    try {
      final state = await _request();
      if (!mounted || revision != _revision) return;
      _update(state);
      if (!_active && (_conference || _opening)) {
        await _leave('Sesi berakhir. Video ditutup; chat tetap dapat dibaca.');
      }
      if (mounted) setState(() => _message = null);
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(
          () => _message = 'Status video belum diperbarui. Periksa koneksi.',
        );
      }
    } finally {
      _polling = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _act(String action) async {
    if (_busy || _opening || !_active) return;
    _revision++;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final state = await _request(
        action == 'request' ? 'request' : 'respond',
        action == 'request'
            ? {'expected_id': _call?['id']}
            : {'request_id': _call?['id'], 'decision': action},
      );
      if (mounted) setState(() => _update(state));
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'Permintaan belum terkonfirmasi. Periksa status sebelum mencoba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    if (_busy ||
        _closing ||
        _opening ||
        _conference ||
        !_active ||
        _call?['status'] != 'accepted') {
      return;
    }
    final attempt = ++_attempt;
    _revision++;
    setState(() {
      _opening = true;
      _busy = true;
      _message = 'Membuka video...';
    });
    try {
      final access = await _request('access', {'request_id': _call?['id']});
      final app = access['appId'];
      if (access['server'] != 'https://8x8.vc' ||
          app is! String ||
          !RegExp(r'^vpaas-magic-cookie-[a-zA-Z0-9]+$').hasMatch(app) ||
          access['room'] is! String ||
          !(access['room'] as String).startsWith('$app/petcare') ||
          access['token'] is! String ||
          access['expiresAt'] is! int ||
          access['expiresAt'] * 1000 <= DateTime.now().millisecondsSinceEpoch) {
        throw const FormatException('Invalid meeting access');
      }
      if (!mounted || attempt != _attempt || !_active) return;
      _verified = DateTime.now();
      _conference = true;
      final result = await _sdk.join(
        JitsiMeetConferenceOptions(
          serverURL: 'https://8x8.vc',
          room: access['room'],
          token: access['token'],
          configOverrides: {
            'startWithAudioMuted': true,
            'startWithVideoMuted': true,
            'toolbarButtons': [
              'microphone',
              'camera',
              'hangup',
              'tileview',
              'settings',
            ],
          },
          featureFlags: {
            'recording.enabled': false,
            'live-streaming.enabled': false,
            'pip.enabled': false,
            'calendar.enabled': false,
            'invite.enabled': false,
          },
        ),
        JitsiMeetEventListener(
          conferenceJoined: (_) {
            if (mounted && attempt == _attempt) {
              setState(
                () => _message =
                    'Video terhubung. Timer konsultasi tetap berjalan.',
              );
            }
          },
          conferenceTerminated: (_, error) {
            // Wait for the native activity to close before registering a new SDK listener.
            if (mounted && attempt == _attempt) {
              setState(() {
                _closing = true;
                _message = 'Menutup video. Tunggu sampai kembali ke chat.';
              });
            }
          },
          readyToClose: () =>
              _closed(attempt, 'Kembali ke chat. Konsultasi tetap berjalan.'),
        ),
      );
      if (!result.isSuccess && attempt == _attempt) {
        _conference = false;
        throw StateError('SDK failed');
      }
    } catch (_) {
      if (mounted && attempt == _attempt) {
        await _leave(
          'Gagal membuka video. Periksa koneksi atau konfigurasi, lalu coba lagi.',
        );
      }
    } finally {
      if (mounted && attempt == _attempt) {
        setState(() {
          _opening = false;
          _busy = false;
        });
      }
    }
  }

  void _closed(int attempt, String message) {
    if (!mounted || attempt != _attempt) return;
    _attempt++;
    setState(() {
      _conference = false;
      _opening = false;
      _closing = false;
      _busy = false;
      _message = message;
    });
    _poll();
  }

  Future<void> _leave(String message) async {
    if (_closing) return;
    _revision++;
    final wasOpen = _conference;
    _opening = false;
    if (wasOpen) {
      _closing = true;
      try {
        final result = await _sdk.hangUp();
        if (!result.isSuccess) throw StateError('SDK hangup failed');
      } catch (_) {
        _closing = false;
        message = 'Gagal menutup video. Gunakan tombol keluar pada Jitsi.';
      }
    } else {
      _attempt++;
      _busy = false;
    }
    if (mounted) setState(() => _message = message);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _poll();
  }

  @override
  void dispose() {
    _attempt++;
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _watchdog?.cancel();
    _client.close();
    if (_conference) unawaited(_sdk.hangUp().then((_) {}, onError: (_) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_supported) {
      return const IconButton(
        tooltip: 'Video call tersedia di aplikasi Android',
        onPressed: null,
        icon: Icon(Icons.videocam_outlined),
      );
    }
    final pending = _call?['status'] == 'pending';
    final incoming = pending && _call?['requested_by'] != _state?['role'];
    final text =
        _message ??
        (!_active
            ? 'Video tersedia setelah dokter mengaktifkan sesi.'
            : pending
            ? (incoming
                  ? 'Dokter meminta video call.'
                  : 'Menunggu persetujuan dokter.')
            : _call?['status'] == 'accepted'
            ? 'Kedua pihak setuju. Tekan Gabung untuk masuk.'
            : _call?['status'] == 'rejected'
            ? 'Permintaan video ditolak. Chat tetap tersedia.'
            : 'Video call opsional, tanpa perekaman.');
    return MenuAnchor(
      controller: _menu,
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(
          Theme.of(context).colorScheme.surface,
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      ),
      builder: (context, controller, child) => IconButton(
        key: const ValueKey('video_call_button'),
        tooltip: incoming ? 'Permintaan video call masuk' : 'Video call',
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: Badge(
          isLabelVisible: pending,
          label: incoming ? const Text('!') : null,
          child: Icon(
            _conference ? Icons.videocam : Icons.videocam_outlined,
            color: _active
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).disabledColor,
          ),
        ),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: (MediaQuery.sizeOf(context).width - 64).clamp(0.0, 280.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.primaryContainer,
                      foregroundColor: Theme.of(
                        context,
                      ).colorScheme.onPrimaryContainer,
                      child: const Icon(Icons.videocam_outlined),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            incoming && _active
                                ? 'Panggilan video masuk'
                                : 'Video call',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            widget.doctorName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                SizedBox(
                  height: 4,
                  child: _busy
                      ? const LinearProgressIndicator(
                          minHeight: 2,
                          semanticsLabel: 'Memproses video call',
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_conference || _opening)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.call_end_outlined, size: 20),
                        onPressed: () =>
                            _leave('Video ditutup. Silakan lanjutkan chat.'),
                        label: const Text('Keluar Video Call'),
                      )
                    else if (_active) ...[
                      if (_call == null || _call?['status'] == 'rejected')
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.videocam_outlined, size: 20),
                          onPressed: _busy ? null : () => _act('request'),
                          label: const Text('Ajukan Video Call'),
                        ),
                      if (incoming) ...[
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.videocam_outlined, size: 20),
                          onPressed: _busy ? null : () => _act('accepted'),
                          label: const Text('Terima Video Call'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.error,
                            side: BorderSide(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          icon: const Icon(Icons.call_end_outlined, size: 20),
                          onPressed: _busy ? null : () => _act('rejected'),
                          label: const Text('Tolak Video Call'),
                        ),
                      ],
                      if (_call?['status'] == 'accepted')
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.videocam_outlined, size: 20),
                          onPressed: _busy ? null : _join,
                          label: const Text('Gabung Video Call'),
                        ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  incoming && _active
                      ? 'Terima permintaan, lalu tekan Gabung saat siap.'
                      : 'Video opsional. Chat dan timer konsultasi tetap berjalan.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
