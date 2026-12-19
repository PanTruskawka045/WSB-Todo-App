import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> saveUserProfile(
  User user, {
  Map<String, dynamic>? googleProfile,
  FirebaseFirestore? firestore,
}) async {
  final database = firestore ?? FirebaseFirestore.instance;
  final profile = database.collection('users').doc(user.uid);

  await database.runTransaction<void>((transaction) async {
    final existingProfile = await transaction.get(profile);

    final givenName = _nonEmptyString(googleProfile?['given_name']);
    final familyName = _nonEmptyString(googleProfile?['family_name']);
    final hasGoogleNames = givenName != null || familyName != null;
    final displayName = _nonEmptyString(user.displayName) ?? '';
    final nameParts = displayName.split(RegExp(r'\s+'));

    final profileData = {
      'firstName': hasGoogleNames ? givenName ?? '' : nameParts.first,
      'lastName': hasGoogleNames
          ? familyName ?? ''
          : nameParts.skip(1).join(' '),
      'photoUrl':
          _nonEmptyString(googleProfile?['picture']) ??
          _nonEmptyString(user.photoURL) ??
          '',
    };
    if (!existingProfile.exists) {
      transaction.set(profile, profileData);
      return;
    }

    final existingData = existingProfile.data()!;
    final missingFields = {
      for (final entry in profileData.entries)
        if (entry.value.isNotEmpty &&
            _nonEmptyString(existingData[entry.key]) == null)
          entry.key: entry.value,
    };
    if (missingFields.isNotEmpty) transaction.update(profile, missingFields);
  });
}

String? _nonEmptyString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
