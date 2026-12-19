import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wsb_todo_app/features/profile/data/user_profiles.dart';

void main() {
  test(
    'An email account is enriched with Google data under the same UID',
    () async {
      final firestore = FakeFirebaseFirestore();
      final user = _User();
      final profile = firestore.collection('users').doc(user.uid);
      await saveUserProfile(user, firestore: firestore);
      expect((await profile.get()).data(), {
        'firstName': '',
        'lastName': '',
        'photoUrl': '',
      });
      final task = profile.collection('tasks').doc('existing-task');
      await task.set({'title': 'Zadanie użytkownika'});

      await saveUserProfile(
        user,
        firestore: firestore,
        googleProfile: {
          'given_name': ' Jan ',
          'family_name': ' Kowalski ',
          'picture': 'https://example.com/avatar.png',
        },
      );

      expect((await profile.get()).data(), {
        'firstName': 'Jan',
        'lastName': 'Kowalski',
        'photoUrl': 'https://example.com/avatar.png',
      });
      expect((await task.get()).data()?['title'], 'Zadanie użytkownika');
      expect((await firestore.collection('users').get()).docs, hasLength(1));
    },
  );

  test(
    'Profile completion preserves existing values and fills blank fields',
    () async {
      final firestore = FakeFirebaseFirestore();
      final user = _User();
      final profile = firestore.collection('users').doc(user.uid);
      await profile.set({
        'firstName': 'Własne imię',
        'lastName': '  ',
        'photoUrl': null,
      });

      await saveUserProfile(
        user,
        firestore: firestore,
        googleProfile: {
          'given_name': 'Jan',
          'family_name': 'Kowalski',
          'picture': 'https://example.com/avatar.png',
        },
      );
      await saveUserProfile(user, firestore: firestore);

      expect((await profile.get()).data(), {
        'firstName': 'Własne imię',
        'lastName': 'Kowalski',
        'photoUrl': 'https://example.com/avatar.png',
      });
    },
  );

  test(
    'A restored Google session completes missing data from the auth user',
    () async {
      final firestore = FakeFirebaseFirestore();
      final user = _User(
        displayName: 'Jan Kowalski',
        photoURL: 'https://example.com/avatar.png',
      );
      final profile = firestore.collection('users').doc(user.uid);
      await profile.set({'firstName': '', 'lastName': '', 'photoUrl': ''});

      await saveUserProfile(user, firestore: firestore);
      await saveUserProfile(user, firestore: firestore);

      expect((await profile.get()).data(), {
        'firstName': 'Jan',
        'lastName': 'Kowalski',
        'photoUrl': 'https://example.com/avatar.png',
      });
    },
  );
}

class _User extends Fake implements User {
  _User({this.displayName, this.photoURL});

  @override
  String get uid => 'existing-user';

  @override
  final String? displayName;

  @override
  final String? photoURL;
}
