import 'package:flutter/foundation.dart';
import '../l10n/app_text.dart';
import '../models/product.dart';
import 'inventory_controller.dart';

class ProductFormController extends ChangeNotifier {
  final InventoryController inventory;
  final Product? product;
  String name, quantity, unit;
  String? zoneId, error;
  DateTime? expiresAt;
  bool busy = false;
  ProductFormController(this.inventory, {this.product, String? initialZone})
    : name = product?.name ?? '',
      quantity = T.amount(product?.quantity ?? 1),
      unit = product?.unit ?? 'pcs',
      zoneId = product?.zoneId ?? initialZone,
      expiresAt = product?.expiresAt;

  void setUnit(String value) {
    unit = value;
    notifyListeners();
  }

  void setDate(DateTime? value) {
    expiresAt = value;
    notifyListeners();
  }

  void setZone(String? value) {
    zoneId = value;
    notifyListeners();
  }

  String? validateQuantity(String? value) {
    final normalized = (value ?? '').replaceAll(',', '.');
    final n = double.tryParse(normalized);
    if (n == null ||
        !n.isFinite ||
        n < 0 ||
        (product == null && n == 0) ||
        n > 999999999.999 ||
        !RegExp(r'^\d+(\.\d{1,3})?$').hasMatch(normalized)) {
      return T.quantityError;
    }
    if (unit == 'pcs' && n != n.roundToDouble()) return T.wholePieces;
    return null;
  }

  Future<bool> save() async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    final success = await inventory.saveProduct({
      'name': name.trim(),
      'quantity': quantity.replaceAll(',', '.'),
      'unit': unit,
      'storage_zone_id': zoneId,
      'expires_at': expiresAt?.toIso8601String().split('T').first,
    }, id: product?.id);
    error = success ? null : inventory.error;
    busy = false;
    notifyListeners();
    return success;
  }
}
