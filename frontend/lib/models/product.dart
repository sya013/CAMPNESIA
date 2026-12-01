import 'package:flutter/material.dart';

class Product {
  final int id;
  final String title, description;
  final List<String> images;
  final List<Color> colors;
  final double rating, price;
  final bool isFavourite, isPopular;
  final String category;
  final int stock;
  final int totalRented;
  final DateTime? createdAt;
  final List<String> recommendedFor;

  Product({
    required this.id,
    required this.images,
    required this.colors,
    this.rating = 0.0,
    this.isFavourite = false,
    this.isPopular = false,
    required this.title,
    required this.price,
    required this.description,
    this.category = 'Peralatan Camping',
    this.stock = 0,
    this.totalRented = 0,
    this.createdAt,
    this.recommendedFor = const [],
  });

  bool get isAvailable => stock > 0;
  bool get isRecommended => recommendedFor.isNotEmpty;

  factory Product.fromJson(Map<String, dynamic> json) {
    final imageUrl = json['image_url'];
    final categoryData = json['category'];
    final totalRented = (json['total_rented'] as num?)?.toInt() ?? 0;
    final createdAtRaw = json['created_at'];

    return Product(
      id: (json['id'] as num).toInt(),
      title: json['name'] as String,
      description: (json['description'] as String?) ?? '',
      price: (json['price_per_day'] as num).toDouble(),
      stock: (json['stock'] as num).toInt(),
      totalRented: totalRented,
      isPopular: totalRented > 0,
      createdAt: createdAtRaw is String
          ? DateTime.tryParse(createdAtRaw)
          : null,
      recommendedFor:
          (json['recommended_for'] as List?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const [],
      category: categoryData is Map<String, dynamic>
          ? ((categoryData['name'] as String?) ?? 'Peralatan Camping')
          : 'Peralatan Camping',
      images: imageUrl is String && imageUrl.isNotEmpty
          ? [imageUrl]
          : const <String>[],
      colors: const <Color>[],
    );
  }
}

const String description =
    'Perlengkapan camping berkualitas untuk menemani kegiatan alam Anda.';

// Demo catalog data for CAMPNESIA. Prices are daily rental rates.
List<Product> demoProducts = [
  Product(
    id: 1,
    images: [
      'https://images.unsplash.com/photo-1722607731903-8acef3480796?auto=format&fit=crop&w=900&q=80',
    ],
    colors: [const Color(0xFFF6625E), const Color(0xFF836DB8)],
    title: 'Tenda Camping 4 Orang',
    category: 'Tenda',
    price: 75000,
    stock: 8,
    totalRented: 18,
    recommendedFor: const ['gunung', 'pantai'],
    description: 'Tenda dome tahan air dengan kapasitas hingga empat orang.',
    rating: 4.8,
    isFavourite: true,
    isPopular: true,
  ),
  Product(
    id: 2,
    images: [
      'https://images.unsplash.com/photo-1721804979141-fe6c884b690b?auto=format&fit=crop&w=900&q=80',
    ],
    colors: [const Color(0xFFDECB9C), Colors.white],
    title: 'Carrier Gunung 60L',
    category: 'Carrier',
    price: 45000,
    stock: 12,
    totalRented: 14,
    recommendedFor: const ['gunung'],
    description: 'Carrier ergonomis 60 liter untuk perjalanan mendaki.',
    rating: 4.6,
    isPopular: true,
  ),
  Product(
    id: 3,
    images: [
      'https://images.unsplash.com/photo-1698731048404-1c12d7189e48?auto=format&fit=crop&w=900&q=80',
    ],
    colors: [const Color(0xFFF6625E), const Color(0xFF836DB8)],
    title: 'Sleeping Bag',
    category: 'Perlengkapan Tidur',
    price: 25000,
    stock: 15,
    totalRented: 11,
    recommendedFor: const ['gunung'],
    description: 'Kantong tidur hangat dan ringan untuk berkemah.',
    rating: 4.5,
    isFavourite: true,
    isPopular: true,
  ),
  Product(
    id: 4,
    images: [
      'https://images.unsplash.com/photo-1768146336032-c1ead0b55d34?auto=format&fit=crop&w=900&q=80',
    ],
    colors: [const Color(0xFF836DB8), Colors.white],
    title: 'Kompor Portable',
    category: 'Aksesori',
    price: 30000,
    stock: 6,
    totalRented: 9,
    recommendedFor: const ['gunung', 'piknik'],
    description: 'Kompor gas portable ringkas untuk kebutuhan memasak di alam.',
    rating: 4.4,
    isFavourite: true,
  ),
];
