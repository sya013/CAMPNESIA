import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../products/products_screen.dart';

class RentalBanner extends StatefulWidget {
  const RentalBanner({
    super.key,
    this.onExploreRecommendations,
    this.onExploreCatalog,
    this.onExploreDestinations,
  });

  final VoidCallback? onExploreRecommendations;
  final VoidCallback? onExploreCatalog;
  final VoidCallback? onExploreDestinations;

  @override
  State<RentalBanner> createState() => _RentalBannerState();
}

class _RentalBannerState extends State<RentalBanner> {
  final PageController _pageController = PageController();
  final GlobalKey _recommendationAnchor = GlobalKey();

  Timer? _timer;
  int _currentPage = 0;

  // Data ketiga slide Hero Banner.
  static const List<_HeroSlide> _slides = [
    _HeroSlide(
      image: 'assets/images/hero_camping.png',
      category: 'REKOMENDASI CAMPING',
      title: 'Petualangan dimulai di sini!',
      description: 'Jelajahi alam bersama Campnesia.',
      buttonText: 'Jelajahi Sekarang',
    ),
    _HeroSlide(
      image: 'assets/images/hero_destination.png',
      category: 'DESTINASI UNGGULAN',
      title: 'Temukan keindahan alam Indonesia',
      description: 'Temukan inspirasi untuk petualangan berikutnya.',
      buttonText: 'Lihat Destinasi',
    ),
    _HeroSlide(
      image: 'assets/images/hero_equipment.png',
      category: 'PERLENGKAPAN CAMPING',
      title: 'Siap untuk petualanganmu?',
      description: 'Lengkapi kebutuhan camping dengan praktis.',
      buttonText: 'Lihat Perlengkapan',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startAutoSlide();
  }

  // Pergantian slide otomatis setiap 5 detik.
  void _startAutoSlide() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted ||
          !TickerMode.valuesOf(context).enabled ||
          !_pageController.hasClients) {
        return;
      }

      final nextPage = (_currentPage + 1) % _slides.length;

      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  // Membuka slide melalui indikator.
  void _goToPage(int index) {
    if (!_pageController.hasClients) return;

    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );

    _startAutoSlide();
  }

  // Scroll menuju bagian rekomendasi di Beranda.
  void _scrollToRecommendations() {
    if (widget.onExploreRecommendations != null) {
      widget.onExploreRecommendations!();
      return;
    }

    final target = _recommendationAnchor.currentContext;

    if (target == null) return;

    Scrollable.ensureVisible(
      target,
      alignment: 0.0,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
    );
  }

  // Fungsi tombol CTA setiap slide.
  void _openSlide(int index) {
    // Slide 1: rekomendasi camping.
    if (index == 0) {
      _scrollToRecommendations();
      return;
    }

    // Slide 2: destinasi unggulan.
    if (index == 1) {
      if (widget.onExploreDestinations != null) {
        widget.onExploreDestinations!();
      } else {
        _scrollToRecommendations();
      }
      return;
    }

    // Slide 3: katalog perlengkapan.
    if (widget.onExploreCatalog != null) {
      widget.onExploreCatalog!();
      return;
    }

    Navigator.pushNamed(context, ProductsScreen.routeName);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;

            final textScale = MediaQuery.textScalerOf(context).scale(1.0);

            final bannerHeight = isWide
                ? (textScale > 1.5 ? 430.0 : 290.0)
                : (textScale > 1.5
                      ? 430.0
                      : textScale > 1.2
                      ? 340.0
                      : 250.0);

            return SizedBox(
              height: bannerHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });

                    _startAutoSlide();
                  },
                  itemBuilder: (context, index) {
                    return _buildBanner(context, _slides[index], index);
                  },
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 12),

        // Indikator halaman carousel.
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_slides.length, (index) {
            final isActive = _currentPage == index;

            return Semantics(
              button: true,
              selected: isActive,
              label: 'Slide ${index + 1}',
              child: GestureDetector(
                onTap: () => _goToPage(index),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: isActive ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isActive
                          ? CampnesiaColors.primary
                          : CampnesiaColors.muted.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),

        // Titik scroll di bawah Hero Banner.
        SizedBox(key: _recommendationAnchor, height: 1),
      ],
    );
  }

  Widget _buildBanner(BuildContext context, _HeroSlide slide, int index) {
    final buttonText = index == 1 && widget.onExploreDestinations == null
        ? 'Lihat Rekomendasi'
        : slide.buttonText;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Gambar background.
        Image.asset(
          slide.image,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (_, error, stackTrace) {
            return const ColoredBox(color: CampnesiaColors.primary);
          },
        ),

        // Gradasi gelap agar tulisan tetap terbaca.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xDB000000), Color(0x85000000), Color(0x20000000)],
            ),
          ),
        ),

        // Judul, deskripsi, dan tombol CTA.
        Padding(
          padding: const EdgeInsets.all(18),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slide.category,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    slide.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    slide.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tombol CTA dengan efek glassmorphism.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: ElevatedButton.icon(
                        onPressed: () => _openSlide(index),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          foregroundColor: Colors.white,
                          surfaceTintColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: Text(
                          buttonText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Model data slide Hero Banner.
class _HeroSlide {
  const _HeroSlide({
    required this.image,
    required this.category,
    required this.title,
    required this.description,
    required this.buttonText,
  });

  final String image;
  final String category;
  final String title;
  final String description;
  final String buttonText;
}
