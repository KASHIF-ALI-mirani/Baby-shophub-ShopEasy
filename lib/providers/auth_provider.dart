import 'package:babyshophub/routes/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  User? get user => _auth.currentUser;

  Future<void> signIn(
      String email, String password, BuildContext context) async {
    UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email, password: password);

    DocumentSnapshot documentSnapshot =
        await _db.collection("users").doc(userCredential.user!.uid).get();

    final role = documentSnapshot["role"];
    if (role == "vendor") {
      // Use router paths for consistency with GoRouter
      Navigator.of(context).popUntil((route) => route.isFirst);
      // Trigger router refresh and navigate
      AppRouter.authNotifier.value = !AppRouter.authNotifier.value;
      Future.microtask(() => GoRouter.of(context).go('/vendor/dashboard'));
    } else if (role == "user") {
      Navigator.of(context).popUntil((route) => route.isFirst);
      AppRouter.authNotifier.value = !AppRouter.authNotifier.value;
      Future.microtask(() => GoRouter.of(context).go('/'));
    } else if (role == "admin") {
      Navigator.of(context).popUntil((route) => route.isFirst);
      AppRouter.authNotifier.value = !AppRouter.authNotifier.value;
      Future.microtask(() => GoRouter.of(context).go('/admin/dashboard'));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Invalid User")));
    }
    // ensure listeners update
    notifyListeners();
  }

  Future<void> register(String email, String password,
      {String? role, String? name, String? phone}) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    final uid = cred.user!.uid;

    await _db.collection('users').doc(uid).set({
      'uid': uid,
      'email': email,
      'name': name ?? '',
      'phone': phone ?? '',
      'image': '',
      "role": role ?? "",
    });
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> signInWithPhone(
      String phoneNumber, Function(String) codeSentCallback) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (e) => throw e,
      codeSent: (verificationId, _) => codeSentCallback(verificationId),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  Future<void> verifySmsCode(String verificationId, String smsCode) async {
    final cred = PhoneAuthProvider.credential(
        verificationId: verificationId, smsCode: smsCode);
    final result = await _auth.signInWithCredential(cred);

    final uid = result.user!.uid;
    final doc = await _db.collection('users').doc(uid).get();

    if (!doc.exists) {
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'email': '',
        'name': '',
        'phone': result.user?.phoneNumber ?? '',
        'image': '',
      });
    }
  }

  Future<void> signInWithGoogle() async {
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final result = await _auth.signInWithCredential(credential);
    final uid = result.user!.uid;
    final userDoc = await _db.collection('users').doc(uid).get();

    if (!userDoc.exists) {
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'email': result.user!.email,
        'name': result.user!.displayName ?? '',
        'phone': result.user!.phoneNumber ?? '',
        'image': result.user!.photoURL ?? '',
      });
    }
  }
}
