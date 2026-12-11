import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/components/payment_notifications.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/screens/orders/order_detail_screen.dart';

import 'laravel_contract_test.dart' show orderJson;
import 'support/app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Payment notification opens its order and is marked read', (
    tester,
  ) async {
    var read = false;
    final repo = ApiAuthRepository(
      client: MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/read')) {
          expect(request.method, 'PATCH');
          read = true;
          return http.Response('{}', 200);
        }
        if (path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 'notification-1',
                  'order_id': '1',
                  'title': 'DP diterima',
                  'message': 'Sisa pembayaran Rp225.000.',
                  'is_read': false,
                },
              ],
              'links': {'next': null},
            }),
            200,
          );
        }
        final order = {
          ...orderJson(status: 'confirmed'),
          'payment_option': 'deposit_50',
          'payment_status': 'partial',
          'paid_amount': 225000,
          'can_pay': true,
        };
        return http.Response(
          jsonEncode(
            path.endsWith('/orders')
                ? {
                    'data': [order],
                    'meta': {'last_page': 1},
                  }
                : {'data': order},
          ),
          200,
        );
      }),
    );
    final state = GlobalState(rentalRepository: repo)
      ..setSessionUser(
        const AuthUser(
          id: 9,
          name: 'Ayu',
          email: 'ayu@example.test',
          phone: '081234567890',
        ),
      );
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: PaymentNotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DP diterima'), findsOneWidget);
    await tester.tap(find.text('DP diterima'));
    await tester.pumpAndSettle();
    expect(read, isTrue);
    expect(find.byType(OrderDetailScreen), findsOneWidget);
    expect(find.text('DP diterima, menunggu pelunasan'), findsOneWidget);
    expect(find.text('Kirim bukti pelunasan'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Notification inbox shows retry after an API failure', (
    tester,
  ) async {
    var failing = true;
    final repo = ApiAuthRepository(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/orders')) {
          return http.Response('{"data":[],"meta":{"last_page":1}}', 200);
        }
        return failing
            ? http.Response('{}', 503)
            : http.Response('{"data":[],"links":{"next":null}}', 200);
      }),
    );
    final state = GlobalState(rentalRepository: repo)
      ..setSessionUser(
        const AuthUser(
          id: 9,
          name: 'Ayu',
          email: 'ayu@example.test',
          phone: '081234567890',
        ),
      );
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: PaymentNotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada notifikasi.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
