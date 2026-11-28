import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../../components/cart_button.dart';
import '../../profile/profile_screen.dart';
import '../../profile/components/profile_pic.dart';
import 'search_field.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, this.onSearch, this.onSearchChanged});

  final ValueChanged<String>? onSearch;
  final ValueChanged<String>? onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final fullName = context.watch<GlobalState>().userName.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  label: 'Campnesia',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.terrain_rounded,
                        size: 24,
                        color: CampnesiaColors.primary,
                      ),
                      SizedBox(width: context.layout.space(2)),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'CAMPNESIA',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  fontFamily: CampnesiaTypography.heading,
                                  color: CampnesiaColors.primary,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(width: context.layout.space(2)),

            IconButton(
              tooltip: 'Notifikasi',
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  showDragHandle: true,
                  builder: (context) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Notifikasi',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 24),
                        const Icon(
                          Icons.notifications_none_rounded,
                          size: 56,
                          color: CampnesiaColors.primary,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Notifikasi belum tersedia',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Belum ada informasi terbaru untuk saat ini',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                );
              },
            ),

            SizedBox(width: context.layout.space(2)),
            const CartButton(),
            SizedBox(width: context.layout.space(2)),

            IconButton(
              tooltip: 'Profil saya',
              onPressed: () =>
                  Navigator.pushNamed(context, ProfileScreen.routeName),
              icon: ExcludeSemantics(
                child: ProfilePic(name: fullName, size: 32),
              ),
            ),
          ],
        ),

        SizedBox(height: context.layout.space(4)),

        Text(
          'Halo, ${fullName.isEmpty ? "Camper" : fullName}! 👋',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 4),

        Text(
          'Siap untuk petualangan berikutnya?',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: CampnesiaColors.muted),
        ),

        SizedBox(height: context.layout.space(3)),

        SearchField(onSubmitted: onSearch, onChanged: onSearchChanged),
      ],
    );
  }
}
