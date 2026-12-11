import 'package:flutter/material.dart';

import '../../components/quick_categories.dart';
import '../../constants.dart';
import '../../theme.dart';
import '../products/products_screen.dart';
import '../popular_destinations/popular_destinations_screen.dart';
import '../camping_guide/camping_guide_screen.dart';
import '../favorite/favorite_screen.dart';
import '../rental_package/rental_package_detail_screen.dart';
import 'components/camping_guide.dart';
import 'components/destination_recommendations.dart';
import 'components/home_header.dart';
import 'components/popular_destinations.dart';
import 'components/popular_product.dart';
import 'components/rental_banner.dart';
import 'components/rental_packages.dart';
import 'components/search_results.dart';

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
  String searchQuery = '';

  final GlobalKey _recommendationKey = GlobalKey();

  bool get showDefaultHome => searchQuery.isEmpty;

  void updateSearch(String value) {
    final keyword = value.trim();

    if (searchQuery == keyword) return;

    setState(() {
      searchQuery = keyword;
    });
  }

  void browse() {
    if (widget.onOpenCatalog != null) {
      widget.onOpenCatalog!();
    } else {
      Navigator.pushNamed(context, ProductsScreen.routeName);
    }
  }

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

  void _openCategory(String category) {
    if (category == 'Rental Alat') {
      browse();
      return;
    }
    final Widget page = switch (category) {
      'Camping Ground' => const PopularDestinationsScreen(),
      'Panduan Camping' => const CampingGuideScreen(),
      'Wishlist' => const FavoriteScreen(),
      _ => throw ArgumentError.value(category, 'category'),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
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
                    HomeHeader(
                      onSearch: updateSearch,
                      onSearchChanged: updateSearch,
                    ),

                    const SizedBox(height: 24),

                    if (showDefaultHome) ...[
                      RentalBanner(
                        onExploreRecommendations: _scrollToRecommendations,
                        onExploreCatalog: browse,
                      ),

                      const SizedBox(height: 16),

                      QuickCategories(onCategoryTap: _openCategory),

                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: CampnesiaColors.panel,
                          borderRadius: context.layout.controlRadius,
                        ),
                        child: const Wrap(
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
                      ),

                      const SizedBox(height: 24),

                      KeyedSubtree(
                        key: _recommendationKey,
                        child: DestinationRecommendations(
                          showEquipmentSelection: widget.showEquipmentSelection,
                        ),
                      ),

                      const SizedBox(height: 24),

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

                      const PopularProducts(),

                      const SizedBox(height: 24),

                      const PopularDestinations(),

                      const SizedBox(height: 24),

                      const CampingGuideSection(),

                      const SizedBox(height: 24),
                    ] else ...[
                      SearchResults(query: searchQuery),
                      const SizedBox(height: 24),
                    ],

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
