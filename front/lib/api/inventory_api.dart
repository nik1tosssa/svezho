import '../models/product.dart';
import 'api_client.dart';

class InventoryApi {
  final ApiClient client;
  InventoryApi(this.client);

  Future<List<Product>> products({
    String search = '',
    String? status,
    String? zoneId,
    String sort = 'expires_at',
    bool includeEmpty = false,
  }) async {
    final result = <Product>[];
    // Fetch all pages so zone lists never silently omit products after the first page.
    for (var offset = 0; ; offset += 100) {
      final data =
          await client.request(
                'GET',
                '/products',
                query: {
                  'limit': '100',
                  'offset': '$offset',
                  'sort': sort,
                  'include_empty': '$includeEmpty',
                  if (search.trim().isNotEmpty) 'search': search.trim(),
                  'status': ?status,
                  'storage_zone_id': ?zoneId,
                },
              )
              as List;
      result.addAll(data.map((e) => Product.fromJson(e)));
      if (data.length < 100) return result;
    }
  }

  Future<List<StorageZone>> zones() async {
    final result = <StorageZone>[];
    for (var offset = 0; ; offset += 100) {
      final data =
          await client.request(
                'GET',
                '/storage-zones',
                query: {'limit': '100', 'offset': '$offset'},
              )
              as List;
      result.addAll(data.map((e) => StorageZone.fromJson(e)));
      if (data.length < 100) return result;
    }
  }

  Future<void> saveProduct(Map<String, dynamic> data, {String? id}) async =>
      await client.request(
        id == null ? 'POST' : 'PATCH',
        id == null ? '/products' : '/products/$id',
        body: data,
      );
  Future<void> deleteProduct(String id) async =>
      await client.request('DELETE', '/products/$id');
  Future<void> changeQuantity(
    String id,
    String action,
    String quantity,
    String? note,
  ) async => await client.request(
    'POST',
    '/products/$id/$action',
    body: {'quantity': quantity, if (note?.isNotEmpty ?? false) 'note': note},
  );
  Future<void> saveZone(String name, {String? id}) async =>
      await client.request(
        id == null ? 'POST' : 'PATCH',
        id == null ? '/storage-zones' : '/storage-zones/$id',
        body: {'name': name},
      );
  Future<void> deleteZone(String id) async =>
      await client.request('DELETE', '/storage-zones/$id');
  Future<List<ProductOperation>> operations(String id) async {
    final result = <ProductOperation>[];
    for (var offset = 0; ; offset += 100) {
      final data =
          await client.request(
                'GET',
                '/products/$id/operations',
                query: {'limit': '100', 'offset': '$offset'},
              )
              as List;
      result.addAll(data.map((e) => ProductOperation.fromJson(e)));
      if (data.length < 100) return result;
    }
  }
}
