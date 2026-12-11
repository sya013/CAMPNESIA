import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../helper/global_state.dart';
import '../theme.dart';
import 'home/home_screen.dart';
import 'orders/order_history_screen.dart';
import 'products/products_screen.dart';
import 'profile/profile_screen.dart';

class InitScreen extends StatefulWidget {
  const InitScreen({super.key});
  static String routeName = '/';
  @override
  State<InitScreen> createState() => _InitScreenState();
}

class _InitScreenState extends State<InitScreen> {
  int currentSelectedIndex = 0;
  final Set<int> _visitedTabs = {0};

  void _select(int index) {
    if (currentSelectedIndex == index) return;
    setState(() {
      _visitedTabs.add(index);
      currentSelectedIndex = index;
    });
  }

  Widget _tab(int index) => switch (index) {
    0 => HomeScreen(onOpenCatalog: () => _select(1)),
    1 => const ProductsScreen(embedded: true),
    2 => OrderHistoryScreen(embedded: true, onOpenCatalog: () => _select(1)),
    3 => ProfileScreen(embedded: true, onOpenOrders: () => _select(2)),
    _ => throw RangeError.index(index, _labels),
  };
  static const _labels = ['Beranda', 'Katalog', 'Pesanan', 'Profil'];
  static const _icons = [
    Icons.home_outlined,
    Icons.search,
    Icons.receipt_long_outlined,
    Icons.person_outline,
  ];
  static const _selectedIcons = [
    Icons.home,
    Icons.search,
    Icons.receipt_long,
    Icons.person,
  ];

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final unpaidCount = context.select<GlobalState, int>(
      (state) => state.orders
          .where((order) => order.canSubmitProof && order.remainingAmount > 0)
          .length,
    );
    Widget destinationIcon(int index, {bool selected = false}) {
      final icon = Icon(selected ? _selectedIcons[index] : _icons[index]);
      if (index != 2) return icon;
      return Badge(
        isLabelVisible: unpaidCount > 0,
        label: Text(unpaidCount > 99 ? '99+' : '$unpaidCount'),
        child: icon,
      );
    }

    return Theme(
      data: AppTheme.commerceTheme(context),
      child: Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: currentSelectedIndex,
            children: [
              for (var index = 0; index < _labels.length; index++)
                TickerMode(
                  enabled: index == currentSelectedIndex,
                  child: _visitedTabs.contains(index)
                      ? _tab(index)
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          height: 80 + (scale - 1).clamp(0, double.infinity) * 24,
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: currentSelectedIndex,
          onDestinationSelected: _select,
          destinations: [
            for (var i = 0; i < _labels.length; i++)
              NavigationDestination(
                label: _labels[i],
                tooltip: i == 2 && unpaidCount > 0
                    ? 'Pesanan, $unpaidCount perlu pembayaran'
                    : _labels[i],
                icon: destinationIcon(i),
                selectedIcon: destinationIcon(i, selected: true),
              ),
          ],
        ),
      ),
    );
  }
}
