class Product {
  final String id, name, unit, status;
  final String? zoneId;
  final double quantity;
  final DateTime? expiresAt;
  Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.status,
    required this.quantity,
    this.zoneId,
    this.expiresAt,
  });
  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'],
    name: json['name'],
    unit: json['unit'],
    status: json['status'],
    quantity: double.parse(json['quantity'].toString()),
    zoneId: json['storage_zone_id'],
    expiresAt: json['expires_at'] == null
        ? null
        : DateTime.parse(json['expires_at']),
  );
}

class StorageZone {
  final String id, name;
  final int productCount;
  StorageZone({required this.id, required this.name, this.productCount = 0});
  factory StorageZone.fromJson(Map<String, dynamic> json) => StorageZone(
    id: json['id'],
    name: json['name'],
    productCount: json['product_count'],
  );
}

class ProductOperation {
  final String type;
  final double before, after;
  final DateTime createdAt;
  final String? note;
  ProductOperation.fromJson(Map<String, dynamic> json)
    : type = json['operation_type'],
      before = double.parse(json['quantity_before'].toString()),
      after = double.parse(json['quantity_after'].toString()),
      createdAt = DateTime.parse(json['created_at']),
      note = json['note'];
}
