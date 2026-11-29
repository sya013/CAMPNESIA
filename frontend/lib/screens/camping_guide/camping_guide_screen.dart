import 'package:flutter/material.dart';

import 'data/guide_data.dart';
import 'guide_detail_screen.dart';
import 'camping_checklist_screen.dart';

class CampingGuideScreen extends StatelessWidget {
  const CampingGuideScreen({super.key});

  static const String routeName = '/camping-guide';

  void openGuide(BuildContext context, CampingGuide guide) {
    if (guide.id == 'checklist') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CampingChecklistScreen()),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GuideDetailScreen(guide: guide)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Panduan Camping',
          style: TextStyle(
            fontFamily: 'Montserrat',
            color: GuideColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: GuideColors.textPrimary,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 950),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero banner
                    const _GuideHeroBanner(),

                    const SizedBox(height: 30),

                    // Judul kategori panduan
                    const Text(
                      'Jelajahi Panduan',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: GuideColors.textPrimary,
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Temukan panduan sesuai kebutuhanmu.',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        color: GuideColors.textSecondary,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Daftar kategori panduan
                    for (final guide in campingGuides)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _GuideCategoryCard(
                          guide: guide,
                          onTap: () => openGuide(context, guide),
                        ),
                      ),

                    const SizedBox(height: 4),

                    // Informasi tambahan compact
                    const _CampingTipsCard(),

                    const SizedBox(height: 28),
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

// Hero banner dengan foto nyata
class _GuideHeroBanner extends StatelessWidget {
  const _GuideHeroBanner();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 650;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: GuideColors.primary,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: GuideColors.primary.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto hero
              SizedBox(
                width: double.infinity,
                height: wide ? 320 : 190,
                child: Image.asset(
                  GuideAssets.hero,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => const ColoredBox(
                    color: GuideColors.primary,
                    child: Center(
                      child: Icon(
                        Icons.landscape_outlined,
                        color: Colors.white,
                        size: 60,
                      ),
                    ),
                  ),
                ),
              ),

              // Konten hero
              Padding(
                padding: EdgeInsets.all(wide ? 30 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.explore_outlined,
                          color: GuideColors.orange,
                          size: 19,
                        ),

                        SizedBox(width: 8),

                        Flexible(
                          child: Text(
                            'Campnesia Adventure',
                            style: TextStyle(
                              fontFamily: 'Lato',
                              color: GuideColors.orange,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Text(
                      'Petualangan dimulai dari sini.',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: Colors.white,
                        fontSize: wide ? 34 : 25,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Bekali dirimu dengan pengetahuan '
                      'dan persiapan sebelum menjelajahi alam.',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        color: Color(0xFFE6F1EC),
                        fontSize: 15,
                        height: 1.7,
                      ),
                    ),

                    const SizedBox(height: 22),

                    Row(
                      children: [
                        const Icon(
                          Icons.menu_book_outlined,
                          color: GuideColors.orange,
                          size: 20,
                        ),

                        const SizedBox(width: 9),

                        Flexible(
                          child: Text(
                            '${campingGuides.length} kategori panduan',
                            style: const TextStyle(
                              fontFamily: 'Lato',
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Card kategori panduan
class _GuideCategoryCard extends StatelessWidget {
  const _GuideCategoryCard({required this.guide, required this.onTap});

  final CampingGuide guide;
  final VoidCallback onTap;

  String get categoryLabel {
    switch (guide.id) {
      case 'beginner':
        return 'Pemula';
      case 'checklist':
        return 'Checklist';
      case 'tent':
        return 'Tutorial';
      case 'safety':
        return 'Keselamatan';
      default:
        return 'Perencanaan';
    }
  }

  String get categoryInfo {
    if (guide.id == 'checklist') {
      return '25 perlengkapan';
    }

    return '${guide.sections.length} topik panduan';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: GuideColors.textPrimary.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: GuideColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 650;
              final compact = constraints.maxWidth < 340;

              final imageWidth = wide
                  ? 210.0
                  : compact
                  ? 90.0
                  : 108.0;

              return Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Foto kategori
                    SizedBox(
                      width: imageWidth,
                      height: wide ? 150 : 145,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          guide.image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFFE8EFF0),
                            child: Icon(
                              guide.icon,
                              color: GuideColors.primary,
                              size: 36,
                            ),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(width: wide ? 22 : 12),

                    // Informasi kategori
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              categoryLabel,
                              style: const TextStyle(
                                fontFamily: 'Lato',
                                color: GuideColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              guide.title,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                color: GuideColors.textPrimary,
                                fontSize: wide ? 19 : 14,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),

                            const SizedBox(height: 7),

                            Text(
                              guide.description,
                              style: TextStyle(
                                fontFamily: 'Lato',
                                color: GuideColors.textSecondary,
                                fontSize: wide ? 15 : 13,
                                height: 1.5,
                              ),
                            ),

                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Icon(
                                  guide.id == 'checklist'
                                      ? Icons.checklist_rounded
                                      : Icons.menu_book_outlined,
                                  color: GuideColors.primary,
                                  size: 15,
                                ),

                                const SizedBox(width: 6),

                                Flexible(
                                  child: Text(
                                    categoryInfo,
                                    style: const TextStyle(
                                      fontFamily: 'Lato',
                                      color: GuideColors.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 5),

                    const Icon(
                      Icons.chevron_right_rounded,
                      color: GuideColors.primary,
                      size: 21,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// Informasi tambahan - Minimalis Outdoor Compact
class _CampingTipsCard extends StatelessWidget {
  const _CampingTipsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.explore_outlined, color: GuideColors.primary, size: 22),

          SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sebelum berangkat',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: GuideColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'Kenali destinasi, periksa cuaca, '
                  'dan siapkan perlengkapan camping.',
                  style: TextStyle(
                    fontFamily: 'Lato',
                    color: GuideColors.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
