import 'package:flutter/material.dart';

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
  void _select(int index) => setState(() => currentSelectedIndex = index);
  static const _labels = ['Beranda', 'Katalog', 'Pesanan', 'Profil'];
  static const _icons = [
    Icons.home_outlined,
    Icons.search,
    Icons.receipt_long_outlined,
    Icons.person_outline
  ];
  static const _selectedIcons = [
    Icons.home,
    Icons.search,
    Icons.receipt_long,
    Icons.person
  ];

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return Theme(
      data: AppTheme.commerceTheme(context),
      child: Scaffold(
        body: SafeArea(
            child: IndexedStack(index: currentSelectedIndex, children: [
          HomeScreen(onOpenCatalog: () => _select(1)),
          const ProductsScreen(embedded: true),
          OrderHistoryScreen(embedded: true, onOpenCatalog: () => _select(1)),
          ProfileScreen(embedded: true, onOpenOrders: () => _select(2)),
        ])),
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
                tooltip: _labels[i],
                icon: Icon(_icons[i]),
                selectedIcon: Icon(_selectedIcons[i]),
              ),
          ],
        ),
      ),
    );
  }
}
