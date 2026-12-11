import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/components/order_status_badge.dart';
import 'package:shop_app/helper/display_format.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/transfer_proof.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/models/pickup_info.dart';
import 'package:shop_app/screens/orders/order_detail_screen.dart';
import 'package:shop_app/screens/orders/order_history_screen.dart';
import 'package:shop_app/theme.dart';

import 'laravel_contract_test.dart' show orderJson;
import 'support/app_fonts.dart';
import 'widget_test.dart' show tapVisible;

Map<String, dynamic> snapshot(
  String status,
  String payment, {
  String? proof,
  bool? canPay,
  bool demo = false,
}) => {
  ...orderJson(status: status),
  'payment_status': payment,
  'payment_option': 'deposit_50',
  'payment_due_at': DateTime.now()
      .toUtc()
      .add(const Duration(hours: 24))
      .toIso8601String(),
  'paid_amount': payment == 'paid'
      ? 450000
      : payment == 'partial'
      ? 225000
      : 0,
  'minimum_payment': 225000,
  'can_pay':
      canPay ??
      (['pending', 'confirmed'].contains(status) &&
          ['unpaid', 'partial'].contains(payment)),
  'bank': {
    'bank_name': 'Bank uji',
    'account_number': '123456',
    'account_holder': 'Akun uji',
    'is_demo': demo,
  },
  'payments': [
    if (proof != null)
      {
        'id': 1,
        'amount': 225000,
        'status': proof,
        'is_demo': demo,
        'review_note': proof == 'rejected' ? 'Nominal belum terbaca.' : null,
        'created_at': '2026-11-12T10:00:59Z',
      },
  ],
};

class OrderFixture {
  OrderFixture(this.json);
  Map<String, dynamic> json;
  List<Map<String, dynamic>>? orders;
  Map<String, dynamic> pickup = {};
  bool failDetail = false,
      failList = false,
      failPickup = false,
      failUpload = false;
  int lists = 0, details = 0, pickups = 0;
  Completer<void>? detailGate, pickupGate, listGate;
  Completer<http.Response>? uploadGate;
  final uploads = <String>[];
  late final repo = ApiAuthRepository(
    baseUri: Uri.parse('http://localhost/api/v1/'),
    client: MockClient((request) async {
      if (request.url.path.endsWith('/payments')) {
        uploads.add(utf8.decode(request.bodyBytes, allowMalformed: true));
        if (uploadGate != null) return uploadGate!.future;
        if (failUpload) return http.Response('{}', 503);
        json = snapshot('pending', 'review', proof: 'pending');
        return http.Response(jsonEncode({'data': json}), 200);
      }
      if (request.url.path.endsWith('/pickup-info')) {
        pickups++;
        await pickupGate?.future;
        return http.Response(
          jsonEncode({'data': pickup}),
          failPickup ? 503 : 200,
        );
      }
      if (request.url.path.endsWith('/orders')) {
        lists++;
        await listGate?.future;
        return http.Response(
          jsonEncode({
            'data': orders ?? [json],
            'meta': {'last_page': 1},
          }),
          failList ? 503 : 200,
        );
      }
      details++;
      await detailGate?.future;
      return http.Response(jsonEncode({'data': json}), failDetail ? 503 : 200);
    }),
  );
}

