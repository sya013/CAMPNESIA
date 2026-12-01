
import 'package:flutter/material.dart';

import '../../camping_guide/camping_guide_screen.dart';
import '../../camping_guide/camping_checklist_screen.dart';
import '../../camping_guide/guide_detail_screen.dart';
import '../../camping_guide/data/guide_data.dart';

class CampingGuideSection extends StatelessWidget {
  const CampingGuideSection({super.key});

  void _openAllGuides(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CampingGuideScreen(),
      ),
    );
  }

  void _openGuide(
    BuildContext context,
    CampingGuide guide,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => guide.id == 'checklist'
            ? const CampingChecklistScreen()
            : GuideDetailScreen(guide: guide),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guides = campingGuides.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Judul section
        Row(
          children: [
            const Expanded(
              child: Text(
                'Camping Guide',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: GuideColors.textPrimary,
                ),
              ),
            ),

            TextButton(
              onPressed: () => _openAllGuides(context),
              style: TextButton.styleFrom(
                foregroundColor: GuideColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lihat semua',
                    style: TextStyle(
                      fontFamily: 'Lato',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  SizedBox(width: 4),

                  Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        const Text(
          'Petualangan seru dimulai dari '
          'persiapan yang tepat.',
          style: TextStyle(
            fontFamily: 'Lato',
            color: GuideColors.textSecondary,
            fontSize: 14,
            height: 1.6,
          ),
        ),

        const SizedBox(height: 18),

        // Hero banner
        _CampingHeroBanner(
          onTap: () => _openAllGuides(context),
        ),

        const SizedBox(height: 22),

        // Daftar kategori
        LayoutBuilder(
          builder: (context, constraints) {
            final columnCount = constraints.maxWidth >= 760
                ? 4
                : constraints.maxWidth >= 300
                    ? 2
                    : 1;

            final cardWidth =
                (constraints.maxWidth -
                        (columnCount - 1) * 14) /
                    columnCount;

            return Wrap(
              spacing: 14,
              runSpacing: 16,
              children: [
                for (final guide in guides)
                  SizedBox(
                    width: cardWidth,
                    child: _HomeGuideCard(
                      guide: guide,
                      onTap: () =>
                          _openGuide(context, guide),
                    ),
                  ),
              ],
            );
          },
        ),

        const SizedBox(height: 28),
      ],
    );
  }
}

// Hero banner Camping Guide
class _CampingHeroBanner extends StatelessWidget {
  const _CampingHeroBanner({
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: GuideColors.primary,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: GuideColors.primary.withValues(
                  alpha: 0.12,
                ),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // Foto hero
              SizedBox(
                width: double.infinity,
                height: wide ? 260 : 170,
                child: Image.asset(
                  GuideAssets.hero,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(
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
                padding: EdgeInsets.all(
                  wide ? 28 : 20,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.explore_outlined,
                          color: GuideColors.orange,
                          size: 18,
                        ),

                        SizedBox(width: 7),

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

                    const SizedBox(height: 12),

                    Text(
                      'Siap menjelajahi alam?',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: Colors.white,
                        fontSize: wide ? 32 : 24,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Temukan panduan untuk '
                      'petualangan camping berikutnya.',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        color: Color(0xFFE6F1EC),
                        fontSize: 14,
                        height: 1.7,
                      ),
                    ),

                    const SizedBox(height: 20),

                    FilledButton(
                      onPressed: onTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: GuideColors.orange,
                        foregroundColor:
                            GuideColors.textPrimary,
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(10),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Jelajahi panduan',
                              style: TextStyle(
                                fontFamily: 'Lato',
                                fontSize: 14,
                                fontWeight:
                                    FontWeight.w700,
                              ),
                            ),
                          ),

                          SizedBox(width: 10),

                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                        ],
                      ),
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

// Card kategori pada Beranda - Compact
class _HomeGuideCard extends StatelessWidget {
  const _HomeGuideCard({
    required this.guide,
    required this.onTap,
  });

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

  String get shortDescription {
    switch (guide.id) {
      case 'beginner':
        return 'Mulai petualanganmu.';
      case 'checklist':
        return 'Cek kebutuhan camping.';
      case 'tent':
        return 'Panduan pemasangan tenda.';
      case 'safety':
        return 'Camping dengan aman.';
      default:
        return guide.description;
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
            color: GuideColors.textPrimary.withValues(
              alpha: 0.07,
            ),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(
            color: GuideColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // Foto kategori
              AspectRatio(
                aspectRatio: 1.35,
                child: Image.asset(
                  guide.image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Container(
                    color: const Color(0xFFE8EFF0),
                    child: Icon(
                      guide.icon,
                      color: GuideColors.primary,
                      size: 42,
                    ),
                  ),
                ),
              ),

              // Informasi kategori - Compact
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // Label kategori
                    Text(
                      categoryLabel,
                      style: const TextStyle(
                        fontFamily: 'Lato',
                        color: GuideColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // Judul panduan
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 40,
                      ),
                      child: Text(
                        guide.title,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          color: GuideColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Deskripsi
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 39,
                      ),
                      child: Text(
                        shortDescription,
                        style: const TextStyle(
                          fontFamily: 'Lato',
                          color: GuideColors.textSecondary,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Divider(
                      height: 1,
                      color: GuideColors.border,
                    ),

                    const SizedBox(height: 6),

                    // Jumlah materi dan panah
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            categoryInfo,
                            style: const TextStyle(
                              fontFamily: 'Lato',
                              color: GuideColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        const SizedBox(width: 4),

                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: GuideColors.primary,
                          size: 18,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
