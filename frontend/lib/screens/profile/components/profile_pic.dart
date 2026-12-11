import 'package:flutter/material.dart';

import 'dart:typed_data';

import '../../../constants.dart';

class ProfilePic extends StatelessWidget {
  const ProfilePic({
    super.key,
    this.name = 'Penyewa',
    this.size = 72,
    this.avatarUrl,
    this.preview,
  });
  final String name;
  final double size;
  final String? avatarUrl;
  final Uint8List? preview;
  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: size / 2,
      backgroundColor: CampnesiaColors.softGreen,
      child: Text(
        name.trim().isEmpty ? 'P' : name.trim().characters.first.toUpperCase(),
        style: TextStyle(
          fontSize:
              Theme.of(context).textTheme.headlineLarge!.fontSize! * size / 92,
          fontWeight: FontWeight.w700,
          color: CampnesiaColors.primary,
        ),
      ),
    );
    if (preview == null && avatarUrl == null) return fallback;
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: preview != null
            ? Image.memory(
                preview!,
                fit: BoxFit.cover,
                errorBuilder: (_, error, stack) => fallback,
              )
            : Image.network(
                avatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, error, stack) => fallback,
              ),
      ),
    );
  }
}
