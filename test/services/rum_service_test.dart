// test/services/rum_service_test.dart
import 'dart:convert';
import 'package:beauty_rosha/services/rum_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() => RumService.reset());
  tearDown(() => RumService.reset());

  test('1. reportStartup: POST /api/metrics/rum с platform=flutter', () async {
    final calls = <http.Request>[];
    RumService.setClient(
      MockClient((req) async {
        calls.add(req);
        return http.Response('{"success":true}', 200);
      }),
    );
    RumService.reportStartup(coldStartMs: 1234, ttfbMs: 200, firstFrameMs: 800);
    // дождаться fire-and-forget
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(calls.length, 1);
    expect(calls.first.url.path, '/api/metrics/rum');
    final body = jsonDecode(calls.first.body) as Map<String, dynamic>;
    expect(body['platform'], 'flutter');
    expect(body['metric'], 'startup');
    expect(body['cold_start_ms'], 1234);
    expect(body['ttfb_ms'], 200);
    expect(body['first_frame_ms'], 800);
  });

  test('2. reportStartup: 500 от backend → не падаем', () async {
    RumService.setClient(MockClient((_) async => http.Response('err', 500)));
    RumService.reportStartup(coldStartMs: 100);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // не должно бросать
  });

  test('3. reportStartup: timeout → не падаем', () async {
    RumService.setClient(
      MockClient((_) async {
        await Future<void>.delayed(const Duration(seconds: 10));
        return http.Response('ok', 200);
      }),
    );
    RumService.reportStartup(coldStartMs: 100);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // не должно бросать (timeout 3s, но fire-and-forget)
  });
}
