import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:svezho/api/registration_api.dart';
import 'package:svezho/controllers/registration_controller.dart';
import 'package:svezho/l10n/app_text.dart';
import 'package:svezho/screens/registration_screen.dart';

void main() {
  test(
    'Registration checks occupancy and passes passwords without strength rules',
    () async {
      var created = false;
      final controller = RegistrationController(
        RegistrationApi(
          client: MockClient((r) async {
            if (r.method == 'POST') {
              final body = jsonDecode(r.body);
              expect(body['login'], 'newuser');
              expect(body['password'], 'demo');
              expect(body['password_confirm'], 'demo');
              created = true;
              return http.Response('{}', 201);
            }
            return http.Response('{"available":true}', 200);
          }),
        ),
      );
      controller.setLogin('NewUser');
      expect(await controller.submit('demo', 'demo'), isTrue);
      expect(created, isTrue);
      controller.dispose();
    },
  );

  test('Taken login and password mismatch block registration', () async {
    final controller = RegistrationController(
      RegistrationApi(
        client: MockClient((r) async {
          expect(r.method, 'GET');
          return http.Response('{"available":false}', 200);
        }),
      ),
    );
    controller.setLogin('taken');
    expect(await controller.submit('simple', 'different'), isFalse);
    expect(controller.error, T.passwordsMismatch);
    expect(await controller.submit('simple', 'simple'), isFalse);
    expect(controller.error, T.loginTaken);
    controller.dispose();
  });

  testWidgets(
    'Short registration contains exactly three fields and shows password mismatch',
    (tester) async {
      final api = RegistrationApi(
        client: MockClient(
          (_) async => http.Response('{"available":true}', 200),
        ),
      );
      await tester.pumpWidget(MaterialApp(home: RegistrationScreen(api: api)));
      expect(find.byType(TextFormField), findsNWidgets(3));
      await tester.enterText(find.byType(TextFormField).at(0), 'newuser');
      await tester.enterText(find.byType(TextFormField).at(1), 'demo');
      await tester.enterText(find.byType(TextFormField).at(2), 'other');
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, T.createAccount),
      );
      await tester.tap(find.widgetWithText(FilledButton, T.createAccount));
      await tester.pumpAndSettle();
      expect(find.text(T.passwordsMismatch), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
