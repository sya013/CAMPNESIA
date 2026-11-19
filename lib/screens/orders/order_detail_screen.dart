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
  const OrderDetailScreen({super.key, required this.order});
  final Order order;
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen>
    with WidgetsBindingObserver {
  late Order _order = widget.order;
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
  bool get _busy => _loading || _sending || _picking;
  int get _amount => _order.amountDueNow;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && _order.paymentDueAt != null) setState(() {});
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

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await context.read<GlobalState>().refreshOrder(_order.id);
      if (mounted) {
        setState(() {
          if (order.amountDueNow != _amount) _requestKey = null;
          _order = order;
          _pickupRevision++;
          _refreshFailed = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _refreshFailed = true;
          _retryAction = 'refresh';
          _error = error is AuthFailure
              ? error.message
              : 'Pesanan belum dapat dimuat. Coba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _select(XFile file) async {
    if (await file.length() > maximumProofBytes) {
      throw const AuthFailure(
          'Ukuran bukti melebihi 5 MB. Pilih gambar yang lebih kecil.');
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
    setState(() {
      _sending = true;
      _error = null;
      _progress = 0;
    });
    _requestKey ??= List.generate(
        4,
        (_) => Random.secure()
            .nextInt(0x7fffffff)
            .toRadixString(16)
            .padLeft(8, '0')).join();
    try {
      final order = await context
          .read<GlobalState>()
          .pay(_order.id, _amount, _proof!, _filename!, _requestKey!,
              onProgress: (sent, total) {
        if (mounted &&
            _sending &&
            generation == _uploadGeneration &&
            total > 0) {
          setState(() => _progress = (sent / total).clamp(0, 1));
        }
      });
      if (mounted) {
        setState(() {
          _order = order;
          _proof = null;
          _filename = null;
          _requestKey = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Bukti berhasil dikirim. Menunggu verifikasi admin.')));
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _retryAction = 'submit';
          _error = error is AuthFailure
              ? (error.fieldErrors.isEmpty
                  ? error.message
                  : error.fieldErrors.values.first
                      .replaceAll(RegExp(r'[\[\]]'), ''))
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
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Kembali'),
        Text(shortDate(_order.returnDate),
            style: Theme.of(context).textTheme.headlineSmall),
      ]);
    }
    final text = switch (_order.paymentStatus) {
      'review' =>
        'Bukti sudah diterima. Kamu tidak perlu mengirim ulang. Tunggu hasil pemeriksaan admin.',
      'expired' =>
        'Batas kirim bukti telah berakhir. Perbarui pesanan untuk melihat status dan pilihan pembayaran terbaru.',
      _ when _order.lastProofRejected =>
        'Bukti pembayaran ditolak. Pesanan belum dibatalkan. Perbaiki bukti sesuai catatan admin.',
      'partial' =>
        'DP sudah diterima. Lunasi sisa tagihan sebelum mengambil alat.',
      'paid' => _order.isReady
          ? 'Pembayaran lunas. Tunjukkan nomor pesanan saat mengambil alat.'
          : 'Pembayaran lunas. Tunggu konfirmasi pengambilan dari admin.',
      _ => 'Transfer sesuai tagihan, lalu unggah bukti pembayaran.',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.error)),
        if (!_order.canSubmitProof)
          const Text(
              'Pengiriman ulang bukti belum tersedia. Perbarui pesanan untuk memeriksa status terbaru.'),
      ],
    ]);
  }

  Widget _transfer() {
    final bank = _order.bank;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (bank?['is_demo'] == true)
        Container(
          padding: EdgeInsets.all(context.layout.space(4)),
          decoration: BoxDecoration(
              color: Theme.of(context)
                  .extension<OrderStatusColors>()![OrderTone.awaitingPayment]
                  .background,
              borderRadius: context.layout.controlRadius),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.warning_amber_outlined,
                color: Theme.of(context)
                    .extension<OrderStatusColors>()![OrderTone.awaitingPayment]
                    .foreground),
            SizedBox(width: context.layout.space(3)),
            Expanded(
                child: Text(
                    'SIMULASI · Jangan transfer uang. Rekening ini digunakan untuk pengujian.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .extension<OrderStatusColors>()![
                                OrderTone.awaitingPayment]
                            .foreground))),
          ]),
        ),
      SizedBox(height: context.layout.space(4)),
      PriceText('Transfer ${rupiah(_amount)}',
          style: Theme.of(context).textTheme.titleLarge),
      if (bank == null)
        const Text(
            'Info rekening belum tersedia. Perbarui pesanan atau hubungi admin.')
      else ...[
        Text('Ke rekening ${bank['bank_name'] ?? 'belum tersedia'}'),
        Row(children: [
          Expanded(
              child: SelectableText(
                  bank['account_number'] as String? ??
                      'Nomor rekening belum tersedia',
                  style: Theme.of(context).textTheme.titleLarge)),
          if (bank['account_number'] is String &&
              (bank['account_number'] as String).trim().isNotEmpty)
            IconButton(
                tooltip: 'Salin nomor rekening',
                onPressed: () async {
                  await Clipboard.setData(
                      ClipboardData(text: bank['account_number'] as String));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Nomor disalin')));
                  }
                },
                icon: const Icon(Icons.copy_outlined)),
        ]),
        Text('Atas nama: ${bank['account_holder'] ?? 'belum tersedia'}'),
      ],
      if (_order.paymentDueAt != null) ...[
        SizedBox(height: context.layout.space(3)),
        Text('Batas kirim bukti: ${wibDateTime(_order.paymentDueAt!)}'),
        Text(paymentCountdown(_order.paymentDueAt!, DateTime.now()),
            style: Theme.of(context).textTheme.titleLarge),
      ] else
        const Text('Tenggat kirim bukti belum tersedia.'),
      SizedBox(height: context.layout.space(4)),
      Text('Bukti transfer', style: Theme.of(context).textTheme.titleMedium),
      const Text(
          'JPG atau PNG, maksimal 5 MB. Nominal dan rekening tujuan harus terbaca.'),
      if (_proof != null) ...[
        SizedBox(height: context.layout.space(3)),
        Text(_filename!, key: const Key('selected-proof-name')),
        ClipRRect(
            borderRadius: context.layout.controlRadius,
            child: Image.memory(_proof!,
                height: 112,
                fit: BoxFit.contain,
                semanticLabel: 'Pratinjau bukti transfer',
                errorBuilder: (_, __, ___) => const Text(
                    'Pratinjau tidak dapat ditampilkan. Ganti file gambar.'))),
      ],
      OutlinedButton.icon(
          onPressed: _busy ? null : _pick,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(_picking
              ? 'Membuka gambar…'
              : _proof == null
                  ? 'Pilih bukti transfer'
                  : 'Ganti bukti transfer')),
      if (_busy) const Text('Tunggu proses yang sedang berlangsung.'),
    ]);
  }

  Widget _summary() => Container(
        padding: EdgeInsets.all(context.layout.space(5)),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: context.layout.cardRadius),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Ringkasan pesanan',
              style: Theme.of(context).textTheme.titleLarge),
          if (_order.items.isEmpty) const Text('Rincian alat belum tersedia.'),
          for (final item in _order.items)
            Padding(
                padding:
                    EdgeInsets.symmetric(vertical: context.layout.space(2)),
                child: Text('${item.productName} · ${item.quantity} unit',
                    style: Theme.of(context).textTheme.titleMedium)),
          _InfoRow('Ambil', shortDate(_order.pickupAt)),
          _InfoRow('Kembali', shortDate(_order.returnDate)),
          Text('${_order.rentalDays} hari sewa',
              style: Theme.of(context).textTheme.bodySmall),
          SizedBox(height: context.layout.space(3)),
          Text(switch (_order.paymentOption) {
            'full' => 'Bayar penuh',
            'deposit_50' => 'DP 50%',
            _ => 'Pilihan cara bayar tidak tercatat.'
          }),
          Divider(height: context.layout.space(6)),
          _InfoRow('Total sewa', rupiah(_order.totalRent)),
          _InfoRow('Pembayaran diterima', rupiah(_order.paidAmount)),
          _InfoRow('Sisa tagihan', rupiah(_order.remainingAmount)),
        ]),
      );
  Widget _payments() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Riwayat pembayaran',
            style: Theme.of(context).textTheme.titleLarge),
        if (_order.payments.isEmpty) const Text('Belum ada pembayaran.'),
        for (final payment in _order.payments.reversed)
          Padding(
              padding: EdgeInsets.symmetric(vertical: context.layout.space(3)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PriceText(rupiah((payment['amount'] as num).toInt())),
                    OrderStatusBadge(
                        label: switch (payment['status']) {
                          'pending' => 'Diperiksa',
                          'approved' => 'Diterima',
                          'rejected' => 'Ditolak',
                          _ => 'Status bukti belum tersedia'
                        },
                        tone: switch (payment['status']) {
                          'approved' => OrderTone.completed,
                          'rejected' => OrderTone.rejected,
                          _ => OrderTone.reviewing
                        }),
                    Text(
                        wibDateTime(
                            DateTime.parse(payment['created_at'] as String)),
                        style: Theme.of(context).textTheme.bodySmall),
                    if (payment['is_demo'] == true)
                      Text('Pembayaran simulasi',
                          style: Theme.of(context).textTheme.bodySmall),
                    if ((payment['review_note'] as String?)
                            ?.trim()
                            .isNotEmpty ==
                        true)
                      Text(payment['review_note'] as String),
                  ])),
      ]);
  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final showTransfer =
        _order.canSubmitProof && state.paymentRepository != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Rincian pesanan'), actions: [
        IconButton(
            tooltip: 'Perbarui pesanan',
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh))
      ]),
      bottomNavigationBar: showTransfer
          ? SafeArea(
              top: false,
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .4),
                  child: SingleChildScrollView(
                      padding: context.layout.pagePadding,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_sending) ...[
                              LinearProgressIndicator(
                                  value: _progress == 1 ? null : _progress,
                                  semanticsLabel: 'Proses unggah bukti'),
                              Text(_progress == 1
                                  ? 'Mengunggah bukti. Menunggu konfirmasi…'
                                  : 'Menyiapkan unggahan ${((_progress ?? 0) * 100).floor()}%'),
                            ],
                            FilledButton(
                                onPressed:
                                    _busy || _proof == null || _refreshFailed
                                        ? null
                                        : _submit,
                                child: Text(_sending
                                    ? 'Mengirim bukti…'
                                    : _order.lastProofRejected
                                        ? 'Kirim ulang bukti'
                                        : _order.bank?['is_demo'] == true
                                            ? 'Kirim bukti simulasi'
                                            : 'Kirim bukti pembayaran')),
                            if (_busy || _proof == null || _refreshFailed)
                              Text(
                                  _busy
                                      ? 'Tunggu proses yang sedang berlangsung.'
                                      : _refreshFailed
                                          ? 'Perbarui pesanan sebelum mengirim bukti.'
                                          : 'Pilih bukti transfer dulu',
                                  style: Theme.of(context).textTheme.bodySmall),
                          ]))))
          : null,
      body: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: context.layout.pagePadding,
              children: [
                OrderStatusBadge(
                    label: _order.customerStatus, tone: orderTone(_order)),
                SizedBox(height: context.layout.space(3)),
                SelectableText(_order.displayNumber,
                    style: Theme.of(context).textTheme.titleMedium),
                SizedBox(height: context.layout.space(3)),
                _message(),
                if (_loading)
                  const AppLoadingState(label: 'Memuat rincian pesanan…'),
                if (_error != null)
                  AppErrorState(message: _error!, onRetry: _retry),
                if (showTransfer) _transfer(),
                if (_order.isReady)
                  PickupInfoSection(
                      key: ValueKey('pickup-${_order.id}-$_pickupRevision')),
                SizedBox(height: context.layout.space(6)),
                _summary(),
                if (!_order.isClosed) ...[
                  SizedBox(height: context.layout.space(6)),
                  _payments()
                ],
                SizedBox(height: context.layout.space(6)),
              ])),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.symmetric(vertical: context.layout.space(1)),
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: context.layout.space(4),
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            PriceText(value, style: Theme.of(context).textTheme.bodyMedium),
          ]));
}
