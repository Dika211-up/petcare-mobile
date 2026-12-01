// Emulator-only UX fixture. Every HTTP request is intercepted; no real database or JaaS.
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:flutter_driver/flutter_driver.dart' show SerializableFinder;
import 'package:flutter_test/flutter_test.dart' as test;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/main_navigation.dart';
import 'package:petcare_mobile_app/auth/welcome_screen.dart';
import 'package:petcare_mobile_app/customer/konsultasi/chat_screen.dart';
import 'package:petcare_mobile_app/shared/app_theme.dart';
import 'package:petcare_mobile_app/shared/providers/provider_autentikasi.dart';
import 'package:petcare_mobile_app/shared/providers/provider_hewan.dart';
import 'local_app.dart' show IconFinderExtension;

void main() {
  final requests = <String, int>{};
  final frames = <Map<String, double>>[];
  final navigator = GlobalKey<NavigatorState>();
  final expires = DateTime.now()
      .add(const Duration(minutes: 30))
      .toIso8601String();
  Map<String, dynamic>? call;
  http.runWithClient(
    () async {
      enableFlutterDriverExtension(
        finders: [IconFinderExtension(), FieldFinderExtension()],
        handler: (message) async {
          if (message == 'home') {
            navigator.currentState!.popUntil((route) => route.isFirst);
            return 'home';
          }
          if (message == 'welcome' || message == 'chat') {
            navigator.currentState!.push(
              MaterialPageRoute<void>(
                builder: (_) => message == 'welcome'
                    ? const WelcomeScreen()
                    : const ChatScreen(
                        konsultasiId: 1,
                        doctorName: 'Dokter UX',
                        doctorEmoji: 'D',
                        specialist: 'Umum',
                      ),
              ),
            );
            return 'opened';
          }
          if (message == 'reset') {
            frames.clear();
            requests.clear();
            return 'reset';
          }
          return jsonEncode({
            'frames': frames,
            'requests': requests,
            'refreshHz': WidgetsBinding
                .instance
                .platformDispatcher
                .views
                .first
                .display
                .refreshRate,
            'mode': kProfileMode
                ? 'profile'
                : (kReleaseMode ? 'release' : 'debug'),
            'network': 'mock only',
          });
        },
      );
      SharedPreferences.setMockInitialValues({
        'auth_token': 'ux-fixture-only',
        'user_name': 'Demo UX',
        'user_email': 'ux@example.test',
      });
      SchedulerBinding.instance.addTimingsCallback((timings) {
        for (final frame in timings) {
          frames.add({
            'buildMs': frame.buildDuration.inMicroseconds / 1000,
            'rasterMs': frame.rasterDuration.inMicroseconds / 1000,
          });
        }
      });
      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ProviderAutentikasi()),
            ChangeNotifierProvider(create: (_) => ProviderHewan()),
          ],
          child: MaterialApp(
            navigatorKey: navigator,
            theme: AppTheme.lightTheme,
            home: const MainNavigation(),
          ),
        ),
      );
    },
    () => MockClient((request) async {
      final path = request.url.path;
      requests[path] = (requests[path] ?? 0) + 1;
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (path.endsWith('/login')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'token': 'ux-fixture-only',
              'user': {'name': 'Demo UX', 'email': 'ux@example.test'},
            },
          }),
          200,
        );
      }
      if (path.contains('/konsultasi/1/video')) {
        if (path.endsWith('/access')) return http.Response('{}', 403);
        if (path.endsWith('/request')) {
          call = {
            'id': 'ux-call',
            'status': 'pending',
            'requested_by': 'customer',
          };
        }
        return http.Response(
          jsonEncode({
            'data': {
              'active': true,
              'role': 'customer',
              'expires_at': expires,
              'call': call,
            },
          }),
          200,
        );
      }
      if (request.method != 'GET') {
        return http.Response('{"success":false}', 403);
      }
      Object data = [];
      if (path.endsWith('/konsultasi/1')) {
        data = {
          'status_queue': 'Terhubung',
          'connected_at': DateTime.now().toIso8601String(),
          'expires_at': expires,
          'chat_history': [
            {
              'sender': 'customer',
              'message': 'Keluhan Milo UX',
              'timestamp': DateTime.now().toIso8601String(),
            },
          ],
        };
      }
      if (path.endsWith('/profile')) {
        data = {
          'name': 'Demo UX',
          'email': 'ux@example.test',
          'created_at': '2026-01-01',
        };
      }
      if (path.endsWith('/pets')) {
        data = [
          {
            'id': 1,
            'name': 'Milo UX',
            'breed': 'Kucing',
            'age': '2',
            'gender': 'Jantan',
            'weight': '4',
          },
        ];
      }
      if (path.endsWith('/home')) {
        data = {
          'services': [
            {
              'id': 1,
              'title': 'Grooming Biasa',
              'desc': 'Paket grooming sintetis untuk replay UI.',
              'category': 'grooming',
              'price': 80000,
            },
          ],
          'booking_fees': {'food_per_day': 5000, 'delivery': 20000},
        };
      }
      return http.Response(
        jsonEncode({
          'success': true,
          'data': data,
          'has_active_boarding': false,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
}

class FieldFinder extends SerializableFinder {
  FieldFinder(this.index);
  final int index;
  @override
  String get finderType => 'ByFieldIndex';
  @override
  Map<String, String> serialize() => {...super.serialize(), 'index': '$index'};
}

class FieldFinderExtension extends FinderExtension {
  @override
  String get finderType => 'ByFieldIndex';
  @override
  SerializableFinder deserialize(
    Map<String, String> params,
    DeserializeFinderFactory finderFactory,
  ) => FieldFinder(int.parse(params['index']!));
  @override
  test.Finder createFinder(
    SerializableFinder finder,
    CreateFinderFactory finderFactory,
  ) => test.find.byType(TextFormField).at((finder as FieldFinder).index);
}
