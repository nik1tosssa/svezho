import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:svezho/api/api_client.dart';
import 'package:svezho/api/inventory_api.dart';
import 'package:svezho/controllers/inventory_controller.dart';
import 'package:svezho/l10n/app_text.dart';
import 'package:svezho/screens/products_screen.dart';
import 'package:svezho/screens/zones_screen.dart';
import 'package:svezho/theme/app_theme.dart';
import 'package:svezho/widgets/common.dart';

void main() {
  testWidgets('Mobile products, zones and form render without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    if (Platform.environment['CAPTURE_UI'] == '1') {
      final font = File('/System/Library/Fonts/Supplemental/Arial.ttf');
      if (font.existsSync()) {
        for (final family in ['Arial', 'Roboto']) {
          final loader = FontLoader(family)
            ..addFont(
              Future.value(ByteData.sublistView(font.readAsBytesSync())),
            );
          await loader.load();
        }
      }
      final packages =
          jsonDecode(
                File('.dart_tool/package_config.json').readAsStringSync(),
              )['packages']
              as List;
      final root =
          packages.firstWhere((p) => p['name'] == 'flutter')['rootUri']
              as String;
      final icons = File.fromUri(
        Uri.parse('$root/').resolve(
          '../../bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        ),
      );
      if (icons.existsSync()) {
        final loader = FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
        await loader.load();
      }
    }
    final zones = [
      {'id': 'z1', 'name': 'Морозилка', 'product_count': 1},
      {'id': 'z2', 'name': 'Верхняя полка', 'product_count': 1},
      {'id': 'z3', 'name': 'Средняя полка', 'product_count': 1},
    ];
    final products = [
      {
        'id': 'one',
        'name': 'Рыбное филе',
        'quantity': '500',
        'unit': 'g',
        'status': 'expired',
        'storage_zone_id': 'z1',
        'expires_at': '2026-12-01',
      },
      {
        'id': 'two',
        'name': 'Йогурт греческий',
        'quantity': '2',
        'unit': 'pcs',
        'status': 'expiring',
        'storage_zone_id': 'z2',
        'expires_at': '2026-12-03',
      },
      {
        'id': 'three',
        'name': 'Сыр',
        'quantity': '300',
        'unit': 'g',
        'status': 'fresh',
        'storage_zone_id': 'z3',
        'expires_at': '2026-12-15',
      },
    ];
    final client = ApiClient(
      baseUrl: 'http://localhost/api/v1',
      token: () => 'test',
      client: MockClient(
        (r) async => http.Response(
          jsonEncode(r.url.path.endsWith('storage-zones') ? zones : products),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    final controller = InventoryController(InventoryApi(client));
    await controller.refresh();
    final captureKey = GlobalKey();
    Widget page(Widget child) => MaterialApp(
      theme: appTheme(),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: RepaintBoundary(
        key: captureKey,
        child: Scaffold(
          appBar: AppBar(title: const Brand()),
          body: child,
          bottomNavigationBar: NavigationBar(
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.shopping_basket_outlined),
                label: T.products,
              ),
              NavigationDestination(
                icon: Icon(Icons.kitchen_outlined),
                label: T.shelves,
              ),
            ],
          ),
        ),
      ),
    );
    Future<void> capture(String name) async {
      if (Platform.environment['CAPTURE_UI'] != '1') return;
      final boundary =
          captureKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = boundary.toImageSync(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('.dart_tool/previews').create(recursive: true);
        await File(
          '.dart_tool/previews/$name.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await tester.pumpWidget(page(ProductsScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('Рыбное филе'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture('products-mobile');
    await tester.tap(find.text(T.addProduct));
    await tester.pumpAndSettle();
    expect(find.text(T.newProduct), findsOneWidget);
    expect(find.text(T.required), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.pumpWidget(page(ZonesScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('Морозилка'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture('zones-mobile');
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpWidget(
      page(
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ProductsScreen(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await capture('products-desktop');
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    client.close();
  });
}
