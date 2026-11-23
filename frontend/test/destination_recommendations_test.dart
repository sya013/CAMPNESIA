import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/product_api_service.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/home/components/destination_recommendations.dart';
import 'package:shop_app/theme.dart';

import 'support/app_fonts.dart';

Product equipment(int id, String name, List<String> destinations,
        {int stock = 4, String category = 'Peralatan Camping'}) =>
    Product(
      id: id,
      title: name,
      images: const [],
      colors: const [],
      price: 10000,
      description: '',
      stock: stock,
      category: category,
      recommendedFor: destinations,
    );

class RetryCatalog extends ProductApiService {
  bool shouldFail = true;

  @override
  Future<List<Product>> fetchProducts() async {
    if (shouldFail) {
      throw const AuthFailure('Koneksi terputus.');
    }
    return [
      equipment(1, 'Headlamp', ['gunung'])
    ];
  }
}

Future<void> pumpRecommendations(WidgetTester tester, GlobalState state,
    {double textScale = 1,
    Widget? home,
    Map<String, WidgetBuilder> routes = const {}}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: state,
    child: MaterialApp(
      routes: routes,
      home: home ??
          Builder(
            builder: (context) => Theme(
              data: AppTheme.lightTheme(context),
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: const Scaffold(
                  body: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: DestinationRecommendations(),
                    ),
                  ),
                ),
              ),
            ),
          ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  test('Product reads destinations and accepts older API responses', () {
    final json = <String, dynamic>{
      'id': 1,
      'name': 'Flysheet',
      'price_per_day': 12000,
      'stock': 4,
      'recommended_for': ['pantai', 'piknik'],
    };
    expect(Product.fromJson(json).recommendedFor, ['pantai', 'piknik']);
    json.remove('recommended_for');
    expect(Product.fromJson(json).recommendedFor, isEmpty);
  });

  testWidgets(
      'Destination choices filter products, expand and show empty state',
      (tester) async {
    final state = GlobalState(initialProducts: [
      for (var id = 1; id <= 6; id++)
        equipment(id, 'Alat gunung $id', ['gunung']),
      equipment(7, 'Flysheet', ['gunung', 'pantai']),
      equipment(8, 'Kursi pantai', ['pantai']),
      equipment(9, 'Alat habis', ['pantai'], stock: 0),
    ]);
    addTearDown(state.dispose);
    await pumpRecommendations(tester, state);
    expect(find.byType(ProductCard), findsNWidgets(4));
    final expand = find.text('Lihat semua rekomendasi Gunung');
    await tester.ensureVisible(expand);
    await tester.tap(expand);
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsNWidgets(7));

    await tester.ensureVisible(find.text('Pantai'));
    await tester.tap(find.text('Pantai'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsNWidgets(2));
    expect(find.text('Flysheet'), findsOneWidget);
    expect(find.text('Kursi pantai'), findsOneWidget);
    expect(find.text('Alat habis'), findsNothing);

    await tester.tap(find.text('Piknik'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsNothing);
    expect(find.text('Belum ada rekomendasi untuk Piknik'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Recommendations reflow at double text size on a narrow screen',
      (tester) async {
    final state = GlobalState(initialProducts: [
      equipment(1, 'Sleeping Bag Ultralight', ['gunung']),
    ]);
    addTearDown(state.dispose);
    await pumpRecommendations(tester, state, textScale: 2);
    await tester.ensureVisible(find.text('Pantai'));
    await tester.tap(find.text('Pantai'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada rekomendasi untuk Pantai'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A failed catalog request can be retried from recommendations',
      (tester) async {
    final api = RetryCatalog();
    final state = GlobalState(productApiService: api);
    addTearDown(state.dispose);
    await state.loadProducts();
    final errorMessage = state.productsError!;
    await pumpRecommendations(tester, state);
    expect(find.text(errorMessage), findsOneWidget);
    api.shouldFail = false;
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Headlamp'), findsOneWidget);
    expect(find.text(errorMessage), findsNothing);
  });
}
