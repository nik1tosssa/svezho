import 'dart:async';
import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../api/inventory_api.dart';
import '../l10n/app_text.dart';
import '../models/product.dart';

class InventoryController extends ChangeNotifier {
  final InventoryApi api;
  InventoryController(this.api);
  List<Product> products = [], zoneProducts = [];
  List<StorageZone> zones = [];
  bool loading = false, saving = false;
  String? error, status, zoneId;
  String search = '', sort = 'expires_at';
  bool includeEmpty = false;
  Timer? _debounce;
  int _revision = 0;
  bool _disposed = false;

  String zoneName(String? id) =>
      zones.where((zone) => zone.id == id).firstOrNull?.name ?? T.noZone;
  void setSearch(String value) {
    search = value;
    _debounce?.cancel();
    // Invalidate in-flight requests immediately, before the next debounced request.
    _revision++;
    _debounce = Timer(const Duration(milliseconds: 350), refresh);
  }

  Future<void> refresh() async {
    final revision = ++_revision;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        api.products(
          search: search,
          status: status,
          zoneId: zoneId,
          sort: sort,
          includeEmpty: includeEmpty,
        ),
        api.zones(),
        api.products(includeEmpty: true),
      ]);
      if (_disposed || revision != _revision) return;
      products = results[0] as List<Product>;
      zones = results[1] as List<StorageZone>;
      zoneProducts = results[2] as List<Product>;
    } catch (e) {
      if (!_disposed && revision == _revision) {
        error = e is ApiException ? e.message : T.genericError;
      }
    } finally {
      if (!_disposed && revision == _revision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> mutate(Future<void> Function() action) async {
    if (saving) return false;
    saving = true;
    error = null;
    notifyListeners();
    try {
      await action();
      await refresh();
      return true;
    } catch (e) {
      error = e is ApiException ? e.message : T.genericError;
      return false;
    } finally {
      saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<List<ProductOperation>> operations(String id) => api.operations(id);

  Future<bool> saveProduct(Map<String, dynamic> values, {String? id}) =>
      mutate(() => api.saveProduct(values, id: id));
  Future<bool> removeProduct(String id) => mutate(() => api.deleteProduct(id));
  Future<bool> changeQuantity(
    String id,
    String action,
    String quantity,
    String? note,
  ) => mutate(() => api.changeQuantity(id, action, quantity, note));
  Future<bool> saveZone(String name, {String? id}) =>
      mutate(() => api.saveZone(name, id: id));
  Future<bool> removeZone(String id) => mutate(() async {
    await api.deleteZone(id);
    if (zoneId == id) zoneId = null;
  });
  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
