import 'package:flutter/material.dart';

class ProfilePic extends StatelessWidget {
  const ProfilePic({super.key, this.name = 'Penyewa', this.size = 72});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: size / 2,
        backgroundColor: Theme.of(context).colorScheme.secondary,
        child: Text(
            name.trim().isEmpty
                ? 'P'
                : name.trim().characters.first.toUpperCase(),
            style:
                TextStyle(
                    fontSize:
                        Theme.of(context).textTheme.headlineLarge!.fontSize! *
                            size /
                            92,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary)),
      );
}
