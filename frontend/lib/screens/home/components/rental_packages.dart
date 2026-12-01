import 'package:flutter/material.dart';

import '../../../helper/rental_package_api_service.dart';
import '../../../models/rental_package.dart';

class RentalPackages extends StatefulWidget {
  const RentalPackages({super.key, this.onPackageSelected});

  final ValueChanged<RentalPackage>? onPackageSelected;

  @override
  State<RentalPackages> createState() => _RentalPackagesState();
}

class _RentalPackagesState extends State<RentalPackages> {
  static const Color _primary = Color(0xFF214D5E);
  static const Color _navy = Color(0xFF24324A);
  static const Color _muted = Color(0xFF69766F);

  final RentalPackageApiService _apiService = RentalPackageApiService();

  late Future<List<RentalPackage>> _packagesFuture;

  @override
  void initState() {
    super.initState();
    _packagesFuture = _apiService.fetchPackages();
  }

  void _reloadPackages() {
    setState(() {
      _packagesFuture = _apiService.fetchPackages();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFE5EEEB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
  Icons.terrain_rounded,
  color: _primary,
  size: 25,
),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Rental Packages',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: _navy, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        const Text(
          'Perlengkapan lengkap untuk setiap petualanganmu.',
          style: TextStyle(color: _muted, fontSize: 13, height: 1.5),
        ),

        const SizedBox(height: 18),

        FutureBuilder<List<RentalPackage>>(
          future: _packagesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 220,
                child: Center(
                  child: CircularProgressIndicator(color: _primary),
                ),
              );
            }

            if (snapshot.hasError) {
              return _PackageMessage(
                icon: Icons.cloud_off_outlined,
                title: 'Paket belum dapat dimuat',
                description: 'Periksa koneksi dan coba kembali.',
                onRetry: _reloadPackages,
              );
            }

            final packages = snapshot.data ?? <RentalPackage>[];

            if (packages.isEmpty) {
              return const _PackageMessage(
                icon: Icons.inventory_2_outlined,
                title: 'Belum ada paket tersedia',
                description: 'Paket camping akan segera tersedia.',
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 850;

                if (wide) {
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: packages.map((package) {
                      return SizedBox(
                        width: (constraints.maxWidth - 32) / 3,
                        child: _RentalPackageCard(
                          package: package,
                          onTap: widget.onPackageSelected == null
                              ? null
                              : () => widget.onPackageSelected!(package),
                        ),
                      );
                    }).toList(),
                  );
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < packages.length; i++) ...[
                        SizedBox(
                          width: constraints.maxWidth < 280
                              ? constraints.maxWidth
                              : 260,
                          child: _RentalPackageCard(
                            package: packages[i],
                            onTap: widget.onPackageSelected == null
                                ? null
                                : () => widget.onPackageSelected!(packages[i]),
                          ),
                        ),
                        if (i < packages.length - 1) const SizedBox(width: 14),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _RentalPackageCard extends StatelessWidget {
  const _RentalPackageCard({required this.package, this.onTap});

  final RentalPackage package;
  final VoidCallback? onTap;

  static const Color _primary = Color(0xFF214D5E);
  static const Color _navy = Color(0xFF24324A);
  static const Color _muted = Color(0xFF69766F);
  static const Color _accentColor = Color(0xFF496582);

  String _formatPrice(int value) {
    final formatted = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    return 'Rp$formatted';
  }

  String get _packageLabel {
    if (package.capacity == 1) {
      return 'SOLO ADVENTURE';
    }

    if (package.capacity == 2) {
      return 'DUO ADVENTURE';
    }

    return 'GROUP ADVENTURE';
  }

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFE5EEEB),
      alignment: Alignment.center,
      child: const Icon(Icons.landscape_outlined, size: 58, color: _primary),
    );
  }

  Widget _buildImage() {
    final image = package.displayImage;

    if (image == null || image.isEmpty) {
      return _imagePlaceholder();
    }

    if (image.startsWith('http://') || image.startsWith('https://')) {
      return Image.network(
        image,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _imagePlaceholder();
        },
      );
    }

    return Image.asset(
      image,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _imagePlaceholder();
      },
    );
  }

  Widget _buildInfo(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _accentColor, size: 15),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: _muted,
            fontFamily: 'Lato',
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E8E5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x09000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Foto paket camping
          SizedBox(height: 155, width: double.infinity, child: _buildImage()),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kategori adventure
                Text(
                  _packageLabel,
                  style: const TextStyle(
                    color: _accentColor,
                    fontFamily: 'Lato',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),

                const SizedBox(height: 8),

                // Nama paket
                Text(
                  package.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 10),

                // Kapasitas dan jumlah perlengkapan
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _buildInfo(
                      package.capacity == 1
                          ? Icons.person_outline
                          : Icons.people_outline,
                      '${package.capacity} orang',
                    ),
                    _buildInfo(
                      Icons.inventory_2_outlined,
                      '${package.totalItems} unit alat',
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Deskripsi paket
                SizedBox(
                  height: 40,
                  child: Text(
                    package.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                const Divider(height: 1, color: Color(0xFFE8ECE9)),

                const SizedBox(height: 14),

                const Text(
                  'Harga sewa per hari',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),

                const SizedBox(height: 5),

                // Harga paket
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _formatPrice(package.pricePerDay),
                      style: const TextStyle(
                        color: _primary,
                        fontFamily: 'Lato',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                    ),
                    const Text(
                      ' / hari',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Tombol detail paket
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Lihat Detail',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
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
}

class _PackageMessage extends StatelessWidget {
  const _PackageMessage({
    required this.icon,
    required this.title,
    required this.description,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E8E5)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: const Color(0xFF69766F)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF24324A),
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF69766F), fontSize: 13),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 17),
              label: const Text('Coba Lagi'),
            ),
          ],
        ],
      ),
    );
  }
}
