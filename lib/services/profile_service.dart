import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../validators.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    required this.name,
    this.phone = '',
    this.city = '',
    this.address = '',
  });

  final String uid, email, name, phone, city, address;
}

class ProfileService {
  ProfileService({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<UserProfile> load() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const ProfileException('Please log in again.');
    }
    final snapshot = await _db
        .collection('users')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));
    if (_auth.currentUser?.uid != user.uid) {
      throw const ProfileException('Your account changed. Please reopen Profile.');
    }
    final data = snapshot.data() ?? <String, dynamic>{};
    String field(String key) => data[key] is String
        ? (data[key] as String).trim()
        : '';

    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      name: field('name').isEmpty
          ? (user.displayName ?? '')
          : field('name'),
      phone: field('phone'),
      city: field('city'),
      address: field('address'),
    );
  }

  Future<void> save({
    required String ownerId,
    required String name,
    required String phone,
    required String city,
    required String address,
  }) async {
    final user = _auth.currentUser;
    // The form must still belong to the account that originally loaded it.
    if (user == null || user.uid != ownerId) {
      throw const ProfileException('Your account changed. Please reopen Profile.');
    }
    final nameError = Validators.name(name);
    if (nameError != null) throw ProfileException(nameError);
    final trimmedPhone = phone.trim();
    if (trimmedPhone.isNotEmpty) {
      final phoneError = Validators.phone(trimmedPhone);
      if (phoneError != null) throw ProfileException(phoneError);
    }
    // Merge preserves the existing email, createdAt and other user settings.
    try {
      await _db.collection('users').doc(ownerId).set({
        'name': name.trim(),
        'phone': trimmedPhone,
        'city': city.trim(),
        'address': address.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      // Firestore may still sync a queued write after connectivity returns.
      throw const ProfileException(
        'Save is not confirmed yet. Reconnect, then reopen Profile to check your details.',
      );
    }
    if (_auth.currentUser?.uid != ownerId) {
      throw const ProfileException('Your account changed. Please reopen Profile.');
    }
  }
}

class ProfileException implements Exception {
  const ProfileException(this.message);
  final String message;

  @override
  String toString() => message;
}
