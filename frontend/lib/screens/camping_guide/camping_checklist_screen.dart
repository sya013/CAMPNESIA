import 'package:flutter/material.dart';

import 'data/guide_data.dart';

class CampingChecklistScreen extends StatefulWidget {
  const CampingChecklistScreen({super.key});

  static const String routeName = '/camping-checklist';

  @override
  State<CampingChecklistScreen> createState() => _CampingChecklistScreenState();
}

class _CampingChecklistScreenState extends State<CampingChecklistScreen> {
  final Set<String> _checkedItems = {};

  // Kategori perlengkapan camping
  static const List<_ChecklistCategory> categories = [
    _ChecklistCategory(
      title: 'Perlengkapan Berkemah',
      icon: Icons.landscape_outlined,
      items: [
        'Tenda',
        'Sleeping bag',
        'Matras',
        'Pasak dan tali tenda',
        'Flysheet',
      ],
    ),
    _ChecklistCategory(
      title: 'Perlengkapan Pribadi',
      icon: Icons.backpack_outlined,
      items: [
        'Pakaian ganti',
        'Jaket hangat',
        'Jas hujan',
        'Peralatan mandi',
        'Sepatu atau sandal outdoor',
      ],
    ),
    _ChecklistCategory(
      title: 'Makanan dan Minuman',
      icon: Icons.restaurant_outlined,
      items: [
        'Air minum',
        'Persediaan makanan',
        'Kompor camping dan bahan bakar',
        'Peralatan masak',
        'Peralatan makan',
      ],
    ),
    _ChecklistCategory(
      title: 'Keamanan dan Darurat',
      icon: Icons.health_and_safety_outlined,
      items: [
        'Kotak P3K',
        'Senter atau headlamp',
        'Power bank',
        'Obat pribadi',
        'Peluit darurat',
      ],
    ),
    _ChecklistCategory(
      title: 'Perlengkapan Pendukung',
      icon: Icons.inventory_2_outlined,
      items: [
        'Kantong sampah',
        'Tisu basah dan kering',
        'Peta atau navigasi offline',
        'Dokumen dan izin camping',
        'Uang tunai cadangan',
      ],
    ),
  ];

  int get totalItems {
    return categories.fold(
      0,
      (total, category) => total + category.items.length,
    );
  }

  double get progress {
    return totalItems == 0 ? 0 : _checkedItems.length / totalItems;
  }

  // Mengubah status checklist
  void toggleItem(String item, bool? value) {
    setState(() {
      if (value == true) {
        _checkedItems.add(item);
      } else {
        _checkedItems.remove(item);
      }
    });
  }

