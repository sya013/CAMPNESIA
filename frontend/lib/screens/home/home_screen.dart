import 'package:flutter/material.dart';

import '../../components/rental_guide.dart';
import '../../constants.dart';
import '../../theme.dart';
import '../products/products_screen.dart';
import 'components/home_header.dart';
import 'components/popular_product.dart';
import 'components/rental_banner.dart';
import 'components/search_results.dart';
import 'components/equipment_checklist.dart';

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
  String selectedFilter = 'Semua';
  String selectedPurpose = 'semua';

  // Filter jenis konten.
  static const filters = ['Semua', 'Destinasi', 'Perlengkapan', 'Artikel'];

  // Filter tujuan camping.
  static const purposes = {
    'semua': 'Semua',
    'gunung': 'Gunung',
    'pantai': 'Pantai',
    'piknik': 'Piknik',
  };

  static const purposeIcons = {
    'semua': Icons.grid_view_rounded,
    'gunung': Icons.terrain_rounded,
    'pantai': Icons.beach_access_rounded,
    'piknik': Icons.park_outlined,
  };

  void updateSearch(String value) {
    final keyword = value.trim();

    if (searchQuery == keyword) return;

    setState(() {
      searchQuery = keyword;

      if (searchQuery.isEmpty) {
        selectedFilter = 'Semua';
        selectedPurpose = 'semua';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    void browse() {
      if (widget.onOpenCatalog != null) {
        widget.onOpenCatalog!();
      } else {
        Navigator.pushNamed(context, ProductsScreen.routeName);
      }
    }

    final wide = MediaQuery.sizeOf(context).width >= 1000;

    final showDefaultHome =
        searchQuery.isEmpty &&
        selectedFilter == 'Semua' &&
        selectedPurpose == 'semua';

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
                    HomeHeader(
                      onSearch: updateSearch,
                      onSearchChanged: updateSearch,
                    ),

                    SizedBox(height: context.layout.space(3)),

                    // Filter jenis konten.
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: filters.map((filter) {
                        final selected = selectedFilter == filter;

                        return ChoiceChip(
                          label: Text(filter),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: CampnesiaColors.primary,
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : CampnesiaColors.text,
                          ),
                          onSelected: (_) {
                            setState(() {
                              selectedFilter = filter;
                            });
                          },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 24),

                    // Hero Banner pada Beranda awal.
                    if (showDefaultHome) ...[
                      const RentalBanner(),
                      const SizedBox(height: 24),
                    ],

                    // Filter tujuan camping.
                    Text(
                      'Mau camping ke mana?',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Temukan rekomendasi sesuai tujuanmu.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),

                    const SizedBox(height: 16),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final purpose in purposes.entries) ...[
                          if (purpose.key != 'semua') const SizedBox(width: 8),

                          Expanded(
                            child: _PurposeCard(
                              label: purpose.value,
                              icon: purposeIcons[purpose.key]!,
                              selected: selectedPurpose == purpose.key,
                              onTap: () {
                                setState(() {
                                  selectedPurpose = purpose.key;
                                });
                              },
                            ),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Konten yang mengikuti filter
                    // dan kata kunci pencarian.
                    if (!showDefaultHome)
                      SearchResults(
                        query: searchQuery,
                        selectedFilter: selectedFilter,
                        selectedPurpose: selectedPurpose,
                      )
                    else ...[
                      // Destinasi populer akan
                      // ditambahkan setelah integrasi.

                      // Peralatan sewa.
                      PopularProducts(onBrowse: browse),

                      // Paket penyewaan dan artikel camping
                      // akan ditambahkan setelah integrasi.
                    ],

                    // Akses checklist perlengkapan.
                    if (widget.showEquipmentSelection &&
                        searchQuery.isEmpty &&
                        (selectedFilter == 'Semua' ||
                            selectedFilter == 'Perlengkapan'))
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const EquipmentChecklist(),
                            ),
                          ),
                          child: const Text('Pilih perlengkapan'),
                        ),
                      ),

                    const SizedBox(height: 32),

                    const Divider(),

                    const SizedBox(height: 16),

                    // Informasi layanan.
                    // Selalu tampil tanpa mengikuti filter.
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
                    // Selalu berada di bagian paling bawah.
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

// Komponen kartu tujuan camping.
class _PurposeCard extends StatelessWidget {
  const _PurposeCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? CampnesiaColors.primary : CampnesiaColors.panel,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 26,
                  color: selected ? Colors.white : CampnesiaColors.primary,
                ),

                const SizedBox(height: 8),

                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected ? Colors.white : CampnesiaColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Komponen informasi layanan.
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
