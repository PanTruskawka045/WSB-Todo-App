import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    final hasPhoto = url != null && url.isNotEmpty;
    return Semantics(
      image: true,
      label: 'Awatar użytkownika',
      child: CircleAvatar(
        radius: 36,
        backgroundImage: const AssetImage('assets/avatar_placeholder.png'),
        foregroundImage: hasPhoto ? NetworkImage(url) : null,
        onForegroundImageError: hasPhoto ? (_, _) {} : null,
      ),
    );
  }
}
