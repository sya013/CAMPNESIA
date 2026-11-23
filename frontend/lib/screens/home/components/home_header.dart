import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../../components/cart_button.dart';
import '../../profile/profile_screen.dart';
import '../../profile/components/profile_pic.dart';
import 'search_field.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, this.onSearch});
  final ValueChanged<String>? onSearch;

  @override
  Widget build(BuildContext context) {
    final fullName = context.watch<GlobalState>().userName.trim();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  label: 'Campnesia',
                  excludeSemantics: true,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.terrain_rounded,
                        size: 24, color: CampnesiaColors.primary),
                    SizedBox(width: context.layout.space(2)),
                    Flexible(
                        child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('CAMPNESIA',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                  fontFamily: CampnesiaTypography.heading,
                                  color: CampnesiaColors.primary)),
                    )),
                  ]),
                ))),
        SizedBox(width: context.layout.space(2)),
        const CartButton(),
        SizedBox(width: context.layout.space(2)),
        IconButton(
            tooltip: 'Profil saya',
            onPressed: () =>
                Navigator.pushNamed(context, ProfileScreen.routeName),
            icon:
                ExcludeSemantics(child: ProfilePic(name: fullName, size: 32))),
      ]),
      SizedBox(height: context.layout.space(3)),
      SearchField(onSubmitted: onSearch),
    ]);
  }
}
