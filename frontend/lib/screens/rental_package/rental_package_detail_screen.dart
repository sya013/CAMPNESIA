import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_repository.dart';
import '../../helper/global_state.dart';
import '../../helper/rental_package_api_service.dart';
import '../../models/cart.dart';
import '../../models/rental_package.dart';
import '../cart/cart_screen.dart';
import '../cart/direct_checkout_screen.dart';

class RentalPackageDetailScreen extends StatefulWidget {
  const RentalPackageDetailScreen({super.key, required this.package});

  final RentalPackage package;

  @override
  State<RentalPackageDetailScreen> createState() =>
      _RentalPackageDetailScreenState();
}

class _RentalPackageDetailScreenState extends State<RentalPackageDetailScreen> {
  static const Color _primary = Color(0xFF214D5E);
  static const Color _navy = Color(0xFF24324A);
  static const Color _muted = Color(0xFF69766F);
  static const Color _accentColor = Color(0xFF496582);
  static const Color _background = Color(0xFFF6F8F5);
  static const Color _border = Color(0xFFE3E8E5);

  final RentalPackageApiService _apiService = RentalPackageApiService();

  late RentalPackage _package;

  DateTime? _startDate;
  DateTime? _endDate;

  bool _loading = true;
  bool _checkingAvailability = false;
  bool _availabilityChecked = false;
  bool _addingToCart = false;

  int _availablePackages = 0;
  int _packageQuantity = 1;
  int _availabilityRequest = 0;

  String? _detailError;
  String? _availabilityError;
  String? _cartError;

  @override
  void initState() {
    super.initState();
    _package = widget.package;
    _loadPackageDetail();
  }

  Future<void> _loadPackageDetail() async {
    setState(() {
      _loading = true;
      _detailError = null;
    });

    try {
      final result = await _apiService.fetchPackageDetail(widget.package.id);

      if (!mounted) return;

      setState(() {
        _package = result;
        _loading = false;
        _availabilityChecked = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _detailError = 'Detail paket belum dapat dimuat. Silakan coba lagi.';
      });
    }
  }

  String _formatPrice(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp$formatted';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String get _packageLabel {
    if (_package.capacity == 1) {
      return 'SOLO ADVENTURE';
    }

    if (_package.capacity == 2) {
      return 'DUO ADVENTURE';
    }

    return 'GROUP ADVENTURE';
  }

  int get _rentalDays {
    if (_startDate == null || _endDate == null) {
      return 0;
    }

    return _package.calculateRentalDays(_startDate!, _endDate!);
  }

  int get _totalPrice {
    if (_startDate == null || _endDate == null) {
      return 0;
    }

    return _package.calculateTotalPrice(
      _startDate!,
      _endDate!,
      packageQuantity: _packageQuantity,
    );
  }

  bool get _canAddToCart =>
      !_loading &&
      !_addingToCart &&
      !_checkingAvailability &&
      _availabilityChecked &&
      _startDate != null &&
      _endDate != null &&
      _availablePackages >= _packageQuantity;

  Future<void> _selectRentalDates() async {
    if (_addingToCart) return;

    final today = Cart.dateOnly(DateTime.now());

    final lastDate = DateTime(today.year + 1, today.month, today.day);

    final start = _startDate;
    final end = _endDate;

    final selected = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: lastDate,
      initialDateRange:
          start != null &&
              end != null &&
              !start.isBefore(today) &&
              !end.isAfter(lastDate)
          ? DateTimeRange(start: start, end: end)
          : null,
      helpText: 'Pilih tanggal penyewaan',
      saveText: 'Simpan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (!mounted || selected == null) return;

    setState(() {
      _startDate = selected.start;
      _endDate = selected.end;
      _packageQuantity = 1;
      _availablePackages = 0;
      _availabilityChecked = false;
      _availabilityError = null;
      _cartError = null;
    });

    await _checkAvailability();
  }