  // Konfirmasi reset checklist
  Future<void> resetChecklist() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Reset Checklist?',
            style: TextStyle(
              fontFamily: 'Montserrat',
              color: GuideColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: const Text(
            'Seluruh tanda centang akan dihapus. '
            'Apakah kamu ingin mengulang checklist?',
            style: TextStyle(
              fontFamily: 'Lato',
              color: GuideColors.textSecondary,
              fontSize: 15,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Batal',
                style: TextStyle(
                  fontFamily: 'Lato',
                  color: GuideColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: GuideColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Reset',
                style: TextStyle(
                  fontFamily: 'Lato',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _checkedItems.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _checkedItems.length == totalItems;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Checklist Perlengkapan',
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
                    // Hero dan indikator kesiapan
                    _buildProgressCard(),

                    const SizedBox(height: 28),

                    // Judul dan tombol reset
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Daftar Perlengkapan',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: GuideColors.textPrimary,
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        TextButton.icon(
                          onPressed: _checkedItems.isEmpty
                              ? null
                              : resetChecklist,
                          style: TextButton.styleFrom(
                            foregroundColor: GuideColors.primary,
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 19),
                          label: const Text(
                            'Reset',
                            style: TextStyle(
                              fontFamily: 'Lato',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Centang perlengkapan yang sudah '
                      'kamu siapkan sebelum berangkat.',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        color: GuideColors.textSecondary,
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Daftar kategori
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: _buildCategoryCard(category),
                      ),

                    // Pemberitahuan checklist selesai
                    if (isComplete) ...[
                      _buildCompleteCard(),
                      const SizedBox(height: 14),
                    ],

                    // Tips persiapan compact
                    const _ChecklistTipsCard(),

                    const SizedBox(height: 12),

                    // Informasi penyimpanan checklist
                    const Text(
                      'Checklist bersifat sementara dan '
                      'akan diulang saat halaman ditutup.',
                      style: TextStyle(
                        fontFamily: 'Lato',
                        color: GuideColors.textSecondary,
                        fontSize: 12,
                        height: 1.5,
                      ),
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

  // Hero dengan foto dan indikator progress
  Widget _buildProgressCard() {
    final percentage = (progress * 100).round();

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
          // Foto perlengkapan camping
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 650;

              return SizedBox(
                width: double.infinity,
                height: wide ? 280 : 185,
                child: Image.asset(
                  GuideAssets.checklist,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => const ColoredBox(
                    color: GuideColors.primary,
                    child: Center(
                      child: Icon(
                        Icons.backpack_outlined,
                        color: Colors.white,
                        size: 65,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // Informasi kesiapan
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Persiapan petualangan',
                  style: TextStyle(
                    fontFamily: 'Lato',
                    color: GuideColors.orange,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kesiapan Perlengkapan',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            '$percentage%',
                            style: const TextStyle(
                              fontFamily: 'Lato',
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            '${_checkedItems.length} dari '
                            '$totalItems perlengkapan siap',
                            style: const TextStyle(
                              fontFamily: 'Lato',
                              color: Color(0xFFDCEEEF),
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Progress berbentuk lingkaran
                    SizedBox(
                      width: 78,
                      height: 78,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 7,
                              backgroundColor: const Color(0xFF527582),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                GuideColors.orange,
                              ),
                              strokeCap: StrokeCap.round,
                            ),
                          ),

                          const Icon(
                            Icons.assignment_turned_in_outlined,
                            color: Colors.white,
                            size: 32,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: const Color(0xFF527582),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      GuideColors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Card setiap kategori perlengkapan
  Widget _buildCategoryCard(_ChecklistCategory category) {
    final selectedCount = category.items
        .where((item) => _checkedItems.contains(item))
        .length;

    final categoryComplete = selectedCount == category.items.length;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: GuideColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
        child: Column(
          children: [
            // Header kategori
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              color: const Color(0xFFE8EFF0),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      category.icon,
                      color: GuideColors.primary,
                      size: 25,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      category.title,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        color: GuideColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Text(
                    '$selectedCount/${category.items.length}',
                    style: const TextStyle(
                      fontFamily: 'Lato',
                      color: GuideColors.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  if (categoryComplete) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF16803D),
                      size: 20,
                    ),
                  ],
                ],
              ),
            ),

            // Daftar checklist
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  for (final item in category.items)
                    CheckboxListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: const Color(0xFF16803D),
                      checkColor: Colors.white,
                      checkboxShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      value: _checkedItems.contains(item),
                      onChanged: (value) => toggleItem(item, value),
                      title: Text(
                        item,
                        style: TextStyle(
                          fontFamily: 'Lato',
                          fontSize: 15,
                          height: 1.5,
                          decoration: _checkedItems.contains(item)
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: _checkedItems.contains(item)
                              ? GuideColors.textSecondary
                              : GuideColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Pemberitahuan checklist selesai
  Widget _buildCompleteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFE4EFE8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC8E2CF)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_rounded, color: Color(0xFF16803D), size: 32),

          SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Checklist selesai!',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: Color(0xFF16803D),
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                SizedBox(height: 8),

                Text(
                  'Seluruh perlengkapan dalam daftar '
                  'sudah dicentang. Periksa kembali '
                  'kondisi perlengkapan sebelum berangkat.',
                  style: TextStyle(
                    fontFamily: 'Lato',
                    color: Color(0xFF28735C),
                    fontSize: 14,
                    height: 1.7,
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

// Model kategori checklist
class _ChecklistCategory {
  final String title;
  final IconData icon;
  final List<String> items;

  const _ChecklistCategory({
    required this.title,
    required this.icon,
    required this.items,
  });
}

// Tips persiapan - Minimalis Outdoor Compact
class _ChecklistTipsCard extends StatelessWidget {
  const _ChecklistTipsCard();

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
          Icon(Icons.backpack_outlined, color: GuideColors.primary, size: 22),

          SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Siap sebelum berangkat?',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    color: GuideColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'Sesuaikan perlengkapan dengan '
                  'destinasi, durasi camping, '
                  'dan kondisi cuaca.',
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
