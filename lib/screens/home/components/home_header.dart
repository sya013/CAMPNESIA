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
                      border: Border.all(color: CampnesiaColors.border),
                      borderRadius: context.layout.cardRadius),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.terrain_rounded,
                        size: 18, color: CampnesiaColors.primary),
                    const SizedBox(width: 7),
                    Flexible(
                        child: Text('CAMPNESIA',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    fontSize: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.fontSize,
                                    fontFamily: CampnesiaTypography.heading,
                                    color: CampnesiaColors.text))),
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
                backgroundColor: CampnesiaColors.softGreen,
                child: Text(name.characters.first.toUpperCase(),
                    style: TextStyle(
                        color: CampnesiaColors.primary,
                        fontSize:
                            Theme.of(context).textTheme.titleMedium?.fontSize,
                        fontWeight: FontWeight.w600)))),
      ]),
      SizedBox(height: context.layout.space(3)),
      SearchField(onSubmitted: (_) => onSearch?.call()),
    ]);
  }
}
