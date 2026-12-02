import 'package:flutter/material.dart';

class QuickCategoryItem {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;

  const QuickCategoryItem({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
  });
}

class QuickCategories extends StatelessWidget {
  final Function(String categoryName)? onCategoryTap;

  const QuickCategories({super.key, this.onCategoryTap});

  static const List<QuickCategoryItem> _categories = [
    QuickCategoryItem(
      title: 'Camping\nGround',
      icon: Icons.terrain_rounded,
      iconColor: Color(0xFF2E7D32),
      bgColor: Color(0x1F2E7D32),
    ),
    QuickCategoryItem(
      title: 'Rental\nAlat',
      icon: Icons.backpack_rounded,
      iconColor: Color(0xFFEF6C00),
      bgColor: Color(0x1FEF6C00),
    ),
    QuickCategoryItem(
      title: 'Open\nTrip',
      icon: Icons.explore_rounded,
      iconColor: Color(0xFF0277BD),
      bgColor: Color(0x1F0277BD),
    ),
    QuickCategoryItem(
      title: 'Panduan\nCamping',
      icon: Icons.menu_book_rounded,
      iconColor: Color(0xFF6D4C41),
      bgColor: Color(0x1F6D4C41),
    ),
    QuickCategoryItem(
      title: 'Komunitas',
      icon: Icons.groups_rounded,
      iconColor: Color(0xFF00838F),
      bgColor: Color(0x1F00838F),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'Quick Categories',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(_categories.length, (index) {
              final item = _categories[index];
              final cleanName = item.title.replaceAll('\n', ' ');

              return Padding(
                padding: EdgeInsets.only(
                  right: index == _categories.length - 1 ? 0 : 14,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    if (onCategoryTap != null) {
                      onCategoryTap!(cleanName);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Kategori dipilih: $cleanName'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                  child: SizedBox(
                    width: 72,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: item.bgColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            item.icon,
                            color: item.iconColor,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