  Future<void> _checkAvailability() async {
    if (_startDate == null || _endDate == null) {
      return;
    }

    final requestId = ++_availabilityRequest;

    setState(() {
      _checkingAvailability = true;
      _availabilityChecked = false;
      _availabilityError = null;
      _availablePackages = 0;
    });

    try {
      final result = await _apiService.fetchAvailability(
        _package.id,
        _startDate!,
        _endDate!,
      );

      if (!mounted || requestId != _availabilityRequest) {
        return;
      }

      final available = result['available_packages'] as int;

      setState(() {
        _availablePackages = available;
        _availabilityChecked = true;
        _checkingAvailability = false;

        if (available < 1) {
          _packageQuantity = 1;
        } else if (_packageQuantity > available) {
          _packageQuantity = available;
        }
      });
    } catch (_) {
      if (!mounted || requestId != _availabilityRequest) {
        return;
      }

      setState(() {
        _checkingAvailability = false;
        _availabilityChecked = false;
        _availabilityError = 'Ketersediaan paket belum dapat diperiksa.';
      });
    }
  }

  Future<void> _addToCart({bool direct = false}) async {
    if (!_canAddToCart) return;

    final state = context.read<GlobalState>();

    if (state.userId == 0) {
      setState(() {
        _cartError =
            'Silakan masuk ke akun terlebih dahulu untuk menyewa paket.';
      });

      return;
    }

    final userId = state.userId;
    final start = _startDate!;
    final end = _endDate!;
    final quantity = _packageQuantity;

    if (start.isBefore(Cart.dateOnly(DateTime.now()))) {
      setState(() {
        _cartError = 'Tanggal mulai sewa sudah terlewati.';
      });

      return;
    }

    setState(() {
      _addingToCart = true;
      _cartError = null;
    });

    try {
      if (state.productsLoading) {
        throw const AuthFailure('Katalog sedang dimuat. Silakan coba kembali.');
      }

      // Memperbarui katalog agar harga dan stok produk
      // menggunakan data terbaru.
      await state.loadProducts();

      if (!mounted) return;

      if (state.userId != userId) {
        throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
      }

      if (state.productsError != null) {
        throw AuthFailure(state.productsError!);
      }

      // Memastikan komposisi dan harga paket masih sama.
      final latestPackage = await _apiService.fetchPackageDetail(_package.id);

      if (!mounted) return;

      if (state.userId != userId) {
        throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
      }

      final packageChanged =
          latestPackage.pricePerDay != _package.pricePerDay ||
          latestPackage.items.length != _package.items.length ||
          latestPackage.items.any(
            (latestItem) => !_package.items.any(
              (oldItem) =>
                  oldItem.product.id == latestItem.product.id &&
                  oldItem.quantity == latestItem.quantity &&
                  oldItem.subtotalPerDay == latestItem.subtotalPerDay,
            ),
          );

      if (packageChanged) {
        setState(() {
          _package = latestPackage;
          _availabilityChecked = false;
          _availablePackages = 0;
        });

        await _checkAvailability();

        throw const AuthFailure(
          'Informasi paket telah diperbarui. '
          'Periksa kembali harga dan perlengkapan sebelum melanjutkan.',
        );
      }

      final selections = <Cart>[];

      for (final item in _package.items) {
        final matches = state.products.where(
          (product) => product.id == item.product.id,
        );

        if (matches.isEmpty) {
          throw AuthFailure('${item.product.title} tidak tersedia di katalog.');
        }

        final product = matches.first;
        final requiredQuantity = item.quantity * quantity;

        if (requiredQuantity > product.stock) {
          throw AuthFailure('Stok ${product.title} tidak mencukupi.');
        }

        if (product.price.round() * item.quantity != item.subtotalPerDay) {
          throw const AuthFailure(
            'Harga produk telah berubah. '
            'Buka kembali detail paket untuk memperbarui harga.',
          );
        }

        selections.add(
          Cart(
            product: product,
            numOfItem: requiredQuantity,
            startDate: start,
            endDate: end,
          ),
        );
      }

      if (selections.isEmpty) {
        throw const AuthFailure('Paket tidak memiliki perlengkapan.');
      }

      // Memeriksa stok aktual setiap perlengkapan.
      final availability = await Future.wait(
        selections.map(
          (item) => state.availability(item.product.id, start, end),
        ),
      );

      if (!mounted) return;

      if (state.userId != userId) {
        throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
      }

      for (var index = 0; index < selections.length; index++) {
        final item = selections[index];

        var available = availability[index].minimum;

        // Memperhitungkan produk yang sudah ada
        // di keranjang pada tanggal yang beririsan.
        for (final day
            in (direct ? <DateTime, int>{} : availability[index].days)
                .entries) {
          final occupied = state.carts
              .where(
                (cart) =>
                    cart.product.id == item.product.id &&
                    !day.key.isBefore(cart.startDate) &&
                    !day.key.isAfter(cart.endDate),
              )
              .fold(0, (sum, cart) => sum + cart.numOfItem);

          final remaining = day.value - occupied;

          if (remaining < available) {
            available = remaining < 0 ? 0 : remaining;
          }
        }

        if (item.numOfItem > available) {
          throw AuthFailure(
            '${item.product.title}: tersedia $available unit '
            'setelah memperhitungkan isi keranjang. '
            'Kurangi jumlah paket atau ubah tanggal.',
          );
        }
      }

      if (direct) {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => DirectCheckoutScreen.bundle(
              items: selections,
              title: '${_package.name} ($quantity paket)',
            ),
          ),
        );
        if (mounted) await _checkAvailability();
        return;
      }

