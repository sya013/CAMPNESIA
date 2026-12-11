import 'package:flutter/foundation.dart';

import 'dart:math';

import '../auth/auth_repository.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/cart.dart';
import 'rental_repository.dart';
import 'product_api_service.dart';
import '../models/product_availability.dart';

/// Local catalog/cart state with account-scoped orders loaded via repository.
class GlobalState extends ChangeNotifier {
  GlobalState({
    this.rentalRepository,
    ProductApiService? productApiService,
    Iterable<Product> initialProducts = const [],
  }) : _productApiService = productApiService ?? ProductApiService(),
       _products = List<Product>.of(initialProducts);
  final RentalRepository? rentalRepository;
  bool _fullPayment = true;
  bool get fullPayment => _fullPayment;
  void setFullPayment(bool value) {
    _ensureCartEditable();
    if (_fullPayment == value) return;
    _fullPayment = value;
    _cartChanged();
  }

  bool _disposed = false, _ordersLoading = false, _submitting = false;
  int _sessionVersion = 0, _loadVersion = 0;
  String? _ordersError, _requestKey;
  bool get ordersLoading => _ordersLoading;
  bool get isSubmitting => _submitting;
  bool get hasOrderService => rentalRepository != null;
  String? get ordersError => _ordersError;
  PaymentRepository? get paymentRepository =>
      rentalRepository is PaymentRepository
      ? rentalRepository as PaymentRepository
      : null;
  PickupInfoRepository? get pickupInfoRepository =>
      rentalRepository is PickupInfoRepository
      ? rentalRepository as PickupInfoRepository
      : null;

  Future<Order> refreshOrder(String id) async {
    final session = _sessionVersion;
    final repo = paymentRepository;
    if (repo == null) throw const AuthFailure('Pembayaran belum terhubung.');
    final order = await repo.loadOrder(id);
    if (_disposed || session != _sessionVersion || order.userId != userId) {
      throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
    }
    updateOrder(order);
    return order;
  }

  Future<Order> pay(
    String id,
    int amount,
    Uint8List proof,
    String filename,
    String key, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final session = _sessionVersion;
    final repo = paymentRepository;
    if (repo == null) throw const AuthFailure('Pembayaran belum terhubung.');
    final order = await repo.submitPayment(
      id,
      amount,
      proof,
      filename,
      key,
      onProgress: onProgress,
    );
    if (_disposed || session != _sessionVersion || order.userId != userId) {
      throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
    }
    updateOrder(order);
    return order;
  }

  AuthUser? _sessionUser;
  int? _authRevision;
  int get userId => _sessionUser?.id ?? 0;
  String get userRole => _sessionUser == null ? 'guest' : 'user';
  String get userName => _sessionUser?.name ?? 'Tamu';

  void setSessionUser(AuthUser? user, {int? sessionRevision}) {
    final changed = sessionRevision != null && sessionRevision != _authRevision;
    if (_disposed || (_sessionUser == user && !changed)) return;
    _authRevision = sessionRevision;
    if (_sessionUser?.id != user?.id || changed) {
      _sessionVersion++;
      _loadVersion++;
      _carts.clear();
      _wishlist.clear();
      _fullPayment = true;
      _orders.clear();
      _ordersError = null;
      _ordersLoading = false;
      _submitting = false;
      _requestKey = null;
      _searchQuery = '';
      _selectedCategory = 'Semua';
      if (user != null && rentalRepository != null) {
        final version = _sessionVersion;
        Future.microtask(() {
          if (!_disposed && version == _sessionVersion) loadOrders();
        });
      }
    }
    _sessionUser = user;
    notifyListeners();
  }

  final ProductApiService _productApiService;
  Future<ProductAvailability> availability(
    int productId,
    DateTime start,
    DateTime end,
  ) => _productApiService.fetchAvailability(productId, start, end);
  Future<Set<DateTime>> unavailableDates(
    int productId,
    DateTime first,
    DateTime last,
  ) => _productApiService.fetchUnavailableDates(productId, first, last);
  Future<List<Product>> availableProducts(DateTime start, DateTime end) =>
      _productApiService.fetchAvailableProducts(start, end);
  final List<Product> _products;
  final List<Order> _orders = <Order>[];
  final List<Cart> _carts = <Cart>[];
  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  bool _productsLoading = false;
  String? _productsError;

