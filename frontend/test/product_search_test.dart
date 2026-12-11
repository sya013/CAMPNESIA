import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/product.dart';

void main() {
  test('Home and catalog search descriptions and categories consistently', () {
    final backpack = Product(
      id: 1,
      title: 'Backpack 18 L Eiger',
      category: 'Backpack',
      description: 'Perlengkapan untuk perjalanan camping.',
      price: 17000,
      images: const [],
      colors: const [],
      stock: 4,
    );
    final bag = Product(
      id: 2,
      title: 'Carrier Gunung 35 L',
      category: 'Carrier',
      description: '',
      price: 20000,
      images: const [],
      colors: const [],
      stock: 2,
    );
    final tent = Product(
      id: 3,
      title: 'Tenda',
      category: 'Tenda',
      description: 'Kapasitas empat orang, dilengkapi tas dan bisa dibawa dalam carrier.',
      price: 50000,
      images: const [],
      colors: const [],
      stock: 2,
    );
    final state = GlobalState(initialProducts: [backpack, bag, tent]);
    addTearDown(state.dispose);
    state.setSearchQuery(' TAS ');
    expect(state.searchProducts(' TAS '), [backpack, bag]);
    expect(state.searchProducts('tas').length, 2);
    expect(state.filteredProducts, state.searchProducts('tas'));
    expect(state.filterProducts([bag, tent]), [bag]);
    expect(state.searchProducts('tas gunung'), [bag]);
    expect(state.searchProducts('carrier'), [bag]);
    state.setSelectedCategory('Backpack');
    expect(state.filteredProducts, [backpack]);
    expect(state.searchProducts('tidak ditemukan'), isEmpty);
  });
}
