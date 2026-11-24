import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';

/// The user directory: every Firestore call about accounts lives here.
///
/// Two collections, both written only by their own account:
///   - `users/{uid}`: the public profile (email, display name), so shared
///     lists can show their members' names;
///   - `emails/{email}`: a lookup table from an exact email to its UID, so an
///     owner can add a member by email.
/// The rules allow reading ONE document of either by its ID, but never listing
/// them, so nobody can harvest every user's email.
///
/// Passwords are not here. They stay hashed inside Firebase Authentication.
class UserService {
  final CollectionReference<Map<String, dynamic>> _users =
      FirebaseFirestore.instance.collection('users');
  final CollectionReference<Map<String, dynamic>> _emails =
      FirebaseFirestore.instance.collection('emails');

  /// Copies the account's email and name from Firebase Authentication into
  /// the directory, if they changed.
  ///
  /// Called when someone signs in or the app starts signed in (AuthGate),
  /// right after registering, and after a name change. Calling it at sign-in
  /// also covers accounts created before Lab 3 and email changes made through
  /// the confirmation link.
  Future<void> syncProfile(User user) async {
    final email = user.email;
    if (email == null) return;

    final profileRef = _users.doc(user.uid);
    final existing = await profileRef.get();
    final oldEmail = existing.data()?['email'];

    // Only what other members need to see. Lab 3 also stored createdAt and
    // updatedAt here: the first repeated Firebase Authentication's own
    // creation time, and nothing ever read the second.
    final Map<String, dynamic> profile = {
      'email': email,
      'displayName': user.displayName,
    };

    // Nothing changed: skip the write. Comparing the whole document also
    // rewrites (once) a Lab 3 profile that still has the two old fields.
    if (mapEquals(existing.data(), profile)) return;

    // A batch writes everything or nothing. `set` without merge replaces the
    // whole document, which is what drops the old fields.
    final batch = FirebaseFirestore.instance.batch();
    batch.set(profileRef, profile);
    batch.set(_emails.doc(email.toLowerCase()), {'uid': user.uid});

    // The email changed: the old address must stop pointing at this account.
    if (oldEmail is String && oldEmail.toLowerCase() != email.toLowerCase()) {
      batch.delete(_emails.doc(oldEmail.toLowerCase()));
    }
    await batch.commit();
  }

  /// The UID of the account using exactly [email], or null if none does.
  Future<String?> findUidByEmail(String email) async {
    final doc = await _emails.doc(email.trim().toLowerCase()).get();
    final uid = doc.data()?['uid'];
    return uid is String ? uid : null;
  }

  /// The profiles of the given accounts, in the same order.
  ///
  /// One `get` per account rather than a single query: the rules forbid
  /// listing `users`, and that's the point.
  Future<List<UserProfile>> getProfiles(List<String> uids) {
    return Future.wait(
      uids.map((uid) async => UserProfile.fromDoc(await _users.doc(uid).get())),
    );
  }
}
