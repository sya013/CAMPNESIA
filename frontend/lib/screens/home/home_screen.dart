import 'package:flutter/material.dart';

import '../../components/rental_guide.dart';
import '../../constants.dart';
import '../../theme.dart';
import '../products/products_screen.dart';
import '../rental_package/rental_package_detail_screen.dart';
import 'components/categories.dart';
import 'components/destination_recommendations.dart';
import 'components/home_header.dart';
import 'components/popular_product.dart';
import 'components/rental_banner.dart';
import 'components/rental_packages.dart';

class HomeScreen extends StatelessWidget {
  static String routeName = '/home';

  const HomeScreen({
    super.key,
    this.onOpenCatalog,
    this.showEquipmentSelection = const bool.fromEnvironment(
      'CAMPNESIA_SHOW_CHECKLIST',
    ),
  });

  final VoidCallback? onOpenCatalog;
  final bool showEquipmentSelection;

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
            padding: EdgeInsets.all(context.layout.space(wide ? 8 : 4)),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HomeHeader(onSearch: (_) => browse()),
                    SizedBox(height: context.layout.space(3)),
                    const Categories(),
                    SizedBox(height: context.layout.space(3)),
                    const RentalBanner(),
                    const SizedBox(height: 8),

                    DestinationRecommendations(
                      showEquipmentSelection: showEquipmentSelection,
                    ),

                    const SizedBox(height: 24),

                    // Rental Packages
                    RentalPackages(
                      onPackageSelected: (package) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                RentalPackageDetailScreen(package: package),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    PopularProducts(onBrowse: browse),

                    const SizedBox(height: 24),

                    const Wrap(
                      spacing: 24,
                      runSpacing: 12,
                      children: [
                        _ServiceNote(
                          icon: Icons.storefront_outlined,
                          text: 'Ambil langsung di toko',
                        ),
                        _ServiceNote(
                          icon: Icons.payments_outlined,
                          text: 'Uang muka mulai 50%',
                        ),
                        _ServiceNote(
                          icon: Icons.event_available_outlined,
                          text: 'Sewa sesuai tanggalmu',
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),

                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 24,
                      runSpacing: 12,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 540),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pertama kali menyewa?',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Pilih alat, tentukan tanggal '
                                'ambil dan kembali, lalu '
                                'ajukan sewa. Admin akan '
                                'memeriksa pesananmu.',
                                style: TextStyle(
                                  color: CampnesiaColors.muted,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => showRentalGuide(context),
                          icon: const Icon(Icons.help_outline, size: 18),
                          label: const Text('Baca panduan sewa'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceNote extends StatelessWidget {
  const _ServiceNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: CampnesiaColors.muted),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontFamily: CampnesiaTypography.family),
        ),
      ),
    ],
  );
}
