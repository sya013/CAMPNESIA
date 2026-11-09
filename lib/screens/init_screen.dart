import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../components/rental_guide.dart';
import '../constants.dart';
import '../helper/global_state.dart';
import '../theme.dart';
import 'auth/components/auth_style.dart';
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
    Icons.grid_view_outlined,
    Icons.receipt_long_outlined,
    Icons.person_outline
  ];
  static const _selectedIcons = [
    Icons.home,
    Icons.grid_view,
    Icons.receipt_long,
    Icons.person
  ];

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1000;
    final name = context.watch<GlobalState>().userName;
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final pages = [
      HomeScreen(onOpenCatalog: () => _select(1)),
      const ProductsScreen(embedded: true),
      OrderHistoryScreen(embedded: true, onOpenCatalog: () => _select(1)),
      ProfileScreen(embedded: true, onOpenOrders: () => _select(2)),
    ];
    return Theme(
      data: AppTheme.commerceTheme(context).copyWith(
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: CampnesiaColors.surface,
          indicatorColor: CampnesiaColors.softGreen,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontFamily: CampnesiaTypography.family,
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w400,
              color: states.contains(WidgetState.selected)
                  ? CampnesiaColors.primary
                  : CampnesiaColors.muted)),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? CampnesiaColors.primary
                  : CampnesiaColors.muted)),
        ),
      ),
      child: Scaffold(
        backgroundColor: CampnesiaColors.background,
        body: SafeArea(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (desktop)
              Container(
                width: 224,
                decoration: const BoxDecoration(
                    color: CampnesiaColors.surface,
                    border: Border(
                        right: BorderSide(color: CampnesiaColors.border))),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                          child: SingleChildScrollView(
                              child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Padding(
                              padding: EdgeInsets.fromLTRB(24, 32, 24, 10),
                              child: CampnesiaWordmark()),
                          const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 24),
                              child: Text('Perlengkapan untuk perjalananmu.',
                                  style: TextStyle(
                                      color: CampnesiaColors.muted,
                                      fontSize: 12,
                                      height: 1.6))),
                          const SizedBox(height: 32),
                          for (var i = 0; i < _labels.length; i++)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                              child: Semantics(
                                selected: currentSelectedIndex == i,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                      alignment: Alignment.centerLeft,
                                      foregroundColor: currentSelectedIndex == i
                                          ? CampnesiaColors.primary
                                          : CampnesiaColors.muted,
                                      backgroundColor: currentSelectedIndex == i
                                          ? CampnesiaColors.softGreen
                                          : Colors.transparent,
                                      minimumSize: const Size(0, 50),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 14),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12))),
                                  onPressed: () => _select(i),
                                  child: Row(children: [
                                    Icon(
                                        currentSelectedIndex == i
                                            ? _selectedIcons[i]
                                            : _icons[i],
                                        size: 21),
                                    const SizedBox(width: 14),
                                    Expanded(child: Text(_labels[i])),
                                  ]),
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          Padding(
                              padding: const EdgeInsets.all(16),
                              child: OutlinedButton.icon(
                                  onPressed: () => showRentalGuide(context),
                                  icon:
                                      const Icon(Icons.help_outline, size: 18),
                                  label: const Text('Panduan sewa'))),
                        ],
                      ))),
                      const Divider(height: 1),
                      Material(
                          color: Colors.transparent,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: CampnesiaColors.softGreen,
                                child: Text(
                                    name.trim().isEmpty
                                        ? 'P'
                                        : name
                                            .trim()
                                            .characters
                                            .first
                                            .toUpperCase(),
                                    style: const TextStyle(
                                        color: CampnesiaColors.primary,
                                        fontWeight: FontWeight.w700))),
                            title: Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700)),
                            subtitle: const Text('Akun penyewa',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: CampnesiaColors.muted)),
                            onTap: () => _select(3),
                          )),
                    ]),
              ),
            Expanded(
                child:
                    IndexedStack(index: currentSelectedIndex, children: pages)),
          ]),
        ),
        bottomNavigationBar: desktop
            ? null
            : DecoratedBox(
                decoration: const BoxDecoration(
                    border:
                        Border(top: BorderSide(color: CampnesiaColors.border))),
                child: NavigationBar(
                  height: 76 + math.max(0, scale - 1) * 24,
                  elevation: 0,
                  selectedIndex: currentSelectedIndex,
                  onDestinationSelected: _select,
                  destinations: [
                    for (var i = 0; i < _labels.length; i++)
                      NavigationDestination(
                          icon: Icon(_icons[i]),
                          selectedIcon: Icon(_selectedIcons[i]),
                          label: _labels[i])
                  ],
                ),
              ),
      ),
    );
  }
}
