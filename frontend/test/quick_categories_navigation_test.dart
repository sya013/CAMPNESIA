import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/components/quick_categories.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/camping_guide/camping_guide_screen.dart';
import 'package:shop_app/screens/favorite/favorite_screen.dart';
import 'package:shop_app/screens/popular_destinations/popular_destinations_screen.dart';
import 'package:shop_app/screens/products/products_screen.dart';

import 'support/app_fonts.dart';
import 'support/auth_test_support.dart';
import 'widget_test.dart' show pumpApp, tapVisible;

void main() {
  setUpAll(loadAppFonts);

  final destinations = <String, Type>{
    'Camping\nGround': PopularDestinationsScreen,
    'Rental\nAlat': ProductsScreen,
    'Panduan\nCamping': CampingGuideScreen,
    'Wishlist': FavoriteScreen,
  };

  for (final entry in destinations.entries) {
    testWidgets('${entry.key} opens its destination from Home', (tester) async {
      final auth = await testAuth();
      addTearDown(auth.dispose);
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      await pumpApp(tester, auth: auth);
      await tapVisible(tester, find.descendant(
        of: find.byType(QuickCategories),
        matching: find.text(entry.key),
      ));
      expect(find.byType(entry.value), findsOneWidget);
      expect(find.textContaining('Kategori dipilih:'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Wishlist supports saving and removing a product', (tester) async {
    final state = GlobalState(initialProducts: demoProducts);
    addTearDown(state.dispose);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: const MaterialApp(home: FavoriteScreen()),
    ));
    expect(find.text('Wishlist masih kosong'), findsOneWidget);
    state.toggleWishlist(demoProducts.first);
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus dari Wishlist'));
    await tester.pumpAndSettle();
    expect(find.text('Wishlist masih kosong'), findsOneWidget);
    expect(state.wishlist, isEmpty);
  });

  test('Wishlist is cleared when the session changes', () async {
    final auth = await testAuth();
    addTearDown(auth.dispose);
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    final state = GlobalState();
    addTearDown(state.dispose);
    state.setSessionUser(auth.user);
    state.toggleWishlist(demoProducts.first);
    expect(state.wishlist, hasLength(1));
    state.setSessionUser(null);
    expect(state.wishlist, isEmpty);
  });
}
