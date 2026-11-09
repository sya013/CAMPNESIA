import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../components/rental_guide.dart';
import '../../constants.dart';
import '../../helper/global_state.dart';
import '../../theme.dart';
import '../products/products_screen.dart';
import 'components/categories.dart';
import 'components/discount_banner.dart';
import 'components/home_header.dart';
import 'components/popular_product.dart';
import 'components/special_offers.dart';

class HomeScreen extends StatelessWidget {
  static String routeName = '/home';
  const HomeScreen({super.key, this.onOpenCatalog});
  final VoidCallback? onOpenCatalog;

  @override
  Widget build(BuildContext context) {
    void browse() {
      if (onOpenCatalog != null) {
        onOpenCatalog!();
      } else {
        Navigator.pushNamed(context, ProductsScreen.routeName);
      }
    }

    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return Theme(
      data: AppTheme.commerceTheme(context),
      child: Scaffold(
        backgroundColor: CampnesiaColors.background,
        body: SafeArea(
            child: SingleChildScrollView(
          key: const PageStorageKey('home-scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(wide ? 32 : 20),
          child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HomeHeader(onSearch: browse),
                      const SizedBox(height: 28),
                      DiscountBanner(onBrowse: () {
                        context.read<GlobalState>().resetFilters();
                        browse();
                      }),
                      const SizedBox(height: 20),
                      const Wrap(spacing: 24, runSpacing: 12, children: [
                        _ServiceNote(
                            icon: Icons.storefront_outlined,
                            text: 'Ambil langsung di toko'),
                        _ServiceNote(
                            icon: Icons.payments_outlined,
                            text: 'Uang muka mulai 50%'),
                        _ServiceNote(
                            icon: Icons.event_available_outlined,
                            text: 'Sewa sesuai tanggalmu'),
                      ]),
                      const SizedBox(height: 32),
                      const Text('Pilih kebutuhanmu',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      const Categories(),
                      const SizedBox(height: 28),
                      PopularProducts(onBrowse: browse),
                      const SizedBox(height: 32),
                      SpecialOffers(onCategory: (category) {
                        final state = context.read<GlobalState>();
                        state.resetFilters();
                        state.setSelectedCategory(category);
                        browse();
                      }),
                      const SizedBox(height: 36),
                      const Divider(),
                      const SizedBox(height: 20),
                      Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            const Text(
                                'Sewa lebih mudah, dari pilih sampai kembali.',
                                style: TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.w700)),
                            TextButton.icon(
                                onPressed: () => showRentalGuide(context),
                                icon: const Icon(Icons.arrow_forward, size: 18),
                                iconAlignment: IconAlignment.end,
                                label: const Text('Panduan sewa')),
                          ]),
                      const SizedBox(height: 20),
                      LayoutBuilder(builder: (context, bounds) {
                        final children = [
                          for (var i = 0; i < rentalSteps.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('0${i + 1}',
                                        style: const TextStyle(
                                            color: CampnesiaColors.primary,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 10),
                                    Text(rentalSteps[i].$1,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 8),
                                    Text(rentalSteps[i].$2,
                                        style: const TextStyle(
                                            color: CampnesiaColors.muted,
                                            height: 1.6)),
                                  ]),
                            ),
                        ];
                        return bounds.maxWidth < 700
                            ? Column(children: children)
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                    for (var i = 0;
                                        i < children.length;
                                        i++) ...[
                                      if (i > 0) const SizedBox(width: 28),
                                      Expanded(child: children[i]),
                                    ],
                                  ]);
                      }),
                      const SizedBox(height: 12),
                    ]),
              )),
        )),
      ),
    );
  }
}

class _ServiceNote extends StatelessWidget {
  const _ServiceNote({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18, color: CampnesiaColors.primary),
        const SizedBox(width: 8),
        Flexible(
            child: Text(text,
                style: const TextStyle(
                    color: CampnesiaColors.muted, fontSize: 12))),
      ]);
}
