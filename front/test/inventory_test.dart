import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:svezho/api/api_client.dart';
import 'package:svezho/api/inventory_api.dart';
import 'package:svezho/controllers/inventory_controller.dart';
import 'package:svezho/controllers/product_form_controller.dart';
import 'package:svezho/l10n/app_text.dart';

void main() {
  test('API passes user token and encodes filters; loads every page', () async {
    var calls = 0;
    final client = ApiClient(
      baseUrl: 'http://localhost/api/v1',
      token: () => 'user-token',
      client: MockClient((request) async {
        calls++;
        expect(request.headers['Authorization'], 'Bearer user-token');
        expect(request.url.queryParameters['search'], 'Молоко & сыр');
        final count = calls == 1 ? 100 : 1;
        return http.Response(
          jsonEncode(
            List.generate(
              count,
              (i) => {
                'id': '$calls-$i',
                'name': 'Молоко',
                'quantity': '0.125',
                'unit': 'kg',
                'status': 'no_expiry',
                'storage_zone_id': null,
                'expires_at': null,
              },
            ),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    final products = await InventoryApi(
      client,
    ).products(search: 'Молоко & сыр');
    expect(products.length, 101);
    expect(products.first.quantity, .125);
    client.close();
  });

  test(
    'Unauthenticated requests are not sent; conflicts are localized',
    () async {
      final missing = ApiClient(
        baseUrl: 'http://localhost',
        token: () => null,
        client: MockClient((_) async => throw StateError('must not send')),
      );
      await expectLater(
        missing.request('GET', '/products'),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
      );
      missing.close();
      final conflict = ApiClient(
        baseUrl: 'http://localhost',
        token: () => 'token',
        client: MockClient(
          (_) async =>
              http.Response('{"detail":"secret database internals"}', 409),
        ),
      );
      await expectLater(
        conflict.request('DELETE', '/storage-zones/1'),
        throwsA(
          isA<ApiException>().having((e) => e.message, 'message', T.conflict),
        ),
      );
      conflict.close();
    },
  );

  test(
    'Product form validates precision and whole pieces; sends normalized data',
    () async {
      Map<String, dynamic>? sent;
      final client = ApiClient(
        baseUrl: 'http://localhost',
        token: () => 'token',
        client: MockClient((request) async {
          if (request.method == 'POST') sent = jsonDecode(request.body);
          return http.Response(
            request.method == 'POST' ? '{}' : '[]',
            request.method == 'POST' ? 201 : 200,
          );
        }),
      );
      final inventory = InventoryController(InventoryApi(client));
      final form = ProductFormController(inventory);
      expect(form.validateQuantity('1.5'), T.wholePieces);
      expect(form.validateQuantity('0'), T.quantityError);
      expect(form.validateQuantity('NaN'), T.quantityError);
      form.setUnit('kg');
      expect(form.validateQuantity('0.0001'), T.quantityError);
      expect(form.validateQuantity('0,125'), isNull);
      form.name = '  Сыр  ';
      form.quantity = '0,125';
      form.setDate(DateTime(2026, 12, 10));
      expect(await form.save(), isTrue);
      expect(sent, {
        'name': 'Сыр',
        'quantity': '0.125',
        'unit': 'kg',
        'storage_zone_id': null,
        'expires_at': '2026-12-10',
      });
      form.dispose();
      inventory.dispose();
      client.close();
    },
  );
}