      // Semua perlengkapan dimasukkan sekaligus.
      state.addSelectionsToCart(selections);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_package.name} berhasil ditambahkan ke keranjang.'),
          backgroundColor: const Color(0xFF28735C),
        ),
      );

      setState(() {
        _addingToCart = false;
        _availabilityChecked = false;
      });

      await Navigator.pushNamed(context, CartScreen.routeName);

      if (!mounted) return;

      await _checkAvailability();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _cartError = error is AuthFailure
            ? error.message
            : error is ArgumentError
            ? error.message.toString()
            : error is StateError
            ? error.message
            : 'Paket belum dapat ditambahkan. '
                  'Silakan coba kembali.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _addingToCart = false;
        });
      }
    }
  }

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFE5EEEB),
      alignment: Alignment.center,
      child: const Icon(Icons.landscape_outlined, size: 42, color: _primary),
    );
  }

  Widget _buildImage(String? image) {
    if (image == null || image.isEmpty) {
      return _imagePlaceholder();
    }

    if (image.startsWith('http://') || image.startsWith('https://')) {
      return Image.network(
        image,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _imagePlaceholder();
        },
      );
    }

    return Image.asset(
      image,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _imagePlaceholder();
      },
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFE5EEEB),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _primary, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _navy,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoItem(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _accentColor, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontFamily: 'Lato',
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // Informasi utama paket camping
  Widget _buildPackageInformation() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: double.infinity,
              height: 250,
              child: _buildImage(_package.displayImage),
            ),
          ),

          const SizedBox(height: 18),

          // Kategori adventure
          Text(
            _packageLabel,
            style: const TextStyle(
              color: _accentColor,
              fontFamily: 'Lato',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),

          const SizedBox(height: 8),

          // Nama paket
          Text(
            _package.name,
            style: const TextStyle(
              color: _navy,
              fontSize: 23,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 12),

          // Informasi kapasitas dan perlengkapan
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: [
              _infoItem(
                _package.capacity == 1
                    ? Icons.person_outline
                    : Icons.people_outline,
                '${_package.capacity} orang',
              ),
              _infoItem(
                Icons.inventory_2_outlined,
                '${_package.totalItems} unit alat',
              ),
              _infoItem(
                Icons.category_outlined,
                '${_package.items.length} jenis alat',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Deskripsi paket
          Text(
            _package.description,
            style: const TextStyle(color: _muted, fontSize: 14, height: 1.7),
          ),

          const SizedBox(height: 20),

          const SizedBox(height: 1),

          const SizedBox(height: 16),

          const Text(
            'Harga sewa per hari',
            style: TextStyle(color: _muted, fontSize: 12),
          ),

          const SizedBox(height: 6),

          // Harga paket
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _formatPrice(_package.pricePerDay),
                style: const TextStyle(
                  color: _primary,
                  fontFamily: 'Lato',
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
              const Text(
                ' / hari',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Daftar perlengkapan dalam paket
  Widget _buildEquipmentList() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(Icons.inventory_2_outlined, 'Rincian Perlengkapan'),

          const SizedBox(height: 10),

          const Text(
            'Peralatan yang sudah termasuk dalam satu paket.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),

          const SizedBox(height: 20),

          for (var i = 0; i < _package.items.length; i++) ...[
            _buildEquipmentItem(_package.items[i]),

            if (i < _package.items.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: SizedBox(height: 1),
              ),
          ],
        ],
      ),
    );
  }

  // Informasi setiap perlengkapan
  Widget _buildEquipmentItem(RentalPackageItem item) {
    final product = item.product;

    final image = product.images.isNotEmpty ? product.images.first : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 76, height: 76, child: _buildImage(image)),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nama perlengkapan
              Text(
                product.title,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 5),

              // Jumlah dan harga satuan
              Text(
                '${item.quantity} unit × '
                '${_formatPrice(product.price.round())}',
                style: const TextStyle(
                  color: _muted,
                  fontFamily: 'Lato',
                  fontSize: 12,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 5),

              // Subtotal harga perlengkapan
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _formatPrice(item.subtotalPerDay),
                    style: const TextStyle(
                      color: _primary,
                      fontFamily: 'Lato',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Text(
                    ' / hari',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Pemilihan tanggal penyewaan
  Widget _dateField({required String title, required DateTime? date}) {
    return InkWell(
      onTap: _addingToCart ? null : _selectRentalDates,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              color: _primary,
              size: 22,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    date == null ? 'Pilih tanggal' : _formatDate(date),
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(Icons.keyboard_arrow_down, color: _muted),
          ],
        ),
      ),
    );
  }

  // Informasi ketersediaan paket
  Widget _buildAvailability() {
    if (_checkingAvailability) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            SizedBox(
              width: 19,
              height: 19,
              child: CircularProgressIndicator(strokeWidth: 2, color: _primary),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Memeriksa ketersediaan paket...',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ),
          ],
        ),
      );
    }

    if (_availabilityError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _availabilityError!,
            style: const TextStyle(color: Colors.red, fontSize: 12),
          ),

          TextButton.icon(
            onPressed: _addingToCart ? null : _checkAvailability,
            icon: const Icon(Icons.refresh, size: 17),
            label: const Text('Coba Lagi'),
          ),
        ],
      );
    }

    if (!_availabilityChecked) {
      return const SizedBox.shrink();
    }

    final available = _availablePackages > 0;

    final statusColor = available
        ? const Color(0xFF28735C)
        : const Color(0xFFB54747);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: available ? const Color(0xFFEAF4ED) : const Color(0xFFFCECEC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            available ? Icons.check_circle_outline : Icons.info_outline,
            color: statusColor,
            size: 23,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              available
                  ? 'Tersedia $_availablePackages paket '
                        'pada tanggal yang dipilih.'
                  : 'Paket tidak tersedia pada tanggal ini. '
                        'Silakan pilih tanggal lainnya.',
              style: TextStyle(
                color: statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Pemilihan jumlah paket
  Widget _buildQuantitySelector() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Jumlah paket',
            style: TextStyle(
              color: _navy,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        OutlinedButton(
          onPressed:
              !_addingToCart && !_checkingAvailability && _packageQuantity > 1
              ? () {
                  setState(() {
                    _packageQuantity--;
                    _cartError = null;
                  });
                }
              : null,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(38, 38),
            padding: EdgeInsets.zero,
          ),
          child: const Icon(Icons.remove, size: 18),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Text(
            '$_packageQuantity',
            style: const TextStyle(
              color: _navy,
              fontFamily: 'Lato',
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        OutlinedButton(
          onPressed:
              !_addingToCart &&
                  _availabilityChecked &&
                  !_checkingAvailability &&
                  _packageQuantity < _availablePackages
              ? () {
                  setState(() {
                    _packageQuantity++;
                    _cartError = null;
                  });
                }
              : null,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(38, 38),
            padding: EdgeInsets.zero,
          ),
          child: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }

  // Baris ringkasan penyewaan
  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
          ),

          const SizedBox(width: 8),

          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: _navy,
                  fontFamily: 'Lato',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Form pengaturan penyewaan
  Widget _buildBookingCard() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(Icons.calendar_month_outlined, 'Atur Penyewaan'),

          const SizedBox(height: 10),

          const Text(
            'Tentukan tanggal dan jumlah paket sesuai '
            'rencana camping kamu.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),

          const SizedBox(height: 20),

          _dateField(title: 'Tanggal mulai sewa', date: _startDate),

          const SizedBox(height: 12),

          _dateField(title: 'Tanggal selesai sewa', date: _endDate),

          const SizedBox(height: 14),

          _buildAvailability(),

          const SizedBox(height: 16),

          const SizedBox(height: 16),

          const SizedBox(height: 12),

          _buildQuantitySelector(),

          const SizedBox(height: 16),

          // Ringkasan harga penyewaan
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                _summaryRow(
                  'Harga per hari',
                  _formatPrice(_package.pricePerDay),
                ),

                _summaryRow('Durasi sewa', '$_rentalDays hari'),

                _summaryRow('Jumlah paket', '$_packageQuantity paket'),

                _summaryRow(
                  'Total perlengkapan',
                  '${_package.totalItems * _packageQuantity} unit',
                ),

                const SizedBox(height: 8),

                const SizedBox(height: 16),

                const SizedBox(height: 8),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total harga',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        _formatPrice(_totalPrice),
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: _primary,
                          fontFamily: 'Lato',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Pesan error keranjang
          if (_cartError != null) ...[
            const SizedBox(height: 14),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFCECEC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFFB54747),
                    size: 19,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      _cartError!,
                      style: const TextStyle(
                        color: Color(0xFFB54747),
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _canAddToCart ? () => _addToCart(direct: true) : null,
              icon: const Icon(Icons.payment_outlined, size: 20),
              label: Text(
                _addingToCart ? 'Memeriksa perlengkapan...' : 'Bayar langsung',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Tombol tambah ke keranjang
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _canAddToCart ? () => _addToCart() : null,

              icon: _addingToCart
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.shopping_cart_outlined, size: 20),

              label: Text(
                _addingToCart
                    ? 'Memeriksa perlengkapan...'
                    : 'Masukkan ke Keranjang',
              ),

              style: OutlinedButton.styleFrom(
                foregroundColor: _primary,
                minimumSize: const Size(0, 50),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          const Center(
            child: Text(
              'Bayar langsung untuk checkout paket ini, atau masukkan '
              'ke keranjang untuk menyewa bersama alat lain.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        elevation: 0,
        title: const Text(
          'Detail Rental Package',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),

      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _primary))
            : _detailError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        color: _muted,
                        size: 48,
                      ),

                      const SizedBox(height: 16),

                      Text(_detailError!, textAlign: TextAlign.center),

                      const SizedBox(height: 12),

                      OutlinedButton(
                        onPressed: _loadPackageDetail,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),

                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1150),

                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 850;

                        // Tampilan desktop
                        if (wide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  children: [
                                    _buildPackageInformation(),

                                    const SizedBox(height: 20),

                                    _buildEquipmentList(),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 20),

                              Expanded(flex: 4, child: _buildBookingCard()),
                            ],
                          );
                        }

                        // Tampilan mobile
                        return Column(
                          children: [
                            _buildPackageInformation(),

                            const SizedBox(height: 20),

                            _buildEquipmentList(),

                            const SizedBox(height: 20),

                            _buildBookingCard(),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
