import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../models/camping_destination.dart';

class DestinationDetailScreen extends StatelessWidget {
  const DestinationDetailScreen({super.key, required this.destination});

  final CampingDestination destination;

  static const Color primaryColor = Color(0xFF214D5E);

  Color difficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'mudah':
        return const Color(0xFF16803D);
      case 'sedang':
        return const Color(0xFFB45309);
      case 'sulit':
        return const Color(0xFFDC2626);
      default:
        return Colors.grey.shade700;
    }
  }

  String formatPrice(int price) {
    return 'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  IconData facilityIcon(String facility) {
    final name = facility.toLowerCase();

    if (name.contains('penyewaan')) {
      return Icons.backpack_outlined;
    }
    if (name.contains('camping')) {
      return Icons.cabin_outlined;
    }
    if (name.contains('toilet')) {
      return Icons.wc;
    }
    if (name.contains('parkir')) {
      return Icons.local_parking;
    }
    if (name.contains('makan')) {
      return Icons.restaurant;
    }
    if (name.contains('mushola')) {
      return Icons.mosque_outlined;
    }
    if (name.contains('air')) {
      return Icons.water_drop_outlined;
    }

    return Icons.check_circle_outline;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampnesiaColors.background,
      appBar: AppBar(
        title: const Text('Detail Destinasi'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: CampnesiaColors.background,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Foto destinasi
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 250,
                      child: destination.image.isNotEmpty
                          ? Image.asset(
                              destination.image,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _placeholder(),
                            )
                          : _placeholder(),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama destinasi
                      Text(
                        destination.name,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),

                      // Lokasi
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Color(0xFFE53935),
                            size: 22,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              destination.location,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Rating destinasi
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFC107),
                            size: 23,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  destination.rating?.toStringAsFixed(1) ??
                                      'Belum ada rating',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                if (destination.rating != null &&
                                    destination.ratingSource != null &&
                                    destination.ratingSource!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Sumber: ${destination.ratingSource}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Harga dan tingkat kesulitan
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _infoCard(
                                context,
                                icon: Icons.confirmation_number_outlined,
                                title: destination.priceLabel,
                                value: formatPrice(destination.ticketPrice),
                                unit: destination.priceUnit,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _infoCard(
                                context,
                                icon: Icons.terrain_outlined,
                                title: 'Tingkat Kesulitan',
                                value: destination.difficulty,
                                isDifficulty: true,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Informasi biaya tambahan
                      if (destination.additionalCost != null &&
                          destination.additionalCost!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F6F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: primaryColor,
                                size: 21,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Informasi Biaya Tambahan',
                                      style: TextStyle(
                                        color: primaryColor,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      destination.additionalCost!,
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 13,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 28),

                      // Deskripsi destinasi
                      Text(
                        'Tentang Destinasi',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        destination.description,
                        style: const TextStyle(height: 1.7, fontSize: 15),
                      ),
                      const SizedBox(height: 24),

                      const Divider(color: Color(0xFFE4E8EB), thickness: 1),
                      const SizedBox(height: 16),

                      // Fasilitas destinasi
                      Text(
                        'Fasilitas',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),

                      LayoutBuilder(
                        builder: (context, constraints) {
                          final itemWidth = (constraints.maxWidth - 12) / 2;

                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final facility in destination.facilities)
                                SizedBox(
                                  width: itemWidth,
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0F5F6),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          facilityIcon(facility),
                                          color: primaryColor,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            facility,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 28),

                      // Informasi sebelum berangkat
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8EFF0),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline, color: primaryColor),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Sebelum Berangkat',
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Periksa kembali informasi '
                                    'biaya, fasilitas, kondisi '
                                    'cuaca, izin, dan akses menuju '
                                    'destinasi sebelum camping. '
                                    'Informasi dapat berubah '
                                    'sewaktu-waktu.',
                                    style: TextStyle(
                                      color: primaryColor,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Sumber informasi destinasi
                      if (destination.informationSource != null &&
                          destination.informationSource!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const Divider(color: Color(0xFFE4E8EB), thickness: 1),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 17,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sumber informasi: '
                                '${destination.informationSource}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    String? unit,
    bool isDifficulty = false,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CampnesiaColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4E8EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryColor, size: 26),
          const SizedBox(height: 10),

          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),

          if (isDifficulty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: difficultyColor(value),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else ...[
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Lato',
                color: primaryColor,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (unit != null && unit.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                unit,
                style: TextStyle(
                  fontFamily: 'Lato',
                  color: Colors.grey.shade700,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFE8EFF0),
      child: const Center(
        child: Icon(Icons.landscape_outlined, color: primaryColor, size: 80),
      ),
    );
  }
}
