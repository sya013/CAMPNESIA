import 'product.dart';

class RentalPackageItem {
  final Product product;
  final int quantity;
  final int subtotalPerDay;

  const RentalPackageItem({
    required this.product,
    required this.quantity,
    required this.subtotalPerDay,
  });

  factory RentalPackageItem.fromJson(Map<String, dynamic> json) {
    return RentalPackageItem(
      product: Product.fromJson(
        Map<String, dynamic>.from(json['product'] as Map),
      ),
      quantity: (json['quantity'] as num).toInt(),
      subtotalPerDay: (json['subtotal_per_day'] as num).toInt(),
    );
  }
}

class RentalPackage {
  final int id;
  final String name;
  final String slug;
  final String description;
  final int capacity;
  final String? image;
  final int pricePerDay;
  final int totalItems;
  final bool isActive;
  final List<RentalPackageItem> items;

  const RentalPackage({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.capacity,
    required this.image,
    required this.pricePerDay,
    required this.totalItems,
    required this.isActive,
    required this.items,
  });

  factory RentalPackage.fromJson(Map<String, dynamic> json) {
    return RentalPackage(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      slug: json['slug'] as String,
      description: json['description'] as String? ?? '',
      capacity: (json['capacity'] as num).toInt(),
      image: json['image'] as String?,
      pricePerDay: (json['price_per_day'] as num).toInt(),
      totalItems: (json['total_items'] as num).toInt(),
      isActive: json['is_active'] == true,
      items: (json['items'] as List<dynamic>? ?? [])
          .map(
            (item) => RentalPackageItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }

  int calculateRentalDays(DateTime startDate, DateTime endDate) {
    final start = DateTime.utc(startDate.year, startDate.month, startDate.day);

    final end = DateTime.utc(endDate.year, endDate.month, endDate.day);

    if (end.isBefore(start)) {
      throw ArgumentError('Tanggal selesai tidak boleh sebelum tanggal mulai.');
    }

    return end.difference(start).inDays + 1;
  }

  int calculateTotalPrice(
    DateTime startDate,
    DateTime endDate, {
    int packageQuantity = 1,
  }) {
    if (packageQuantity < 1) {
      throw ArgumentError('Jumlah paket minimal satu.');
    }

    return pricePerDay *
        calculateRentalDays(startDate, endDate) *
        packageQuantity;
  }

  String? get displayImage {
    if (image != null && image!.isNotEmpty) {
      return image;
    }

    for (final item in items) {
      if (item.product.images.isNotEmpty) {
        return item.product.images.first;
      }
    }

    return null;
  }
}
