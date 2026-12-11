import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_repository.dart';
import '../helper/global_state.dart';
import '../helper/rental_repository.dart';
import '../screens/orders/order_detail_screen.dart';

class PaymentNotificationButton extends StatefulWidget {
  const PaymentNotificationButton({super.key});
  @override
  State<PaymentNotificationButton> createState() =>
      _PaymentNotificationButtonState();
}

class _PaymentNotificationButtonState extends State<PaymentNotificationButton>
    with WidgetsBindingObserver {
  Timer? _timer;
  int _count = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    scheduleMicrotask(_refresh);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          TickerMode.valuesOf(context).enabled &&
          ModalRoute.of(context)?.isCurrent == true) {
        _refresh();
      }
    });
  }

  Future<void> _refresh() async {
    if (!mounted || _loading) return;
    final state = context.read<GlobalState>();
    final repo = state.rentalRepository;
    if (state.userId == 0 || repo is! NotificationRepository) return;
    _loading = true;
    try {
      final count = await (repo as NotificationRepository)
          .unreadNotificationCount();
      if (mounted) setState(() => _count = count);
    } catch (_) {
      // Background checks keep the last known count; the inbox offers retry.
    } finally {
      _loading = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.of(context)?.isCurrent == true) {
      _refresh();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _count == 0 ? 'Notifikasi' : 'Notifikasi, $_count belum dibaca',
    icon: Badge(
      isLabelVisible: _count > 0,
      label: Text(_count > 99 ? '99+' : '$_count'),
      child: const Icon(Icons.notifications_none_rounded),
    ),
    onPressed: () async {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const PaymentNotificationsScreen(),
        ),
      );
      if (mounted) _refresh();
    },
  );
}

class PaymentNotificationsScreen extends StatefulWidget {
  const PaymentNotificationsScreen({super.key});
  @override
  State<PaymentNotificationsScreen> createState() =>
      _PaymentNotificationsScreenState();
}

class _PaymentNotificationsScreenState extends State<PaymentNotificationsScreen>
    with WidgetsBindingObserver {
  final List<Map<String, dynamic>> _items = [];
  Timer? _timer;
  bool _loading = false, _more = false, _opening = false;
  int _page = 0;
  String? _error;

  NotificationRepository? get _repo {
    final repo = context.read<GlobalState>().rentalRepository;
    return repo is NotificationRepository
        ? repo as NotificationRepository
        : null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true &&
          !_opening) {
        _load();
      }
    });
  }

  Future<void> _load({bool next = false}) async {
    if (_loading || !mounted) return;
    final repo = _repo;
    if (repo == null) {
      setState(() => _error = 'Masuk untuk melihat notifikasi pembayaran.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = next ? _page + 1 : 1;
      final result = await repo.loadNotifications(page: page);
      if (!mounted) return;
      setState(() {
        if (!next) _items.clear();
        _items.addAll((result['data'] as List).cast<Map<String, dynamic>>());
        _page = page;
        _more = (result['links'] as Map?)?['next'] != null;
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is AuthFailure
              ? error.message
              : 'Notifikasi belum dapat dimuat. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Map<String, dynamic> item) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final id = item['order_id']?.toString();
      final state = context.read<GlobalState>();
      final order = id == null ? null : await state.refreshOrder(id);
      if (!mounted) return;
      await _repo?.readNotification(item['id'] as String);
      if (!mounted) return;
      setState(() => item['is_read'] = true);
      if (order != null) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(order: order),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is AuthFailure
                  ? error.message
                  : 'Pesanan belum dapat dibuka. Coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifikasi')),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (_loading || _opening) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(_error!),
                  TextButton(
                    onPressed: _loading ? null : _load,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          if (!_loading && _error == null && _items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada notifikasi. Hasil verifikasi pembayaran akan muncul di sini.',
              ),
            ),
          for (final item in _items)
            ListTile(
              enabled: !_opening,
              leading: Icon(
                item['is_read'] == true
                    ? Icons.notifications_none
                    : Icons.notifications_active_outlined,
              ),
              title: Text(
                item['title'] as String,
                style: TextStyle(
                  fontWeight: item['is_read'] == true
                      ? FontWeight.normal
                      : FontWeight.bold,
                ),
              ),
              subtitle: Text(item['message'] as String),
              trailing: item['order_id'] == null
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: () => _open(item),
            ),
          if (_more)
            TextButton(
              onPressed: _loading ? null : () => _load(next: true),
              child: const Text('Muat lebih banyak'),
            ),
        ],
      ),
    ),
  );
}
