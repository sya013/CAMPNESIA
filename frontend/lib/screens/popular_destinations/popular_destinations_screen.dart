
import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../models/camping_destination.dart';
import 'data/destination_data.dart';
import 'destination_detail_screen.dart';

class PopularDestinationsScreen extends StatelessWidget {
  const PopularDestinationsScreen({super.key});

  static const String routeName = '/popular-destinations';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampnesiaColors.background,
      appBar: AppBar(
        title: const Text('Destinasi Populer'),
        centerTitle: true,
        backgroundColor: CampnesiaColors.background,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Temukan Destinasi Camping',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Jelajahi berbagai tempat camping dan temukan '
            'destinasi yang sesuai dengan rencana perjalananmu.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          for (final destination in campingDestinations)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: _DestinationCard(destination: destination),
            ),
        ],
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.destination});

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
    return 'Rp ${price.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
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

  void openDetail(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DestinationDetailScreen(destination: destination),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: CampnesiaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(
          color: Color(0xFFE6EAED),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openDetail(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Foto destinasi
            SizedBox(
              height: 190,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (destination.image.isNotEmpty)
                    Image.asset(
                      destination.image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder(),
                    )
                  else
                    _placeholder(),

                  // Tingkat kesulitan
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: difficultyColor(destination.difficulty),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        destination.difficulty,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Informasi destinasi
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    destination.name,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  // Ikon lokasi merah
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 20,
                        color: Color(0xFFE53935),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          destination.location,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Rating destinasi
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 21,
                        color: Color(0xFFFFC107),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          destination.rating?.toStringAsFixed(1) ??
                              'Belum ada rating',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Ringkasan fasilitas
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final facility
                          in destination.facilities.take(3))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F5F6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                facilityIcon(facility),
                                size: 15,
                                color: primaryColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                facility,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: primaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFE4E8EB),
                  ),
                  const SizedBox(height: 14),

                  // Estimasi biaya dan tombol detail
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              destination.priceLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall,
                            ),
                            const SizedBox(height: 5),

                            // Nominal dan satuan harga
                            Wrap(
                              spacing: 4,
                              runSpacing: 3,
                              crossAxisAlignment:
                                  WrapCrossAlignment.center,
                              children: [
                                Text(
                                  formatPrice(
                                    destination.ticketPrice,
                                  ),
                                  style: const TextStyle(
                                    fontFamily: 'Lato',
                                    color: primaryColor,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  destination.priceUnit,
                                  style: TextStyle(
                                    fontFamily: 'Lato',
                                    color: Colors.grey.shade700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 10),

                      // Tombol lihat detail
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 11,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => openDetail(context),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Lihat detail'),
                            SizedBox(width: 5),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Informasi biaya tambahan
                  if (destination.additionalCost != null &&
                      destination.additionalCost!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6F7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 16,
                            color: primaryColor,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              destination.additionalCost!,
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFE8EFF0),
      child: const Center(
        child: Icon(
          Icons.landscape_outlined,
          size: 64,
          color: primaryColor,
        ),
      ),
    );
  }
}
