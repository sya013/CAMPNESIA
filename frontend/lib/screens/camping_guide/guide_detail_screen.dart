
import 'package:flutter/material.dart';

import 'data/guide_data.dart';

class GuideDetailScreen extends StatelessWidget {
  const GuideDetailScreen({
    super.key,
    required this.guide,
  });

  final CampingGuide guide;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Detail Panduan',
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
              constraints: const BoxConstraints(
                maxWidth: 950,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // Foto utama panduan
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide =
                            constraints.maxWidth >= 650;

                        return ClipRRect(
                          borderRadius:
                              BorderRadius.circular(20),
                          child: SizedBox(
                            width: double.infinity,
                            height: wide ? 340 : 220,
                            child: Image.asset(
                              guide.image,
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                              errorBuilder: (_, __, ___) =>
                                  Container(
                                color:
                                    const Color(0xFFE8EFF0),
                                child: Icon(
                                  guide.icon,
                                  size: 65,
                                  color: GuideColors.primary,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 22),

                    // Label kategori dan jumlah materi
                    Wrap(
                      spacing: 14,
                      runSpacing: 10,
                      crossAxisAlignment:
                          WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8EFF0),
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          child: Text(
                            categoryLabel,
                            style: const TextStyle(
                              fontFamily: 'Lato',
                              color: GuideColors.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.menu_book_outlined,
                              color:
                                  GuideColors.textSecondary,
                              size: 18,
                            ),

                            const SizedBox(width: 7),

                            Text(
                              '${guide.sections.length} topik panduan',
                              style: const TextStyle(
                                fontFamily: 'Lato',
                                color:
                                    GuideColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Judul utama materi
                    Text(
                      guide.title,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        color: GuideColors.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      guide.description,
                      style: const TextStyle(
                        fontFamily: 'Lato',
                        color: GuideColors.textSecondary,
                        fontSize: 16,
                        height: 1.7,
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Divider(
                      height: 1,
                      color: GuideColors.border,
                    ),

                    const SizedBox(height: 26),

                    // Pendahuluan
                    const Text(
                      'Pendahuluan',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: GuideColors.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      guide.introduction,
                      style: const TextStyle(
                        fontFamily: 'Lato',
                        color: Color(0xFF4F5D59),
                        fontSize: 16,
                        height: 1.85,
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Judul bagian materi
                    const Text(
                      'Langkah dan Panduan',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        color: GuideColors.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Daftar materi panduan
                    for (
                      int i = 0;
                      i < guide.sections.length;
                      i++
                    )
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: 14,
                        ),
                        child: _GuideSectionItem(
                          number: i + 1,
                          section: guide.sections[i],
                        ),
                      ),

                    const SizedBox(height: 8),

                    // Tips Camping compact
                    _GuideTipsCard(
                      tip: guide.tip,
                    ),

                    const SizedBox(height: 14),

                    // Informasi tambahan
                    const _GuideInformationCard(),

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

// Card setiap bagian materi
class _GuideSectionItem extends StatelessWidget {
  const _GuideSectionItem({
    required this.number,
    required this.section,
  });

  final int number;
  final GuideSection section;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8F7),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: GuideColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          // Nomor langkah
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: GuideColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              number.toString(),
              style: const TextStyle(
                fontFamily: 'Lato',
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(width: 14),

          // Isi materi
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    color: GuideColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  section.content,
                  style: const TextStyle(
                    fontFamily: 'Lato',
                    color: Color(0xFF4F5D59),
                    fontSize: 15,
                    height: 1.8,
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

// Tips Camping - Minimalis Outdoor Compact
class _GuideTipsCard extends StatelessWidget {
  const _GuideTipsCard({
    required this.tip,
  });

  final String tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            color: GuideColors.primary,
            size: 22,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tips Camping',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: GuideColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  tip,
                  style: const TextStyle(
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

// Informasi tambahan tanpa kotak
class _GuideInformationCard extends StatelessWidget {
  const _GuideInformationCard();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF78939B),
            size: 17,
          ),

          SizedBox(width: 8),

          Expanded(
            child: Text(
              'Sesuaikan panduan dengan kondisi lokasi, '
              'cuaca, jenis perlengkapan, dan peraturan '
              'area camping.',
              style: TextStyle(
                fontFamily: 'Lato',
                color: GuideColors.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
