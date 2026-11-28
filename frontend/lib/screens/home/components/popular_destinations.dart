import 'package:flutter/material.dart';

import '../../../models/camping_destination.dart';
import '../../popular_destinations/data/destination_data.dart';
import '../../popular_destinations/popular_destinations_screen.dart';
import '../../popular_destinations/destination_detail_screen.dart';

class PopularDestinations extends StatelessWidget {
  const PopularDestinations({super.key});

  static const Color primaryColor = Color(0xFF214D5E);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Judul section
        Row(
          children: [
            Expanded(
              child: Text(
                'Destinasi Populer',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PopularDestinationsScreen(),
                  ),
                );
              },
              style: TextButton.styleFrom(
                foregroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lihat semua',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 4),

        Text(
          'Temukan tempat camping untuk petualanganmu berikutnya.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),

        const SizedBox(height: 16),

        // Daftar destinasi horizontal
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < campingDestinations.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    right: i == campingDestinations.length - 1 ? 0 : 12,
                  ),
                  child: _PopularDestinationCard(
                    destination: campingDestinations[i],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PopularDestinationCard extends StatelessWidget {
  const _PopularDestinationCard({required this.destination});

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

  String shortLocation(String location) {
    final parts = location.split(',');

    if (parts.length > 2) {
      return parts.take(2).join(',').trim();
    }

    return location;
  }

  void openDetail(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DestinationDetailScreen(destination: destination),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 215,
      height: 295,
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE6EAED)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openDetail(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Foto destinasi
              SizedBox(
                height: 135,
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
                      top: 9,
                      right: 9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: difficultyColor(destination.difficulty),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          destination.difficulty,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Informasi destinasi
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama destinasi
                      Text(
                        destination.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 6),

                      // Lokasi
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Color(0xFFE53935),
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              shortLocation(destination.location),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontSize: 11),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 7),

                      // Rating
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFC107),
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            destination.rating?.toStringAsFixed(1) ??
                                'Belum ada rating',
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'Lato',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      const Spacer(),

                      const Divider(height: 1, color: Color(0xFFE4E8EB)),

                      const SizedBox(height: 8),

                      // Jenis biaya
                      Text(
                        destination.priceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontSize: 10),
                      ),

                      const SizedBox(height: 4),

                      // Nominal dan satuan harga
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            formatPrice(destination.ticketPrice),
                            style: const TextStyle(
                              fontFamily: 'Lato',
                              color: primaryColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            destination.priceUnit,
                            style: TextStyle(
                              fontFamily: 'Lato',
                              fontSize: 10,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFE8EFF0),
      child: const Center(
        child: Icon(Icons.landscape_outlined, color: primaryColor, size: 45),
      ),
    );
  }
}