Future<GlobalState> mountOrders(
  WidgetTester tester,
  OrderFixture fixture, {
  bool history = false,
  bool newlyCreated = false,
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final state = GlobalState(rentalRepository: fixture.repo)
    ..setSessionUser(
      const AuthUser(
        id: 9,
        name: 'Pengujian',
        email: 'uji@example.test',
        phone: '',
      ),
    );
  addTearDown(state.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: state,
      child: Builder(
        builder: (context) => MaterialApp(
          theme: AppTheme.lightTheme(context),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: history
              ? const OrderHistoryScreen()
              : OrderDetailScreen(
                  order: Order.fromApi(fixture.json),
                  newlyCreated: newlyCreated,
                ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return state;
}

Future<void> chooseProof(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(find.text(label));
    // The picker returns a real existing fixture file; let its file IO finish.
    await Future<void>.delayed(const Duration(milliseconds: 150));
  });
  await tester.pumpAndSettle();
}

void resumeApp(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.resumed,
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          (call) async => call.method == 'pickImage'
              ? File('assets/images/success.png').absolute.path
              : null,
        );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          null,
        );
  });

  test('Status mapping prioritizes final states and server permission', () {
    final cases = [
      ('pending', 'unpaid', null, 'Menunggu pembayaran DP'),
      ('pending', 'review', 'pending', 'Menunggu verifikasi DP'),
      ('confirmed', 'partial', 'approved', 'DP diterima, menunggu pelunasan'),
      ('confirmed', 'paid', 'approved', 'Siap diambil'),
      ('pending', 'paid', 'approved', 'Pembayaran lunas'),
      ('pending', 'expired', 'rejected', 'Batas pembayaran berakhir'),
      ('pending', 'unpaid', 'rejected', 'Bukti perlu diperbaiki'),
      ('ongoing', 'paid', 'approved', 'Sedang disewa'),
      ('completed', 'review', 'pending', 'Selesai'),
      ('cancelled', 'unpaid', 'rejected', 'Dibatalkan'),
    ];
    for (final row in cases) {
      final order = Order.fromApi(snapshot(row.$1, row.$2, proof: row.$3));
      expect(order.customerStatus, row.$4);
    }
    expect(
      Order.fromApi(
        snapshot('pending', 'unpaid', proof: 'rejected', canPay: false),
      ).canSubmitProof,
      false,
    );
    expect(
      Order.fromApi(
        snapshot('pending', 'unpaid', proof: 'rejected', canPay: true),
      ).canSubmitProof,
      true,
    );
    expect(
      Order.fromApi(snapshot('completed', 'unpaid', canPay: true))
          .canSubmitProof,
      false,
    );
  });

  test(
    'Proof validation rejects wrong extensions, signatures and oversized files',
    () {
      final png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      expect(() => validateTransferProof('bukti.PNG', png), returnsNormally);
      expect(
        () => validateTransferProof(
          'bukti.jpeg',
          Uint8List.fromList([255, 216, 255]),
        ),
        returnsNormally,
      );
      expect(
        () => validateTransferProof('bukti.pdf', png),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            contains('JPG atau PNG'),
          ),
        ),
      );
      expect(
        () => validateTransferProof('bukti.png', Uint8List.fromList([1, 2, 3])),
        throwsA(isA<AuthFailure>()),
      );
      expect(
        () => validateTransferProof(
          'bukti.png',
          Uint8List(maximumProofBytes + 1),
        ),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            contains('melebihi 5 MB'),
          ),
        ),
      );
    },
  );

  test(
    'Countdown never changes business status and pickup data stays honest',
    () {
      final now = DateTime.utc(2026, 11, 18, 10);
      expect(
        paymentCountdown(now.add(const Duration(hours: 23, minutes: 59)), now),
        'Sisa 23 jam',
      );
      expect(
        paymentCountdown(now.add(const Duration(minutes: 30)), now),
        'Sisa kurang dari 1 jam',
      );
      expect(paymentCountdown(now, now), contains('Perbarui status'));
      expect(PickupInfo.fromJson({'pickup_address': '  '}).isEmpty, true);
      expect(
        () => PickupInfo.fromJson({'admin_contact': 42}),
        throwsFormatException,
      );
    },
  );

  for (final scale in [1.3, 2.0]) {
    for (final row in [
      ('pending', 'unpaid', null),
      ('pending', 'review', 'pending'),
      ('pending', 'unpaid', 'rejected'),
      ('confirmed', 'partial', 'approved'),
      ('confirmed', 'paid', 'approved'),
      ('ongoing', 'paid', 'approved'),
      ('completed', 'paid', 'approved'),
      ('cancelled', 'unpaid', null),
      ('pending', 'expired', null),
    ]) {
      testWidgets('Status ${row.$1}/${row.$2}/${row.$3} fits scale $scale', (
        tester,
      ) async {
        final fixture = OrderFixture(snapshot(row.$1, row.$2, proof: row.$3));
        await mountOrders(tester, fixture, scale: scale);
        await tester.pumpAndSettle();
        expect(
          find.text(Order.fromApi(fixture.json).customerStatus),
          findsOneWidget,
        );
        final allowed = Order.fromApi(fixture.json).canSubmitProof;
        expect(
          find.byType(FilledButton),
          allowed ? findsOneWidget : findsNothing,
        );
        if (allowed) {
          expect(find.text('Pilih bukti transfer dulu'), findsOneWidget);
          expect(
            find.textContaining(RegExp(r'(Bayar DP sekarang|Pelunasan) Rp')),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.text('Ringkasan pesanan'),
            160,
            scrollable: find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          expect(find.text('Ringkasan pesanan'), findsOneWidget);
        }
        if (row.$2 == 'review') {
          expect(
            find.textContaining('tidak perlu mengirim ulang'),
            findsOneWidget,
          );
        }
        if (row.$1 == 'ongoing') {
          expect(
            find.text(shortDate(Order.fromApi(fixture.json).returnDate)),
            findsWidgets,
          );
        }
        await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('New-order banner dismisses and pickup address can be copied', (
    tester,
  ) async {
    final fixture = OrderFixture(snapshot('pending', 'unpaid'))
      ..pickup = {'pickup_address': 'Jl. Pengujian 5'};
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await mountOrders(tester, fixture, newlyCreated: true);
    await tester.pumpAndSettle();
    expect(find.text('Pesanan dicatat, silakan transfer'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Tutup pemberitahuan pesanan'));
    await tapVisible(tester, find.byTooltip('Perbarui pesanan'));
    expect(find.text('Pesanan dicatat, silakan transfer'), findsNothing);
    await tester.scrollUntilVisible(
      find.byTooltip('Salin alamat pengambilan'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tapVisible(tester, find.byTooltip('Salin alamat pengambilan'));
    expect(copied, 'Jl. Pengujian 5');
    await tester.pumpWidget(const SizedBox.shrink());
    await mountOrders(tester, fixture);
    await tester.pumpAndSettle();
    expect(find.text('Pesanan dicatat, silakan transfer'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Handover selects ongoing filter with readable selected text', (
    tester,
  ) async {
    final fixture = OrderFixture(snapshot('confirmed', 'paid'));
    final state = await mountOrders(tester, fixture, history: true);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Selesai'));

    state.updateOrder(Order.fromApi(snapshot('ongoing', 'paid')));
    await tester.pumpAndSettle();
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Berlangsung'),
    );
    expect(chip.selected, isTrue);
    expect(chip.labelStyle!.color, isNot(chip.selectedColor));
    expect(find.text('Sedang disewa'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Semua'));
    state.updateOrder(Order.fromApi(snapshot('ongoing', 'paid')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Semua'))
          .selected,
      isTrue,
    );
  });

  testWidgets(
    'Whole card opens detail; filters, empty states, pull and foreground refresh work',
    (tester) async {
      final fixture = OrderFixture(snapshot('pending', 'unpaid'));
      fixture.orders = [
        fixture.json,
        {
          ...snapshot('completed', 'paid'),
          'id': 2,
          'order_number': 'CMP-FINISHED',
        },
      ];
      await mountOrders(tester, fixture, history: true);
      await tester.pumpAndSettle();
      expect(find.byType(OrderStatusBadge), findsNWidgets(2));
      await tapVisible(tester, find.text('Berlangsung'));
      expect(find.byType(OrderStatusBadge), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Selesai'));
      expect(find.text('CMP-FINISHED'), findsOneWidget);
      fixture.orders = [];
      await tapVisible(tester, find.byTooltip('Muat ulang'));
      expect(find.text('Belum ada pesanan'), findsOneWidget);
      for (final label in ['Semua', 'Berlangsung', 'Selesai']) {
        await tapVisible(tester, find.widgetWithText(ChoiceChip, label));
        expect(find.text('Belum ada pesanan'), findsOneWidget);
      }
      var before = fixture.lists;
      await tester.drag(
        find.byKey(const Key('order-history-list')),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      expect(fixture.lists, greaterThan(before));
      before = fixture.lists;
      resumeApp(tester);
      await tester.pumpAndSettle();
      expect(fixture.lists, greaterThan(before));
      fixture.orders = [fixture.json];
      await tapVisible(tester, find.byTooltip('Muat ulang'));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Semua'));
      await tapVisible(tester, find.text('Tenda'));
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Detail refresh updates status and pickup has retry, contact-only and empty states',
    (tester) async {
      final fixture = OrderFixture(
        snapshot('pending', 'review', proof: 'pending'),
      );
      await mountOrders(tester, fixture);
      await tester.pumpAndSettle();
      fixture.json = snapshot('confirmed', 'paid', proof: 'approved');
      fixture.failPickup = true;
      await tapVisible(tester, find.byTooltip('Perbarui pesanan'));
      expect(find.text('Siap diambil'), findsOneWidget);
      expect(find.text('Info pengambilan belum dapat dimuat.'), findsOneWidget);
      fixture.failPickup = false;
      fixture.pickup = {'admin_contact': 'Kontak dari fixture'};
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.text('Hubungi admin untuk info pengambilan'), findsOneWidget);
      expect(find.text('Kontak admin: Kontak dari fixture'), findsOneWidget);
      fixture.pickup = {};
      resumeApp(tester);
      await tester.pumpAndSettle();
      expect(find.text('Info pengambilan'), findsNothing);
      expect(find.text('Hubungi admin untuk info pengambilan'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Copy, filename, preview, upload progress, failure and retry preserve proof and key',
    (tester) async {
      final fixture = OrderFixture(snapshot('pending', 'unpaid', demo: true));
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await mountOrders(tester, fixture);
      await tester.pumpAndSettle();
      for (final element in find.byType(IconButton).evaluate()) {
        final button = element.widget as IconButton;
        expect(button.tooltip, isNotEmpty);
        final size = tester.getSize(find.byWidget(button));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      await tapVisible(tester, find.byTooltip('Salin nomor rekening'));
      expect(copied, '123456');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Nomor disalin'), findsOneWidget);
      await chooseProof(tester, 'Pilih bukti transfer');
      expect(
        tester.widget<Text>(find.byKey(const Key('selected-proof-name'))).data,
        'success.png',
      );
      expect(find.bySemanticsLabel('Pratinjau bukti transfer'), findsOneWidget);
      fixture.uploadGate = Completer<http.Response>();
      await tester.tap(find.text('Kirim bukti DP'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(fixture.uploads, hasLength(1));
      expect(find.text('Mengirim bukti…'), findsOneWidget);
      expect(
        find.text('Mengunggah bukti. Menunggu konfirmasi…'),
        findsOneWidget,
      );
      fixture.uploadGate!.complete(http.Response('{}', 503));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('selected-proof-name')),
        160,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('success.png'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      fixture.uploadGate = null;
      await tester.scrollUntilVisible(
        find.text('Coba lagi'),
        -160,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tapVisible(tester, find.text('Coba lagi'));
      expect(fixture.uploads, hasLength(2));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Bukti DP terkirim'), findsOneWidget);
      expect(
        find.textContaining(
          'Bukti berhasil dikirim. Menunggu verifikasi admin.',
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Mengerti'));
      final key = RegExp(r'name="request_key"\r\n\r\n([^\r]+)');
      expect(
        key.firstMatch(fixture.uploads.first)!.group(1),
        key.firstMatch(fixture.uploads.last)!.group(1),
      );
      await tester.drag(find.byType(ListView), const Offset(0, 1600));
      await tester.pumpAndSettle();
      expect(find.text('Menunggu verifikasi DP'), findsOneWidget);
      expect(find.text('success.png'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Failed refresh can retry without enabling stale upload; rejected proof follows can_pay',
    (tester) async {
      final fixture = OrderFixture(
        snapshot('pending', 'unpaid', proof: 'rejected', canPay: false),
      )..failDetail = true;
      await mountOrders(tester, fixture);
      await tester.pumpAndSettle();
      expect(find.text('Kirim ulang bukti'), findsNothing);
      expect(
        find.textContaining('Pengiriman ulang bukti belum tersedia'),
        findsOneWidget,
      );
      fixture.failDetail = false;
      fixture.json = snapshot(
        'pending',
        'unpaid',
        proof: 'rejected',
        canPay: true,
      );
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.text('Kirim ulang bukti'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Kirim ulang bukti'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Pilih bukti transfer dulu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('History loading and error can retry to an honest empty list', (
    tester,
  ) async {
    final fixture = OrderFixture(snapshot('pending', 'unpaid'))
      ..listGate = Completer<void>()
      ..failList = true;
    await mountOrders(tester, fixture, history: true);
    expect(find.text('Memuat pesanan…'), findsWidgets);
    fixture.listGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);
    fixture.failList = false;
    fixture.orders = [];
    await tapVisible(tester, find.text('Coba lagi'));
    expect(find.text('Belum ada pesanan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Pickup full fields reload on manual refresh and simulation follows server flags',
    (tester) async {
      final fixture = OrderFixture(
        snapshot('confirmed', 'paid', proof: 'approved'),
      );
      fixture.pickup = {
        'pickup_address': 'Alamat fixture',
        'operating_hours': 'Jam fixture',
        'pickup_notes': 'Catatan fixture',
        'admin_contact': 'Kontak fixture',
      };
      await mountOrders(tester, fixture);
      await tester.pumpAndSettle();
      expect(find.text('Alamat: Alamat fixture'), findsOneWidget);
      expect(find.text('Jam operasional: Jam fixture'), findsOneWidget);
      expect(find.text('Catatan: Catatan fixture'), findsOneWidget);
      expect(find.text('Kontak admin: Kontak fixture'), findsOneWidget);
      final before = fixture.pickups;
      fixture.pickup = {'pickup_notes': 'Catatan terbaru dari fixture'};
      await tapVisible(tester, find.byTooltip('Perbarui pesanan'));
      expect(fixture.pickups, greaterThan(before));
      expect(
        find.text('Catatan: Catatan terbaru dari fixture'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Riwayat pembayaran'),
        160,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Pembayaran simulasi'), findsNothing);
      expect(
        find.text(wibDateTime(DateTime.parse('2026-11-12T10:00:59Z'))),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Countdown passing does not invent expired state or disable server permission',
    (tester) async {
      final fixture = OrderFixture({
        ...snapshot('pending', 'unpaid'),
        'payment_due_at': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 1))
            .toIso8601String(),
      })..detailGate = Completer<void>();
      await mountOrders(tester, fixture);
      expect(find.text('Memuat rincian pesanan…'), findsWidgets);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Kirim bukti DP'),
            )
            .onPressed,
        isNull,
      );
      fixture.detailGate!.complete();
      await tester.pumpAndSettle();
      expect(
        find.text('Tenggat telah lewat. Perbarui status pesanan.'),
        findsOneWidget,
      );
      expect(find.text('Menunggu pembayaran DP'), findsOneWidget);
      await chooseProof(tester, 'Pilih bukti transfer');
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Kirim bukti DP'),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
