import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_repository.dart';
import '../../components/data_state.dart';
import '../../components/order_status_badge.dart';
import '../../components/price_text.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../helper/transfer_proof.dart';
import '../../models/order.dart';
import 'pickup_info_section.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.order,
    this.newlyCreated = false,
  });
  static const routeName = '/order-detail';
  final Order order;
  final bool newlyCreated;
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen>
    with WidgetsBindingObserver {
  late Order _order = widget.order;
  late bool _showCreatedBanner = widget.newlyCreated;
  bool _loading = false,
      _sending = false,
      _picking = false,
      _refreshFailed = false;
  String? _error, _filename, _requestKey, _retryAction;
  Uint8List? _proof;
  double? _progress;
  Timer? _timer;
  int _uploadGeneration = 0;
  int _pickupRevision = 0;
  bool _refreshing = false;
  bool get _busy => _loading || _refreshing || _sending || _picking;
  int get _amount => _order.amountDueNow;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted &&
          !_busy &&
          !_order.isClosed &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true &&
          context.read<GlobalState>().paymentRepository != null) {
        _refresh(silent: true);
      }
    });
    if (context.read<GlobalState>().paymentRepository != null) {
      _refresh();
      _recoverProof();
    }
  }

  Future<void> _recoverProof() async {
    try {
      final lost = await ImagePicker().retrieveLostData();
      if (lost.files?.isNotEmpty == true) await _select(lost.files!.first);
    } on AuthFailure catch (failure) {
      if (mounted) {
        setState(() {
          _error = failure.message;
          _retryAction = 'pick';
        });
      }
    } catch (_) {
      // Android may return no recoverable selection after process recreation.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _uploadGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_busy &&
        context.read<GlobalState>().paymentRepository != null) {
      _refresh();
    }
  }

  Future<void> _refresh({bool silent = false}) async {
    if (_busy) return;
    _refreshing = true;
    setState(() {
      _loading = !silent;
      if (!silent) _error = null;
    });
    try {
      final order = await context.read<GlobalState>().refreshOrder(_order.id);
      if (mounted) {
        setState(() {
          if (order.amountDueNow != _amount ||
              order.paidAmount != _order.paidAmount) {
            _requestKey = null;
            _proof = null;
            _filename = null;
          }
          _order = order;
          _pickupRevision++;
          _refreshFailed = false;
        });
      }
    } catch (error) {
      if (mounted && !silent) {
        setState(() {
          _refreshFailed = true;
          _retryAction = 'refresh';
          _error = error is AuthFailure
              ? error.message
              : 'Pesanan belum dapat dimuat. Coba lagi.';
        });
      }
    } finally {
      _refreshing = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _select(XFile file) async {
    if (await file.length() > maximumProofBytes) {
      throw const AuthFailure(
        'Ukuran bukti melebihi 5 MB. Pilih gambar yang lebih kecil.',
      );
    }
    final bytes = await file.readAsBytes();
    final filename = file.name.replaceAll('\\', '/').split('/').last;
    validateTransferProof(filename, bytes);
    if (mounted) {
      setState(() {
        _proof = bytes;
        _filename = filename;
        _requestKey = null;
        _error = null;
      });
    }
  }

  Future<void> _pick() async {
    if (_busy) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file != null) await _select(file);
    } catch (error) {
      if (mounted) {
        setState(() {
          _retryAction = 'pick';
          _error = error is AuthFailure
              ? error.message
              : 'Gambar belum dapat dibuka. Coba pilih lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _retry() async {
    if (_retryAction == 'submit' && _order.canSubmitProof && !_refreshFailed) {
      return _submit();
    }
    if (_retryAction == 'pick') return _pick();
    return _refresh();
  }

  Future<void> _submit() async {
    if (_busy || _proof == null || !_order.canSubmitProof || _refreshFailed) {
      return;
    }
    final generation = ++_uploadGeneration;
    final successTitle = _order.isSettlement
        ? 'Bukti pelunasan terkirim'
        : _order.isDeposit
        ? 'Bukti DP terkirim'
        : 'Bukti pembayaran terkirim';
    setState(() {
      _sending = true;
      _error = null;
      _progress = 0;
    });
    _requestKey ??= List.generate(
      4,
      (_) =>
          Random.secure().nextInt(0x7fffffff).toRadixString(16).padLeft(8, '0'),
    ).join();
    try {
      final order = await context.read<GlobalState>().pay(
        _order.id,
        _amount,
        _proof!,
        _filename!,
        _requestKey!,
        onProgress: (sent, total) {
          if (mounted &&
              _sending &&
              generation == _uploadGeneration &&
              total > 0) {
            setState(() => _progress = (sent / total).clamp(0, 1));
          }
        },
      );
      if (mounted) {
        setState(() {
          _order = order;
          _proof = null;
          _filename = null;
          _requestKey = null;
          _showCreatedBanner = false;
        });
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: Icon(
                    Icons.check_rounded,
                    size: 44,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ),
            title: Text(successTitle, textAlign: TextAlign.center),
            content: const SingleChildScrollView(
              child: Text(
                'Bukti berhasil dikirim. Menunggu verifikasi admin. '
                'Hasil verifikasi dapat dilihat di notifikasi dan rincian pesanan.',
                textAlign: TextAlign.center,
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            actions: [
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 52),
                  ),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Mengerti'),
                ),
              ),
            ],
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _retryAction = 'submit';
          _error = error is AuthFailure
              ? (error.fieldErrors.isEmpty
                    ? error.message
                    : error.fieldErrors.values.first.replaceAll(
                        RegExp(r'[\[\]]'),
                        '',
                      ))
              : 'Bukti belum dapat dikirim. Coba lagi dengan gambar yang sama.';
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _message() {
    if (_order.isClosed) return const SizedBox.shrink();
    if (_order.status == OrderStatus.rented) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kembali'),
          Text(
            shortDate(_order.returnDate),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ],
      );
    }
    final text = switch (_order.paymentStatus) {
      'review' => 'Bukti sudah diterima. Kamu tidak perlu mengirim ulang. Tunggu hasil pemeriksaan admin.',
      'expired' => 'Batas kirim bukti telah berakhir. Perbarui pesanan untuk melihat status dan pilihan pembayaran terbaru.',
      _ when _order.lastProofRejected => 'Bukti pembayaran ditolak. Pesanan belum dibatalkan. Perbaiki bukti sesuai catatan admin.',
      'partial' =>
        'DP sudah diterima. Lunasi sisa tagihan sebelum mengambil alat.',
      'paid' =>
        _order.isReady
            ? 'Pembayaran lunas. Tunjukkan nomor pesanan saat mengambil alat.'
            : 'Pembayaran lunas. Tunggu konfirmasi pengambilan dari admin.',
      _ => 'Transfer sesuai tagihan, lalu unggah bukti pembayaran.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text),
        if (_order.lastProofRejected &&
            !['review', 'expired'].contains(_order.paymentStatus)) ...[
          SizedBox(height: context.layout.space(2)),
          Text(
            (_order.payments.last['review_note'] as String?)
                        ?.trim()
                        .isNotEmpty ==
                    true
                ? _order.payments.last['review_note'] as String
                : 'Alasan penolakan bukti belum tersedia.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
          if (!_order.canSubmitProof)
            const Text(
              'Pengiriman ulang bukti belum tersedia. Perbarui pesanan untuk memeriksa status terbaru.',
            ),
        ],
      ],
    );
  }

  Widget _transfer() {
    final bank = _order.bank;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                color: Theme.of(context).colorScheme.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _order.isSettlement
                          ? 'Pelunasan'
                          : _order.isDeposit
                          ? 'Bayar DP sekarang'
                          : 'Transfer sekarang',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    PriceText(
                      rupiah(_amount),
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (bank == null)
                      const Text(
                        'Info rekening belum tersedia. Perbarui pesanan atau hubungi admin.',
                      )
                    else ...[
                      Row(
                        children: [
                          Icon(
                            Icons.account_balance_outlined,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Ke rekening ${bank['bank_name'] ?? 'belum tersedia'}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              bank['account_number'] as String? ??
                                  'Nomor rekening belum tersedia',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (bank['account_number'] is String &&
                              (bank['account_number'] as String)
                                  .trim()
                                  .isNotEmpty)
                            Tooltip(
                              message: 'Salin nomor rekening',
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(
                                      text: bank['account_number'] as String,
                                    ),
                                  );
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Nomor disalin'),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.copy_outlined, size: 16),
                                label: const Text('Salin'),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Atas nama: ${bank['account_holder'] ?? 'belum tersedia'}',
                      ),
                    ],
                    if (_order.paymentDueAt != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.schedule_outlined,
                              size: 20,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    paymentCountdown(
                                      _order.paymentDueAt!,
                                      DateTime.now(),
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Batas kirim bukti: ${wibDateTime(_order.paymentDueAt!)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else
                      const Text(
                        'Pelunasan harus diterima dan diverifikasi sebelum alat diserahkan.',
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text('Bukti transfer', style: Theme.of(context).textTheme.titleMedium),
        const Text(
          'JPG atau PNG, maksimal 5 MB. Nominal dan rekening tujuan harus terbaca.',
        ),
        if (_proof != null) ...[
          SizedBox(height: context.layout.space(3)),
          Text(_filename!, key: const Key('selected-proof-name')),
          ClipRRect(
            borderRadius: context.layout.controlRadius,
            child: Image.memory(
              _proof!,
              height: 112,
              fit: BoxFit.contain,
              semanticLabel: 'Pratinjau bukti transfer',
              errorBuilder: (_, __, ___) => const Text(
                'Pratinjau tidak dapat ditampilkan. Ganti file gambar.',
              ),
            ),
          ),
        ],
        OutlinedButton.icon(
          onPressed: _busy ? null : _pick,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(
            _picking
                ? 'Membuka gambar…'
                : _proof == null
                ? 'Pilih bukti transfer'
                : 'Ganti bukti transfer',
          ),
        ),
      ],
    );
  }

  Widget _statusCard() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OrderStatusBadge(
            label: _order.customerStatus,
            tone: orderTone(_order),
          ),
        ),
        const SizedBox(height: 18),
        Text('Kode pesanan', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                _order.displayNumber,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Salin kode pesanan',
              icon: const Icon(Icons.copy_outlined, size: 18),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: _order.displayNumber),
                );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Kode pesanan disalin')),
                );
              },
            ),
          ],
        ),
        if (!_order.isClosed) ...[const SizedBox(height: 12), _message()],
      ],
    ),
  );

  Widget _bill() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Tagihan', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      _InfoRow('Total sewa', rupiah(_order.totalRent)),
      _InfoRow('Sudah dibayar', rupiah(_order.paidAmount)),
      Divider(
        height: 20,
        thickness: 1,
        color: Theme.of(context).colorScheme.outline,
      ),
      _InfoRow(
        'Sisa pembayaran',
        rupiah(_order.remainingAmount),
        emphasized: true,
      ),
      if (_order.isDeposit)
        Text(
          'Bayar DP sekarang ${rupiah(_order.amountDueNow)}. Sisanya dilunasi sebelum mengambil alat.',
        ),
      if (_order.isSettlement && !_order.isClosed)
        const Text(
          'Pelunasan harus diterima dan diverifikasi sebelum alat diserahkan.',
        ),
      if (_order.paymentStatus == 'review')
        const Text('Bukti sedang diperiksa. Tunggu hasil verifikasi admin.'),
    ],
  );

  Widget _summary() => Container(
    padding: EdgeInsets.all(context.layout.space(5)),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: context.layout.cardRadius,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ringkasan pesanan & tagihan',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (_order.items.isEmpty) const Text('Rincian alat belum tersedia.'),
        for (final item in _order.items)
          Padding(
            padding: EdgeInsets.symmetric(vertical: context.layout.space(2)),
            child: Text(
              '${item.productName} · ${item.quantity} unit',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        _InfoRow('Ambil', shortDate(_order.pickupAt)),
        _InfoRow('Kembali', shortDate(_order.returnDate)),
        _InfoRow('Durasi', '${_order.rentalDays} hari'),
        _InfoRow('Skema bayar', switch (_order.paymentOption) {
          'full' => 'Bayar penuh',
          'deposit_50' => 'DP 50%',
          _ => 'Pilihan cara bayar tidak tercatat.',
        }),
        Divider(
          height: 20,
          thickness: 1,
          color: Theme.of(context).colorScheme.outline,
        ),
        _bill(),
      ],
    ),
  );
  Widget _payments() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Riwayat pembayaran',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (_order.payments.isEmpty) const Text('Belum ada pembayaran.'),
        for (final payment in _order.payments.reversed)
          Padding(
            padding: EdgeInsets.symmetric(vertical: context.layout.space(3)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PriceText(
                            rupiah((payment['amount'] as num).toInt()),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            wibDateTime(
                              DateTime.parse(payment['created_at'] as String),
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: OrderStatusBadge(
                          label: switch (payment['status']) {
                            'pending' => 'Diperiksa',
                            'approved' => 'Diterima',
                            'rejected' => 'Ditolak',
                            _ => 'Status bukti belum tersedia',
                          },
                          tone: switch (payment['status']) {
                            'approved' => OrderTone.completed,
                            'rejected' => OrderTone.rejected,
                            _ => OrderTone.reviewing,
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                if ((payment['review_note'] as String?)?.trim().isNotEmpty ==
                    true)
                  Text(payment['review_note'] as String),
              ],
            ),
          ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final showTransfer =
        _order.canSubmitProof && state.paymentRepository != null;
    final actionLabel = _sending
        ? 'Mengirim bukti…'
        : _picking
        ? 'Membuka galeri…'
        : _proof == null
        ? 'Pilih bukti transfer'
        : _error != null && _retryAction == 'submit'
        ? 'Coba kirim lagi'
        : _order.lastProofRejected
        ? 'Kirim ulang bukti'
        : _order.proofLabel;
    final submitControls = showTransfer
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              if (_sending) ...[
                LinearProgressIndicator(
                  value: _progress == 1 ? null : _progress,
                  semanticsLabel: 'Proses unggah bukti',
                ),
                Text(
                  _progress == 1
                      ? 'Mengunggah bukti. Menunggu konfirmasi…'
                      : 'Menyiapkan unggahan ${((_progress ?? 0) * 100).floor()}%',
                ),
              ],
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  backgroundColor: _proof == null
                      ? Theme.of(context).colorScheme.secondary
                      : null,
                  foregroundColor: _proof == null
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                onPressed: _busy || (_proof != null && _refreshFailed)
                    ? null
                    : _proof == null
                    ? _pick
                    : _submit,
                child: Text(actionLabel),
              ),
              if (_refreshFailed)
                Text(
                  _busy
                      ? 'Tunggu proses yang sedang berlangsung.'
                      : _refreshFailed
                      ? 'Perbarui pesanan sebelum mengirim bukti.'
                      : 'Pilih bukti transfer dulu',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          )
        : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rincian pesanan'),
        actions: [
          IconButton(
            tooltip: 'Perbarui pesanan',
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: submitControls == null
          ? null
          : ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: submitControls,
                ),
              ),
            ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: context.layout.pagePadding,
          children: [
            if (_showCreatedBanner &&
                !_order.isClosed &&
                ![
                  'review',
                  'paid',
                  'expired',
                ].contains(_order.paymentStatus)) ...[
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pesanan dicatat, silakan transfer',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup pemberitahuan pesanan',
                        onPressed: () =>
                            setState(() => _showCreatedBanner = false),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            _statusCard(),
            if (_order.isReady)
              PickupInfoSection(
                key: ValueKey('pickup-${_order.id}-$_pickupRevision'),
              ),
            if (_loading)
              const AppLoadingState(label: 'Memuat rincian pesanan…'),
            if (_error != null)
              AppErrorState(message: _error!, onRetry: _retry),
            SizedBox(height: context.layout.space(4)),
            if (showTransfer) _transfer(),
            SizedBox(height: context.layout.space(6)),
            _summary(),
            if (!_order.isClosed) ...[
              if (!_order.isReady)
                PickupInfoSection(
                  key: ValueKey('pickup-${_order.id}-$_pickupRevision'),
                ),
              if (_order.payments.isNotEmpty) ...[
                SizedBox(height: context.layout.space(6)),
                _payments(),
              ],
            ],
            SizedBox(height: context.layout.space(6)),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.emphasized = false});
  final String label, value;
  final bool emphasized;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.layout.space(1)),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: context.layout.space(4),
      children: [
        Text(
          label,
          style: emphasized
              ? Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.primary)
              : Theme.of(context).textTheme.bodySmall,
        ),
        PriceText(
          value,
          style: emphasized
              ? Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                )
              : Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    ),
  );
}
