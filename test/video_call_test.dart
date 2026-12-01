import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';
import 'package:jitsi_meet_flutter_sdk/src/jitsi_meet_platform_interface.dart';
import 'package:jitsi_meet_flutter_sdk/src/method_response.dart';
import 'package:petcare_mobile_app/customer/konsultasi/video_call_panel.dart';
import 'package:petcare_mobile_app/customer/konsultasi/chat_screen.dart';

class FakeVideoSdk extends JitsiMeetPlatform {
  int joins = 0, leaves = 0;
  bool closeImmediately = true;
  bool failJoin = false;
  JitsiMeetConferenceOptions? options;
  JitsiMeetEventListener? listener;
  @override
  Future<MethodResponse> join(
    JitsiMeetConferenceOptions options,
    JitsiMeetEventListener? listener,
  ) async {
    joins++;
    this.options = options;
    this.listener = listener;
    return MethodResponse(isSuccess: !failJoin);
  }

  @override
  Future<MethodResponse> hangUp() async {
    leaves++;
    if (closeImmediately) listener?.readyToClose?.call();
    return MethodResponse(isSuccess: true);
  }
}

void main() {
  late FakeVideoSdk sdk;
  late Map<String, dynamic> state;
  late List<String> actions;
  http.Response response(Object data) =>
      http.Response(jsonEncode({'data': data}), 200);
  Map<String, dynamic> access() => {
    'server': 'https://8x8.vc',
    'appId': 'vpaas-magic-cookie-test',
    'room': 'vpaas-magic-cookie-test/petcaretest',
    'token': 'fixture.only.test',
    'expiresAt': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 120,
  };
  Future<http.Response> handle(http.Request req) async {
    actions.add(req.url.path.split('/').last);
    if (req.url.path.endsWith('/access')) return response(access());
    if (req.url.path.endsWith('/request')) {
      state['call'] = {
        'id': 'request-1',
        'status': 'pending',
        'requested_by': 'customer',
      };
    }
    if (req.url.path.endsWith('/respond')) {
      state['call']['status'] = jsonDecode(req.body)['decision'];
    }
    return response(state);
  }

  Future<void> render(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: VideoCallPanel(sessionId: 1))),
    );
    await tester.pump();
    expect(find.text('Ajukan Video Call'), findsNothing);
    await tester.pumpAndSettle();
    if (!tester
        .widget<MenuAnchor>(find.byType(MenuAnchor))
        .controller!
        .isOpen) {
      await tester.tap(find.byKey(const ValueKey('video_call_button')));
    }
    await tester.pumpAndSettle();
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({'auth_token': 'fixture'});
    sdk = FakeVideoSdk();
    JitsiMeetPlatform.instance = sdk;
    state = {
      'active': true,
      'role': 'customer',
      'expires_at': DateTime.now()
          .add(const Duration(minutes: 30))
          .toIso8601String(),
      'call': null,
    };
    actions = [];
  });
  testWidgets(
    'Request waits for explicit acceptance, repeated tap has no duplicate effect',
    (tester) async {
      await http.runWithClient(() async {
        await render(tester);
        await tester.tap(find.text('Ajukan Video Call'));
        await tester.pump();
        expect(find.text('Menunggu persetujuan dokter.'), findsOneWidget);
        expect(find.text('Gabung Video Call'), findsNothing);
        expect(sdk.joins, 0);
        expect(actions.where((a) => a == 'request').length, 1);
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(handle));
    },
  );
  testWidgets('Active customer chat displays the existing video request UI', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(
            home: ChatScreen(
              konsultasiId: 1,
              doctorName: 'Dokter Demo Dengan Nama Panjang',
              doctorEmoji: 'D',
              specialist: 'Spesialis kesehatan hewan kesayangan',
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(VideoCallPanel), findsOneWidget);
        expect(find.text('Ajukan Video Call'), findsNothing);
        final camera = find.byKey(const ValueKey('video_call_button'));
        expect(tester.getCenter(camera).dy, lessThan(120));
        expect(tester.takeException(), isNull);
        await tester.tap(camera);
        await tester.pumpAndSettle();
        expect(find.text('Ajukan Video Call'), findsOneWidget);
        await tester.tap(find.text('Ajukan Video Call'));
        await tester.pump();
        expect(find.text('Menunggu persetujuan dokter.'), findsOneWidget);
        expect(sdk.joins, 0);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((req) async {
        if (req.url.path.endsWith('/konsultasi/1')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status_queue': 'Terhubung',
                'connected_at': DateTime.now().toIso8601String(),
                'expires_at': state['expires_at'],
                'chat_history': [],
              },
            }),
            200,
          );
        }
        return handle(req);
      }),
    );
  });
  testWidgets(
    'New incoming request opens controls once without joining or reopening after dismissal',
    (tester) async {
      await http.runWithClient(() async {
        await render(tester);
        final camera = find.byKey(const ValueKey('video_call_button'));
        await tester.tap(camera);
        await tester.pumpAndSettle();
        state['call'] = {
          'id': 'incoming-1',
          'status': 'pending',
          'requested_by': 'dokter',
        };
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Terima Video Call'), findsOneWidget);
        expect(find.text('Tolak Video Call'), findsOneWidget);
        expect(sdk.joins, 0);
        expect(actions, isNot(contains('access')));
        await tester.tap(camera);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Terima Video Call'), findsNothing);
        state['call']['id'] = 'incoming-2';
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Terima Video Call'), findsOneWidget);
        await tester.tap(camera);
        await tester.pumpAndSettle();
        state['active'] = false;
        state['call']['id'] = 'incoming-3';
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Terima Video Call'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(handle));
    },
  );
  testWidgets(
    'Incoming card fits a small screen with large text and dark theme',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      state['call'] = {
        'id': 'incoming-layout',
        'status': 'pending',
        'requested_by': 'dokter',
      };
      await http.runWithClient(() async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: VideoCallPanel(
                  sessionId: 1,
                  doctorName: 'Dr. Albert Dengan Nama Panjang',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Panggilan video masuk'), findsOneWidget);
        expect(find.text('Dr. Albert Dengan Nama Panjang'), findsOneWidget);
        for (final label in ['Terima Video Call', 'Tolak Video Call']) {
          final rect = tester.getRect(find.text(label));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(320));
        }
        expect(tester.takeException(), isNull);
        expect(sdk.joins, 0);
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(handle));
    },
  );
  testWidgets(
    'Incoming consent never auto joins; explicit join is muted, leave preserves consent',
    (tester) async {
      state['call'] = {
        'id': 'request-1',
        'status': 'pending',
        'requested_by': 'dokter',
      };
      await http.runWithClient(() async {
        await render(tester);
        await tester.tap(find.text('Terima Video Call'));
        await tester.pump();
        expect(sdk.joins, 0);
        await tester.tap(find.text('Gabung Video Call'));
        await tester.pump();
        expect(sdk.joins, 1);
        expect(sdk.options!.configOverrides!['startWithAudioMuted'], true);
        expect(sdk.options!.featureFlags!['recording.enabled'], false);
        expect(find.textContaining('fixture.only.test'), findsNothing);
        await tester.tap(find.text('Keluar Video Call'));
        await tester.pump();
        expect(sdk.leaves, 1);
        expect(find.text('Gabung Video Call'), findsOneWidget);
        expect(state['call']['status'], 'accepted');
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(handle));
    },
  );
  testWidgets(
    'Rejection does not fetch token; inactive session closes an existing call',
    (tester) async {
      state['call'] = {
        'id': 'request-1',
        'status': 'pending',
        'requested_by': 'dokter',
      };
      await http.runWithClient(() async {
        await render(tester);
        await tester.tap(find.text('Tolak Video Call'));
        await tester.pump();
        expect(actions, isNot(contains('access')));
        expect(sdk.joins, 0);
        state['call']['status'] = 'accepted';
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        await tester.tap(find.text('Gabung Video Call'));
        await tester.pump();
        state['active'] = false;
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        expect(sdk.leaves, 1);
        expect(find.text('Gabung Video Call'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(handle));
    },
  );
  testWidgets('Action works during polling and stale status cannot undo it', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var polls = 0;
    await http.runWithClient(() async {
      await render(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Ajukan Video Call'),
      );
      expect(button.onPressed, isNotNull);
      final old = response(state);
      await tester.tap(find.text('Ajukan Video Call'));
      await tester.pump();
      expect(find.text('Menunggu persetujuan dokter.'), findsOneWidget);
      pending.complete(old);
      await tester.pump();
      expect(find.text('Menunggu persetujuan dokter.'), findsOneWidget);
      expect(find.text('Ajukan Video Call'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient((req) => ++polls == 2 ? pending.future : handle(req)));
  });
  testWidgets('Disposed or cancelled access request cannot open SDK later', (
    tester,
  ) async {
    state['call'] = {
      'id': 'request-1',
      'status': 'accepted',
      'requested_by': 'dokter',
    };
    final pending = Completer<http.Response>();
    await http.runWithClient(
      () async {
        await render(tester);
        await tester.tap(find.text('Gabung Video Call'));
        await tester.pump();
        await tester.tap(find.text('Keluar Video Call'));
        await tester.pump();
        pending.complete(response(access()));
        await tester.pump();
        expect(sdk.joins, 0);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient(
        (req) =>
            req.url.path.endsWith('/access') ? pending.future : handle(req),
      ),
    );
  });

  testWidgets(
    'Rejoin waits for native close and ignores callbacks from old meeting',
    (tester) async {
      state['call'] = {
        'id': 'accepted',
        'status': 'accepted',
        'requested_by': 'dokter',
      };
      sdk.closeImmediately = false;
      await http.runWithClient(() async {
        await render(tester);
        await tester.tap(find.text('Gabung Video Call'));
        await tester.pump();
        final old = sdk.listener!;
        await tester.tap(find.text('Keluar Video Call'));
        await tester.pump();
        expect(find.text('Gabung Video Call'), findsNothing);
        await tester.pump(const Duration(seconds: 2));
        expect(sdk.leaves, 1);
        old.readyToClose?.call();
        await tester.pump();
        await tester.tap(find.text('Gabung Video Call'));
        await tester.pump();
        expect(sdk.joins, 2);
        old.readyToClose?.call();
        old.conferenceTerminated?.call('old', 'late error');
        await tester.pump();
        expect(find.text('Keluar Video Call'), findsOneWidget);
        expect(find.text('Gabung Video Call'), findsNothing);
        expect(actions.where((a) => a == 'access').length, 2);
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(handle));
    },
  );

  testWidgets('Failed native launch allows a fresh explicit retry', (
    tester,
  ) async {
    state['call'] = {
      'id': 'accepted',
      'status': 'accepted',
      'requested_by': 'dokter',
    };
    sdk.failJoin = true;
    await http.runWithClient(() async {
      await render(tester);
      await tester.tap(find.text('Gabung Video Call'));
      await tester.pump();
      expect(find.text('Gabung Video Call'), findsOneWidget);
      expect(sdk.leaves, 0);
      sdk.failJoin = false;
      await tester.tap(find.text('Gabung Video Call'));
      await tester.pump();
      expect(sdk.joins, 2);
      expect(find.text('Keluar Video Call'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(handle));
  });

  testWidgets(
    'Network outage closes once, recovers without auto join, and permits fresh access',
    (tester) async {
      state['call'] = {
        'id': 'accepted',
        'status': 'accepted',
        'requested_by': 'dokter',
      };
      var offline = false;
      await http.runWithClient(
        () async {
          await render(tester);
          await tester.tap(find.text('Gabung Video Call'));
          await tester.pump();
          offline = true;
          // DateTime.now is wall time; WidgetTester only advances Timer callbacks.
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(seconds: 16)),
          );
          for (var i = 0; i < 17; i++) {
            await tester.pump(const Duration(seconds: 1));
            await tester.pump();
          }
          expect(sdk.leaves, 1);
          offline = false;
          await tester.pump(const Duration(seconds: 3));
          await tester.pump();
          expect(sdk.joins, 1);
          expect(find.text('Gabung Video Call'), findsOneWidget);
          await tester.tap(find.text('Gabung Video Call'));
          await tester.pump();
          expect(sdk.joins, 2);
          expect(actions.where((a) => a == 'access').length, 2);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient(
          (req) async =>
              offline ? throw http.ClientException('offline') : handle(req),
        ),
      );
    },
  );
}
