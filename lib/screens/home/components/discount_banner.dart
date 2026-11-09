import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../auth/components/auth_style.dart';

class DiscountBanner extends StatelessWidget {
  const DiscountBanner({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, bounds) {
        final wide = bounds.maxWidth >= 700;
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(children: [
            const Positioned.fill(
                child: IgnorePointer(child: MountainBackdrop())),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: wide ? 300 : 260),
              child: Padding(
                padding: EdgeInsets.all(wide ? 36 : 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (wide)
                          const Text('UNTUK RENCANA DI LUAR RUANG',
                              style: TextStyle(
                                  color: CampnesiaColors.surface,
                                  fontSize: 11,
                                  letterSpacing: 1.5,
                                  fontWeight: FontWeight.w700)),
                        if (wide) const SizedBox(height: 16),
                        Text('Sewa perlengkapannya.\nNikmati perjalanannya.',
                            style: TextStyle(
                                fontSize: wide ? 34 : 26,
                                height: 1.2,
                                color: CampnesiaColors.surface,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.6)),
                        const SizedBox(height: 14),
                        Text(
                            wide
                                ? 'Dari tenda hingga alat masak, pilih yang kamu butuhkan untuk berangkat.'
                                : 'Sewa alat camping sesuai kebutuhan perjalananmu.',
                            style: const TextStyle(
                                color: CampnesiaColors.surface,
                                height: 1.6,
                                fontSize: 14)),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                            style: FilledButton.styleFrom(
                                backgroundColor: CampnesiaColors.surface,
                                foregroundColor: CampnesiaColors.primary),
                            onPressed: onBrowse,
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(Icons.arrow_forward, size: 18),
                            label: const Text('Jelajahi katalog')),
                      ]),
                ),
              ),
            ),
          ]),
        );
      });
}
