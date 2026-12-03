import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:svezho/api/api_client.dart';
import 'package:svezho/api/registration_api.dart';
import 'package:svezho/controllers/connection_controller.dart';
import 'package:svezho/l10n/app_text.dart';
import 'package:svezho/widgets/common.dart';
import 'package:svezho/widgets/connection_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Accepts only IPv4:port and rejects URLs, paths and invalid ranges', () {
    expect(ConnectionController.validate('192.168.1.229:8000'), isNull);
    for (final value in [
      '',
      '192.168.1.256:8000',
      '192.168.1.1:0',
      '192.168.1.1:65536',
      'http://192.168.1.1:8000',
      '192.168.1.1:8000/api/v1',
      'localhost:8000',
      '192.168.1.1',
    ]) {
      expect(ConnectionController.validate(value), T.invalidServerAddress);
    }
  });

  test(
    'Successful probe sends no token and persists address across restart',
    () async {
      final controller = ConnectionController(
        client: MockClient((r) async {
          expect(r.url.toString(), 'http://192.168.1.229:8000/api/v1/health');
          expect(r.headers.containsKey('Authorization'), isFalse);
          return http.Response('{"status":"ok"}', 200);
        }),
      );
      expect(await controller.connect(' 192.168.1.229:8000 '), isTrue);
      final restored = ConnectionController();
      await restored.load();
      expect(restored.baseUrl, 'http://192.168.1.229:8000/api/v1');
      controller.dispose();
      restored.dispose();
    },
  );

  test(
    'Failed probe preserves previous address and never saves candidate',
    () async {
      SharedPreferences.setMockInitialValues({
        ConnectionController.preferenceKey: '192.168.1.2:8000',
      });
      final controller = ConnectionController(
        client: MockClient(
          (_) async =>
              http.Response(jsonEncode({'status': 'wrong-service'}), 200),
        ),
      );
      await controller.load();
      expect(await controller.connect('192.168.1.229:8000'), isFalse);
      expect(controller.address, '192.168.1.2:8000');
      expect(controller.error, T.serverCheckFailed);
      expect(controller.busy, isFalse);
      final restored = ConnectionController();
      await restored.load();
      expect(restored.address, '192.168.1.2:8000');
      controller.dispose();
      restored.dispose();
    },
  );

  test(
    'Existing API and registration clients use changed endpoint without restart',
    () async {
      final settings = ConnectionController.instance;
      final previous = settings.address;
      final api = ApiClient(
        token: () => 'token',
        client: MockClient((r) async {
          expect(r.url.host, '192.168.1.3');
          return http.Response('[]', 200);
        }),
      );
      final registration = RegistrationApi(
        client: MockClient((r) async {
          expect(r.url.host, '192.168.1.3');
          return http.Response('{"available":true}', 200);
        }),
      );
      settings.address = '192.168.1.3:8000';
      try {
        await api.request('GET', '/products');
        expect(await registration.available('newuser'), isTrue);
      } finally {
        settings.address = previous;
        api.close();
        registration.close();
      }
    },
  );

  testWidgets(
    'Retry notice exposes direct connection and dialog validates input',
    (tester) async {
      final controller = ConnectionController(
        client: MockClient((_) async => http.Response('{"status":"ok"}', 200)),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ErrorNotice(T.networkError, retry: () {})),
        ),
      );
      expect(find.text(T.retry), findsOneWidget);
      expect(find.text(T.directConnection), findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ConnectionDialog(controller: controller)),
        ),
      );
      await tester.enterText(find.byType(TextFormField), '999.1.1.1:80');
      await tester.tap(find.text(T.connect));
      await tester.pump();
      expect(find.text(T.invalidServerAddress), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );
}
