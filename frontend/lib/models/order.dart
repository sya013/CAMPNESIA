import 'product.dart';
import 'cart.dart';

class OrderItem {
  final int productId;
  final String productName;
  final String category;
  final int quantity;
  final int dailyRate;
  final DateTime? startDate, endDate;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.category,
    required this.quantity,
    required this.dailyRate,
    this.startDate,
    this.endDate,
  });

  factory OrderItem.fromProduct(Product product, {int quantity = 1}) {
    return OrderItem(
      productId: product.id,
      productName: product.title,
      category: product.category,
      quantity: quantity,
      dailyRate: product.price.round(),
    );
  }

  int get dailySubtotal => dailyRate * quantity;
  int? get rentalDays => startDate == null || endDate == null
      ? null
      : Cart.durationDays(startDate!, endDate!);
  int subtotalFor(int fallbackDays) =>
      dailySubtotal * (rentalDays ?? fallbackDays);
}

class OrderStatus {
  static const pending = 'Menunggu pemeriksaan admin';
  static const approved = 'Disetujui';
  static const rejected = 'Ditolak';
  static const waitingDp = 'Menunggu pembayaran uang muka';
  static const dpVerification = 'Pembayaran uang muka menunggu verifikasi';
  static const verified = 'Pembayaran uang muka terverifikasi';
  static const ready = 'Siap diambil';
  static const rented = 'Sedang disewa';
  static const returning = 'Menunggu pengembalian atau pemeriksaan';
  static const finePending = 'Menunggu pembayaran denda';
  static const completed = 'Selesai';
  static const cancelled = 'Dibatalkan';

  static const values = <String>[
    pending,
    approved,
    rejected,
    waitingDp,
    dpVerification,
    verified,
    ready,
    rented,
    returning,
    finePending,
    completed,
    cancelled,
  ];
}

class Order {
  final String id;
  final String? orderNumber;
  final bool hasPaymentData;
  final int userId;
  final List<OrderItem> items;
  final DateTime pickupAt;
  final DateTime returnDate;
  final int totalRent;
  final int dpAmount;
  final String status;
  final int fineAmount;
  final String? fineReason;
  final DateTime createdAt;
  final DateTime? actualPickupAt;
  final DateTime? actualReturnAt;
  final int paidAmount;
  final String paymentStatus;
  final bool canPay;
  final DateTime? paymentDueAt;
  final Map<String, dynamic>? bank;
  final List<Map<String, dynamic>> payments;
  final String? paymentOption;
  final int? minimumPayment;

