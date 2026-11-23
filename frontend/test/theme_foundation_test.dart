import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/components/cart_button.dart';
import 'package:shop_app/components/data_state.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/helper/display_format.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/theme.dart';
import 'package:shop_app/theme_tokens.dart';
import 'support/app_fonts.dart';
import 'support/auth_test_support.dart';
import 'widget_test.dart' show pumpApp, tapVisible;

double contrast(Color first, Color second) {
  final a = first.computeLuminance(), b = second.computeLuminance();
  return ((a > b ? a : b) + .05) / ((a > b ? b : a) + .05);
}

void main() {
  setUpAll(loadAppFonts);

  test('Every status pair and supporting text meets 4.5 to 1', () {
    const statuses = OrderStatusColors();
    for (final tone in OrderTone.values) {
      final ratio =
          contrast(statuses[tone].foreground, statuses[tone].background);
      debugPrint('${tone.name}: ${ratio.toStringAsFixed(2)}:1');
      expect(ratio, greaterThanOrEqualTo(4.5));
    }
    for (final background in [
      CampnesiaColors.surface,
      CampnesiaColors.panel,
      CampnesiaColors.border
    ]) {
      final ratio = contrast(CampnesiaColors.muted, background);
      debugPrint(
          'muted ${background.toARGB32().toRadixString(16)}: ${ratio.toStringAsFixed(2)}:1');
      expect(ratio, greaterThanOrEqualTo(4.5));
    }
    debugPrint(
        'primary: ${contrast(CampnesiaColors.surface, CampnesiaColors.primary).toStringAsFixed(2)}:1');
    expect(contrast(CampnesiaColors.surface, CampnesiaColors.primary),
        greaterThanOrEqualTo(4.5));
  });

  test(
      'Shared formatters handle date boundaries and WIB independently of device timezone',
      () {
    expect(rupiah(135000), 'Rp135.000');
    expect(dateRange(DateTime(2026, 11, 18), DateTime(2026, 11, 20)),
        '18–20 Nov 2026');
    expect(dateRange(DateTime(2026, 11, 18), DateTime(2026, 11, 18)),
        '18 Nov 2026');
    expect(dateRange(DateTime(2026, 11, 30), DateTime(2026, 12, 2)),
        '30 Nov 2026–2 Des 2026');
    expect(wibTime(DateTime.utc(2026, 11, 18, 13, 37)), '20.37 WIB');
    expect(wibDateTime(DateTime.utc(2026, 11, 18, 20, 37)),
        '19 Nov 2026, 03.37 WIB');
  });

  for (final scale in [1.3, 2.0]) {
    testWidgets('Navigation, cart badge and all icon targets at scale $scale',
        (tester) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester,
          auth: auth, textScale: scale, size: const Size(320, 844));
      final context = tester.element(find.byType(CartButton).first);
      final theme = Theme.of(context);
      for (final style in [
        theme.elevatedButtonTheme.style!,
        theme.filledButtonTheme.style!
      ]) {
        expect(style.backgroundColor!.resolve({}), CampnesiaColors.primary);
        expect(style.foregroundColor!.resolve({}), CampnesiaColors.surface);
        expect(style.backgroundColor!.resolve({WidgetState.disabled}),
            CampnesiaColors.border);
        expect(style.overlayColor!.resolve({WidgetState.pressed}),
            isNot(style.overlayColor!.resolve({})));
      }
      expect(theme.extension<CampnesiaLayout>()!.card, 20);
      expect(theme.extension<CampnesiaLayout>()!.control, 12);
      expect(Localizations.localeOf(context), const Locale('id', 'ID'));
      final state = context.read<GlobalState>();
      state.addToCart(
          product: demoProducts.first,
          quantity: 2,
          startDate: DateTime.now().add(const Duration(days: 1)),
          endDate: DateTime.now().add(const Duration(days: 2)));
      await tester.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byType(CartButton).first, matching: find.text('2')),
          findsOneWidget);
      for (final destination in ['Katalog', 'Pesanan', 'Profil', 'Beranda']) {
        expect(find.text(destination).hitTestable(), findsOneWidget);
        await tapVisible(tester, find.byTooltip(destination));
        expect(tester.takeException(), isNull);
      }
      for (final button
          in tester.widgetList<IconButton>(find.byType(IconButton))) {
        expect(button.tooltip, isNotEmpty);
      }
      for (final element in find.byType(IconButton).evaluate()) {
        final size = tester.getSize(find.byWidget(element.widget));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      await tapVisible(tester, find.byTooltip('Keranjang sewa'));
      expect(find.byType(CartScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Katalog'));
      expect(find.byType(CartButton), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(CartButton), matching: find.text('2')),
          findsOneWidget);
      await tapVisible(tester, find.byTooltip('Keranjang sewa'));
      expect(find.byType(CartScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byType(ProductCard).first);
      expect(find.byType(CartButton), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Keranjang sewa'));
      expect(find.byType(CartScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'Shared data states expose honest content and retry loading, error and recovery',
      (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme(tester.element(find.byType(View))),
        home: Scaffold(
            body: AppErrorState(
                message: 'Tidak ada koneksi.',
                onRetry: () {
                  calls++;
                  return calls == 1 ? pending.future : Future<void>.value();
                }))));
    expect(find.text('Tidak ada koneksi.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    expect(calls, 1);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull);
    expect(find.byType(AppLoadingState), findsOneWidget);
    pending.completeError(StateError('test'));
    await tester.pumpAndSettle();
    expect(find.text('Data belum dapat dimuat. Coba lagi.'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNotNull);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(AppLoadingState), findsNothing);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: AppEmptyState(
                icon: Icons.search_off,
                title: 'Belum ada data',
                description: 'Data akan tampil setelah tersedia.'))));
    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
  });
}