  bool get productsLoading => _productsLoading;
  String? get productsError => _productsError;
  List<Product> get products => List<Product>.unmodifiable(_products);
  final Map<int, Product> _wishlist = {};
  List<Product> get wishlist => List<Product>.unmodifiable(
    _wishlist.values.map(
      (saved) => _products.firstWhere(
        (product) => product.id == saved.id,
        orElse: () => saved,
      ),
    ),
  );
  bool isWishlisted(int productId) => _wishlist.containsKey(productId);

  void toggleWishlist(Product product) {
    if (_disposed) return;
    if (_wishlist.containsKey(product.id)) {
      _wishlist.remove(product.id);
    } else {
      _wishlist[product.id] = product;
    }
    notifyListeners();
  }

  List<String> get productCategories => [
    'Semua',
    ...(_products.map((product) => product.category).toSet().toList()..sort()),
  ];
  List<Order> get orders => List<Order>.unmodifiable(_orders);
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  List<Cart> get carts => List<Cart>.unmodifiable(_carts);
  int get cartTotal => _carts.fold(0, (sum, item) => sum + item.subtotal);
  int get minimumDp => (cartTotal + 1) ~/ 2;
  int get remainingAfterMinimumDp => cartTotal - minimumDp;

  @override
  void dispose() {
    _disposed = true;
    _sessionVersion++;
    super.dispose();
  }

