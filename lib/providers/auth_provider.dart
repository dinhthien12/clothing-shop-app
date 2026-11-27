import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  StreamSubscription<User?>? _authSubscription;

  User? get user => _user;
  String? get uid => _user?.uid;
  bool get isLoggedIn => _user != null;
  String? get userEmail => _user?.email;
  String? get userName =>
      _user?.displayName ?? _user?.email?.split('@').first;
  bool get isEmailVerified => _user?.emailVerified ?? false;

  AuthProvider() {
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      _user = user;
      notifyListeners();
    });
  }

  // Gọi lúc app khởi động để kiểm tra tài khoản có còn tồn tại
  // trên Firebase hay không (phòng trường hợp bị xóa từ Console)
  Future<void> validateCurrentSession() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    try {
      await currentUser.reload();
      _user = _auth.currentUser;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'user-disabled') {
        await _auth.signOut();
        _user = null;
        notifyListeners();
      }
    } catch (_) {

    }
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> register(
      String email,
      String password,
      String name,
      ) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final newUser = credential.user;
    if (newUser == null) return;

    await newUser.updateDisplayName(name);

    await _firestore.collection("users").doc(newUser.uid).set({
      "name": name,
      "email": email,
      "createdAt": FieldValue.serverTimestamp(),
    });

    await newUser.reload();

    _user = _auth.currentUser;
    notifyListeners();
  }

  Future<void> updateUserName(String name) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    await currentUser.updateDisplayName(name);

    await _firestore.collection("users").doc(currentUser.uid).set(
      {"name": name},
      SetOptions(merge: true),
    );

    await currentUser.reload();

    _user = _auth.currentUser;
    notifyListeners();
  }

  Future<void> sendEmailVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  Future<void> forgotPassword(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}