  const Order({
    required this.id,
    this.orderNumber,
    this.hasPaymentData = true,
    required this.userId,
    required this.items,
    required this.pickupAt,
    required this.returnDate,
    required this.totalRent,
    required this.dpAmount,
    this.status = OrderStatus.pending,
    this.fineAmount = 0,
    this.fineReason,
    required this.createdAt,
    this.actualPickupAt,
    this.actualReturnAt,
    this.paidAmount = 0,
    this.paymentStatus = 'unavailable',
    this.canPay = false,
    this.paymentDueAt,
    this.bank,
    this.payments = const [],
    this.paymentOption,
    this.minimumPayment,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List)
        .map((value) {
          final item = value as Map<String, dynamic>;
          return OrderItem(
            productId: item['product_id'] as int,
            productName: item['product_name'] as String,
            category: item['category'] as String,
            quantity: item['quantity'] as int,
            dailyRate: item['daily_rate'] as int,
            startDate: DateTime.parse(item['start_date'] as String),
            endDate: DateTime.parse(item['end_date'] as String),
          );
        })
        .toList(growable: false);
    final starts = items.map((i) => i.startDate!).toList()..sort();
    final ends = items.map((i) => i.endDate!).toList()..sort();
    return Order(
      id: json['id'] as String,
      userId: json['user_id'] as int,
      items: List.unmodifiable(items),
      pickupAt: starts.first,
      returnDate: ends.last,
      totalRent: json['total_rent'] as int,
      dpAmount: json['dp_amount'] as int,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  String get displayNumber => orderNumber ?? id;

  factory Order.fromApi(Map<String, dynamic> json) {
    final start = DateTime.parse(json['start_date'] as String);
    final end = DateTime.parse(json['end_date'] as String);
    const statuses = {
      'pending': OrderStatus.pending,
      'confirmed': OrderStatus.approved,
      'ongoing': OrderStatus.rented,
      'completed': OrderStatus.completed,
      'cancelled': OrderStatus.cancelled,
    };
    final status = statuses[json['status']];
    if (status == null) {
      throw const FormatException('Status pesanan tidak dikenal.');
    }
    final items = (json['items'] as List)
        .map((row) {
          final item = row as Map<String, dynamic>;
          return OrderItem(
            productId: (item['product_id'] as num).toInt(),
            productName: item['product_name'] as String,
            category: item['category_name'] as String,
            quantity: (item['quantity'] as num).toInt(),
            dailyRate: (item['price'] as num).toInt(),
            startDate: start,
            endDate: end,
          );
        })
        .toList(growable: false);
    return Order(
      id: (json['id'] as num).toInt().toString(),
      orderNumber: json['order_number'] as String,
      userId: (json['user_id'] as num).toInt(),
      items: List.unmodifiable(items),
      pickupAt: start,
      returnDate: end,
      totalRent: (json['total_price'] as num).toInt(),
      dpAmount: 0,
      hasPaymentData: json.containsKey('paid_amount'),
      paidAmount: (json['paid_amount'] as num?)?.toInt() ?? 0,
      paymentStatus: json['payment_status'] as String? ?? 'unavailable',
      canPay: json['can_pay'] == true,
      paymentDueAt: DateTime.tryParse(json['payment_due_at'] as String? ?? ''),
      paymentOption: json['payment_option'] as String?,
      minimumPayment: (json['minimum_payment'] as num?)?.toInt(),
      bank: json['bank'] as Map<String, dynamic>?,
      payments: (json['payments'] as List? ?? []).cast<Map<String, dynamic>>(),
      status: status,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Rental days are calendar days; pickups from 06:00 start counting next day.
  DateTime get rentalStartDate => pickupAt.hour < 6
      ? DateTime(pickupAt.year, pickupAt.month, pickupAt.day)
      : DateTime(pickupAt.year, pickupAt.month, pickupAt.day + 1);

  int get rentalDays {
    final start = rentalStartDate;
    final end = DateTime(returnDate.year, returnDate.month, returnDate.day);
    final days = end.difference(start).inDays + 1;
    return days < 1 ? 1 : days;
  }

  int get minimumDp => (totalRent + 1) ~/ 2;

  int get remainingAmount => (totalRent - paidAmount).clamp(0, totalRent);
  int get amountDueNow => paidAmount == 0 && paymentOption == 'deposit_50'
      ? (minimumPayment ?? minimumDp)
      : remainingAmount;

  String get customerStatus {
    if ([
      OrderStatus.rented,
      OrderStatus.completed,
      OrderStatus.cancelled,
    ].contains(status)) {
      return status;
    }
    if (paymentStatus == 'expired') return 'Batas pembayaran berakhir';
    if (paymentStatus == 'review') {
      return isSettlement
          ? 'Menunggu verifikasi pelunasan'
          : isDeposit
          ? 'Menunggu verifikasi DP'
          : 'Menunggu verifikasi admin';
    }
    if (lastProofRejected) {
      return 'Bukti perlu diperbaiki';
    }
    return switch (paymentStatus) {
      'paid' =>
        status == OrderStatus.approved ? 'Siap diambil' : 'Pembayaran lunas',
      'partial' => 'DP diterima, menunggu pelunasan',
      'unpaid' => isDeposit ? 'Menunggu pembayaran DP' : 'Menunggu pembayaran',
      _ => status,
    };
  }

  bool get isClosed =>
      [OrderStatus.completed, OrderStatus.cancelled].contains(status);
  bool get isDeposit => paymentOption == 'deposit_50' && paidAmount == 0;
  bool get isSettlement => paidAmount > 0 && remainingAmount > 0;
  String get proofLabel => isSettlement
      ? 'Kirim bukti pelunasan'
      : isDeposit
      ? 'Kirim bukti DP'
      : 'Kirim bukti pembayaran';
  bool get lastProofRejected =>
      payments.isNotEmpty && payments.last['status'] == 'rejected';
  bool get canSubmitProof =>
      canPay &&
      !isClosed &&
      status != OrderStatus.rented &&
      !['review', 'expired', 'paid'].contains(paymentStatus);
  bool get isReady => status == OrderStatus.approved && paymentStatus == 'paid';

  /// Minimum allowable down payment is 50% of the rent total.
  bool get hasValidDp => dpAmount >= minimumDp;

  /// Contractual deadline is 00:00 WIB on the day after returnDate.
  DateTime get returnDeadline =>
      DateTime(returnDate.year, returnDate.month, returnDate.day + 1);

  /// Late fee based on the PRD's completed-delay thresholds.
  static double calculateLateFine({
    required DateTime actualReturnAt,
    required DateTime returnDeadline,
    required double dailyRent,
  }) {
    final lateHours = actualReturnAt.difference(returnDeadline).inMinutes / 60;
    if (lateHours <= 6) return 0;
    if (lateHours <= 12) return dailyRent * 0.5;
    if (lateHours <= 24) return dailyRent;
    return (lateHours ~/ 24) * dailyRent;
  }
}
