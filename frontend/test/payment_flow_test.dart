import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'support/app_fonts.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/screens/orders/order_detail_screen.dart';
import 'package:shop_app/theme.dart';

import 'laravel_contract_test.dart' show orderJson;

Map<String, dynamic> paymentOrder(String status, {int paid = 0}) => {
  ...orderJson(),
  'paid_amount': paid,
  'payment_status': status == 'rejected' ? 'unpaid' : status,
  'can_pay': ['unpaid', 'partial', 'rejected'].contains(status),
  'bank': {
    'bank_name': 'BCA',
    'account_number': '0001234567',
    'account_holder': 'CAMPNESIA RENTAL',
    'is_demo': true,
  },
  'payments': <Map<String, dynamic>>[
    if (status == 'rejected')
      {
        'id': 1,
        'amount': 225000,
        'status': 'rejected',
        'is_demo': true,
        'created_at': '2026-11-12T10:00:00Z',
        'review_note': 'Nominal belum terbaca.',
      },
  ],
};

void main() {
  setUpAll(() async {
    await loadAppFonts();
  });

  test('Only verified payment amounts reduce the balance and status guides the next action', () {
    final review = Order.fromApi(paymentOrder('review'));
    expect(review.remainingAmount, 450000);
    expect(review.customerStatus, 'Menunggu verifikasi admin');
    expect(review.canPay, isFalse);
    final partial = Order.fromApi(paymentOrder('partial', paid: 225000));
    expect(partial.remainingAmount, 225000);
    expect(partial.customerStatus, 'DP diterima, menunggu pelunasan');
    final paid = Order.fromApi(paymentOrder('paid', paid: 450000));
    expect(paid.remainingAmount, 0);
    expect(paid.customerStatus, 'Pembayaran lunas');
  });

  test(
    'DP and settlement keep the same order and use stage-specific actions',
    () {
      final deposit = Order.fromApi({
        ...paymentOrder('unpaid'),
        'payment_option': 'deposit_50',
        'minimum_payment': 225000,
      });
      expect(deposit.amountDueNow, 225000);
      expect(deposit.proofLabel, 'Kirim bukti DP');
      expect(deposit.customerStatus, 'Menunggu pembayaran DP');
      final review = Order.fromApi({
        ...paymentOrder('review'),
        'payment_option': 'deposit_50',
      });
      expect(review.customerStatus, 'Menunggu verifikasi DP');
      expect(review.canSubmitProof, isFalse);
      final settlement = Order.fromApi({
        ...paymentOrder('partial', paid: 225000),
        'payment_option': 'deposit_50',
      });
      expect(settlement.id, deposit.id);
      expect(settlement.amountDueNow, 225000);
      expect(settlement.proofLabel, 'Kirim bukti pelunasan');
      final settling = Order.fromApi({
        ...paymentOrder('review', paid: 225000),
        'payment_option': 'deposit_50',
      });
      expect(settling.customerStatus, 'Menunggu verifikasi pelunasan');
      expect(settling.canSubmitProof, isFalse);
    },
  );

  test(
    'Proof uses authenticated multipart with retry key and the exact amount',
    () async {
      final tokens = MemorySessionTokenStore();
      await tokens.write('private-token');
      final repo = ApiAuthRepository(
        baseUri: Uri.parse('http://localhost/api/v1/'),
        tokenStore: tokens,
        client: MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer private-token');
          if (request.url.path.endsWith('/user')) {
            return http.Response(
              jsonEncode({
                'data': {'id': 9, 'name': 'Ayu', 'email': 'ayu@example.test'},
              }),
              200,
            );
          }
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/orders/1/payments');
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data; boundary='),
          );
          final body = utf8.decode(request.bodyBytes);
          expect(body, contains('name="amount"\r\n\r\n225000'));
          expect(body, contains('payment-retry-key-001'));
          expect(body, contains('filename="proof.png"'));
          return http.Response(
            jsonEncode({'data': paymentOrder('review')}),
            200,
          );
        }),
      );
      await repo.restoreSession();
      final result = await repo.submitPayment(
        '1',
        225000,
        Uint8List.fromList([1, 2, 3]),
        'proof.png',
        'payment-retry-key-001',
      );
      expect(result.paymentStatus, 'review');
      expect(result.paidAmount, 0);
    },
  );

  for (final scale in [1.0, 2.0]) {
    for (final status in [
      'unpaid',
      'review',
      'partial',
      'paid',
      'expired',
      'rejected',
    ]) {
      testWidgets(
        'Payment state $status stays readable at 320 px, scale $scale',
        (tester) async {
          tester.view.physicalSize = const Size(320, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final json = paymentOrder(
            status,
            paid: status == 'partial'
                ? 225000
                : status == 'paid'
                ? 450000
                : 0,
          );
          final repo = ApiAuthRepository(
            client: MockClient(
              (request) async => http.Response(
                jsonEncode(
                  request.url.path.endsWith('/orders')
                      ? {
                          'data': [json],
                          'meta': {'last_page': 1},
                        }
                      : {'data': json},
                ),
                200,
              ),
            ),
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
              child: MaterialApp(
                theme: AppTheme.lightTheme(
                  tester.element(find.byType(View).first),
                ),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: Theme(
                    data: AppTheme.commerceTheme(context),
                    child: child!,
                  ),
                ),
                home: OrderDetailScreen(order: Order.fromApi(json)),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(Order.fromApi(json).customerStatus), findsOneWidget);
          if (status == 'rejected') {
            expect(find.text('Bukti perlu diperbaiki'), findsOneWidget);
            expect(find.text('Nominal belum terbaca.'), findsOneWidget);
          }
          if (['unpaid', 'partial', 'rejected'].contains(status)) {
            expect(find.textContaining('SIMULASI'), findsNothing);
            await tester.scrollUntilVisible(
              find.text('Bukti transfer'),
              180,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.scrollUntilVisible(
              find.text('Pilih bukti transfer'),
              180,
              scrollable: find.byType(Scrollable).first,
            );
            final submitLabel = status == 'rejected'
                ? 'Kirim ulang bukti'
                : Order.fromApi(json).proofLabel;
            await tester.ensureVisible(find.text(submitLabel));
            expect(
              tester
                  .widget<FilledButton>(
                    find.widgetWithText(FilledButton, submitLabel),
                  )
                  .onPressed,
              isNull,
            );
          } else {
            expect(find.text('Pilih bukti transfer'), findsNothing);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