  Future<void> loadProducts() async {
    if (_disposed || _productsLoading) return;

    _productsLoading = true;
    _productsError = null;
    notifyListeners();

    try {
      final loaded = await _productApiService.fetchProducts();

      if (_disposed) return;

      _products
        ..clear()
        ..addAll(loaded);
      if (!productCategories.contains(_selectedCategory)) {
        _selectedCategory = 'Semua';
      }
    } catch (error) {
      if (_disposed) return;

      _productsError =
          'Produk belum dapat dimuat. Periksa koneksi backend lalu coba lagi.';

      if (kDebugMode) {
        debugPrint('Gagal memuat produk: $error');
      }
    } finally {
      if (!_disposed) {
        _productsLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadOrders() async {
    if (_sessionUser == null || rentalRepository == null || _disposed) return;
    final session = _sessionVersion;
    final request = ++_loadVersion;
    _ordersLoading = true;
    _ordersError = null;
    notifyListeners();
    try {
      final loaded = await rentalRepository!.loadOrders();
      if (_disposed || session != _sessionVersion || request != _loadVersion) {
        return;
      }
      _orders
        ..clear()
        ..addAll(loaded.where((order) => order.userId == userId));
    } catch (error) {
      if (_disposed || session != _sessionVersion || request != _loadVersion) {
        return;
      }
      _ordersError = error is AuthFailure
          ? error.message
          : 'Pesanan belum dapat dimuat. Silakan coba lagi.';
    } finally {
      if (!_disposed && session == _sessionVersion && request == _loadVersion) {
        _ordersLoading = false;
        notifyListeners();
      }
    }
  }

  Future<Order> submitOrder() async {
    _requestKey ??= newOrderRequestKey();
    return _submitOrder(
      carts,
      _requestKey!,
      fullPayment: _fullPayment,
      clearCart: true,
    );
  }

  static String newOrderRequestKey() => List.generate(
    4,
    (_) =>
        Random.secure().nextInt(0x7fffffff).toRadixString(16).padLeft(8, '0'),
  ).join();

  Future<Order> submitDirectOrder(
    Cart item,
    String requestKey, {
    bool fullPayment = true,
  }) => _submitOrder(
    [item],
    requestKey,
    fullPayment: fullPayment,
    clearCart: false,
  );

  Future<Order> submitDirectItems(
    List<Cart> items,
    String requestKey, {
    bool fullPayment = true,
  }) => _submitOrder(
    List<Cart>.unmodifiable(items),
    requestKey,
    fullPayment: fullPayment,
    clearCart: false,
  );

  Future<Order> _submitOrder(
    List<Cart> snapshot,
    String requestKey, {
    required bool fullPayment,
    required bool clearCart,
  }) async {
    if (_submitting) throw const AuthFailure('Pengajuan sedang dikirim.');
    if (_sessionUser == null) throw const AuthFailure('Silakan masuk kembali.');
    if (rentalRepository == null) {
      throw const AuthFailure('Layanan pemesanan belum terhubung.');
    }
    if (snapshot.isEmpty) throw const AuthFailure('Keranjang masih kosong.');
    for (final item in snapshot) {
      _validateSelection(item, replacingId: item.id, cartItems: snapshot);
    }
    final session = _sessionVersion;
    _submitting = true;
    notifyListeners();
    try {
      final order = await rentalRepository!.submitOrder(
        snapshot,
        requestKey,
        fullPayment: fullPayment,
      );
      if (_disposed || session != _sessionVersion || order.userId != userId) {
        throw const AuthFailure(
          'Sesi berubah. Buka Pesanan setelah masuk kembali.',
        );
      }
      _loadVersion++; // A response from an earlier list request cannot erase this order.
      _ordersLoading = false;
      _ordersError = null;
      _orders.removeWhere((existing) => existing.id == order.id);
      _orders.add(order);
      if (clearCart) {
        _carts.clear();
        _fullPayment = true;
        _requestKey = null;
      }
      return order;
    } finally {
      if (!_disposed && session == _sessionVersion) {
        _submitting = false;
        notifyListeners();
      }
    }
  }

  void _ensureCartEditable() {
    if (_submitting) throw StateError('Tunggu hingga pengajuan selesai.');
  }

  void _cartChanged() {
    _requestKey = null;
    notifyListeners();
  }

  /// A catalog limit, never a live reservation. Overlapping selections of the
  /// same product count together so separate periods cannot bypass the limit.
  void _validateSelection(
    Cart selection, {
    String? replacingId,
    Iterable<Cart>? cartItems,
  }) {
    if (_sessionUser == null) {
      throw StateError('Masuk untuk menyimpan keranjang.');
    }
    if (selection.isExpired(DateTime.now())) {
      throw ArgumentError('Tanggal mulai tidak boleh sebelum hari ini.');
    }
    final product = _products
        .where((p) => p.id == selection.product.id)
        .firstOrNull;
    if (product == null) throw ArgumentError('Produk tidak ada di katalog.');
    final sameProduct = (cartItems ?? _carts).where(
      (item) => item.id != replacingId && item.product.id == product.id,
    );
    // Return dates are included conservatively; a future API must verify stock.
    for (final day in [
      selection.startDate,
      ...sameProduct.map((c) => c.startDate),
    ]) {
      if (day.isBefore(selection.startDate) || day.isAfter(selection.endDate)) {
        continue;
      }
      final occupied = sameProduct
          .where((c) => !day.isBefore(c.startDate) && !day.isAfter(c.endDate))
          .fold(0, (sum, item) => sum + item.numOfItem);
      if (occupied + selection.numOfItem > product.stock) {
        throw ArgumentError(
          'Jumlah pada periode yang beririsan melebihi stok katalog (${product.stock} unit).',
        );
      }
    }
  }

  void addToCart({
    required Product product,
    required int quantity,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    _ensureCartEditable();
    final currentProduct = _products
        .where((p) => p.id == product.id)
        .firstOrNull;
    if (currentProduct == null) {
      throw ArgumentError('Produk tidak ada di katalog.');
    }
    addSelectionsToCart([
      Cart(
        product: currentProduct,
        numOfItem: quantity,
        startDate: startDate,
        endDate: endDate,
      ),
    ]);
  }

  void addSelectionsToCart(Iterable<Cart> selections) {
    _ensureCartEditable();
    final updated = List<Cart>.of(_carts);
    for (final requested in selections) {
      final product = _products
          .where((p) => p.id == requested.product.id)
          .firstOrNull;
      if (product == null) throw ArgumentError('Produk tidak ada di katalog.');
      final selection = Cart(
        product: product,
        numOfItem: requested.numOfItem,
        startDate: requested.startDate,
        endDate: requested.endDate,
      );
      final index = updated.indexWhere((item) => item.id == selection.id);
      final next = index < 0
          ? selection
          : updated[index].copyWith(
              numOfItem: updated[index].numOfItem + selection.numOfItem,
            );
      _validateSelection(
        next,
        replacingId: index < 0 ? null : next.id,
        cartItems: updated,
      );
      if (index < 0) {
        updated.add(next);
      } else {
        updated[index] = next;
      }
    }
    _carts
      ..clear()
      ..addAll(updated);
    _cartChanged();
  }

  void updateCartQuantity(String id, int quantity) {
    _ensureCartEditable();
    final index = _carts.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final next = _carts[index].copyWith(numOfItem: quantity);
    _validateSelection(next, replacingId: id);
    _carts[index] = next;
    _cartChanged();
  }

  void updateCartDates(String id, DateTime startDate, DateTime endDate) {
    _ensureCartEditable();
    final index = _carts.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final next = _carts[index].copyWith(startDate: startDate, endDate: endDate);
    _validateSelection(next, replacingId: id);
    final duplicate = _carts.indexWhere(
      (item) => item.id == next.id && item.id != id,
    );
    if (duplicate >= 0) {
      _carts[duplicate] = _carts[duplicate].copyWith(
        numOfItem: _carts[duplicate].numOfItem + next.numOfItem,
      );
      _carts.removeAt(index);
    } else {
      _carts[index] = next;
    }
    _cartChanged();
  }

  void removeCartItem(String id) {
    _ensureCartEditable();
    _carts.removeWhere((item) => item.id == id);
    _cartChanged();
  }

  void resetFilters() {
    if (_searchQuery.isEmpty && _selectedCategory == 'Semua') return;
    _searchQuery = '';
    _selectedCategory = 'Semua';
    notifyListeners();
  }

  List<Product> get filteredProducts => filterProducts(_products);

  List<Product> get mostRentedProducts {
    final sorted = List<Product>.of(_products)
      ..sort((a, b) {
        final byRented = b.totalRented.compareTo(a.totalRented);
        if (byRented != 0) return byRented;
        return b.id.compareTo(a.id);
      });
    return List<Product>.unmodifiable(sorted);
  }

  List<Product> get recommendedProducts {
    final recommended = _products
        .where((product) => product.isRecommended && product.isAvailable)
        .toList(growable: false);
    if (recommended.isNotEmpty) {
      return List<Product>.unmodifiable(recommended);
    }
    return List<Product>.unmodifiable(
      _products.where((product) => product.isAvailable),
    );
  }

  List<Product> get newestProducts {
    final sorted = List<Product>.of(_products)
      ..sort((a, b) {
        if (a.createdAt != null && b.createdAt != null) {
          final byDate = b.createdAt!.compareTo(a.createdAt!);
          if (byDate != 0) return byDate;
        }
        return b.id.compareTo(a.id);
      });
    return List<Product>.unmodifiable(sorted);
  }

  List<Product> searchProducts(String query, {Iterable<Product>? products}) {
    final keyword = query.trim().toLowerCase();
    final terms = keyword.split(RegExp(r'\s+'));
    final searchingForBag = terms.contains('tas');
    final bagWords = RegExp(r'\b(tas|carrier|backpack|ransel|daypack)\b');
    return (products ?? _products)
        .where((product) {
          final text =
              '${product.title} ${product.description} ${product.category}'
                  .toLowerCase();
          if (!searchingForBag) return text.contains(keyword);
          final identity = '${product.title} ${product.category}'.toLowerCase();
          return terms.every((term) =>
              term == 'tas' ? bagWords.hasMatch(identity) : text.contains(term));
        })
        .toList(growable: false);
  }

  List<Product> filterProducts(Iterable<Product> products) =>
      searchProducts(_searchQuery, products: products)
          .where((product) {
            final matchesCategory =
                _selectedCategory == 'Semua' ||
                product.category.toLowerCase() ==
                    _selectedCategory.toLowerCase();
            return matchesCategory;
          })
          .toList(growable: false);

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void addProduct(Product product) {
    _products.add(product);
    notifyListeners();
  }

  void updateProduct(Product product) {
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index < 0) return;
    _products[index] = product;
    notifyListeners();
  }

  void removeProduct(int productId) {
    _products.removeWhere((product) => product.id == productId);
    notifyListeners();
  }

  void addOrder(Order order) {
    _orders.add(order);
    notifyListeners();
  }

  void updateOrder(Order order) {
    final index = _orders.indexWhere((item) => item.id == order.id);
    if (index < 0) return;
    _orders[index] = order;
    notifyListeners();
  }

  void removeOrder(String orderId) {
    _orders.removeWhere((order) => order.id == orderId);
    notifyListeners();
  }
}
