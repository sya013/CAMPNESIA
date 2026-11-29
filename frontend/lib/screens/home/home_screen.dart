import 'package:flutter/material.dart';

import '../../components/rental_guide.dart';
import '../../constants.dart';
import '../../theme.dart';
import '../products/products_screen.dart';
import 'components/categories.dart';
import 'components/destination_recommendations.dart';
import 'components/home_header.dart';
import 'components/popular_product.dart';
import 'components/rental_banner.dart';

class HomeScreen extends StatefulWidget {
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
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Titik tujuan scroll dari Hero Banner.
  final GlobalKey _recommendationKey = GlobalKey();

  // Scroll menuju rekomendasi camping.
  void _scrollToRecommendations() {
    final target = _recommendationKey.currentContext;

    if (target == null) return;

    Scrollable.ensureVisible(
      target,
      alignment: 0.0,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
    );
  }

  // Membuka halaman katalog perlengkapan.
  void browse() {
    if (widget.onOpenCatalog != null) {
      widget.onOpenCatalog!();
    } else {
      Navigator.pushNamed(context, ProductsScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    // Header dan Search.
                    HomeHeader(onSearch: (_) => browse()),

                    SizedBox(height: context.layout.space(3)),

                    // Kategori.
                    const Categories(),

                    SizedBox(height: context.layout.space(3)),

                    // Hero Banner.
                    RentalBanner(
                      onExploreRecommendations: _scrollToRecommendations,
                      onExploreCatalog: browse,
                    ),

                    const SizedBox(height: 16),

                    // Tujuan scroll tombol Jelajahi Sekarang.
                    KeyedSubtree(
                      key: _recommendationKey,
                      child: DestinationRecommendations(
                        showEquipmentSelection: widget.showEquipmentSelection,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Peralatan sewa.
                    PopularProducts(onBrowse: browse),

                    const SizedBox(height: 24),

                    // Informasi layanan.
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

                    // Panduan penyewaan.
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
                                'Pilih alat, tentukan tanggal ambil dan kembali, lalu ajukan sewa. Admin akan memeriksa pesananmu.',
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
  Widget build(BuildContext context) {
    return Row(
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
}
