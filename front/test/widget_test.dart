import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svezho/main.dart';
import 'package:svezho/l10n/app_text.dart';

void main() {
  testWidgets('Unconfigured app shows login and cannot submit', (tester) async {
    await tester.pumpWidget(const SvezhoApp());
    expect(find.text(T.appName), findsOneWidget);
    expect(find.text(T.configError), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, T.signIn),
    );
    expect(button.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}
