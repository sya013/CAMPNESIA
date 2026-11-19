import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../../components/cart_button.dart';
import '../../profile/profile_screen.dart';
import 'search_field.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, this.onSearch});
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final fullName = context.watch<GlobalState>().userName.trim();
    final name = fullName.isEmpty ? 'Penyewa' : fullName.split(' ').first;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: EdgeInsets.all(context.layout.space(3)),
                  decoration: BoxDecoration(
                      border: Border.all(
                          color: Theme.of(context).colorScheme.outline),
                      borderRadius: context.layout.cardRadius),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.terrain_rounded,
                        size: 18, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 7),
                    Flexible(
                        child: Text('CAMPNESIA',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    fontSize: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.fontSize,
                                    fontFamily: CampnesiaTypography.heading,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface))),
                  ]),
                ))),
        const SizedBox(width: 8),
        const CartButton(),
        const SizedBox(width: 8),
        IconButton(
            tooltip: 'Profil saya',
            onPressed: () =>
                Navigator.pushNamed(context, ProfileScreen.routeName),
            icon: CircleAvatar(
                radius: 19,
                backgroundColor: Theme.of(context).colorScheme.secondary,
                child: Text(name.characters.first.toUpperCase(),
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize:
                            Theme.of(context).textTheme.titleMedium?.fontSize,
                        fontWeight: FontWeight.w600)))),
      ]),
      SizedBox(height: context.layout.space(3)),
      SearchField(onSubmitted: (_) => onSearch?.call()),
    ]);
  }
}
