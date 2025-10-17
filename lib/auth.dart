// import 'package:firebase_auth/firebase_auth.dart';

// class Auth {
// final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
//    User? get currentUser => _firebaseAuth.currentUser;
// Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

// Future<void> signinwithemailandpassword({
// required String email,
// required String password,
// })
// async {
//   await _firebaseAuth.signInWithEmailAndPassword(email: email, password: password);
// }

// Future<void>CreateUserWithEmailAndPassword({
// required String email,
// required String password,
// })
// async {
//   await _firebaseAuth.createUserWithEmailAndPassword(email: email, password: password);
// }

// Future<void>signout() async {
//   await _firebaseAuth.signOut();
// }
// }

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:google_sign_in/google_sign_in.dart'; // COMMENTED OUT

class Auth {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // final GoogleSignIn _googleSignIn = GoogleSignIn(); // COMMENTED OUT

  User? get currentUser => _firebaseAuth.currentUser;
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Email and Password Authentication
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw FirebaseAuthException(code: e.code, message: e.message);
    }
  }

  Future<void> createUserWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update user profile and create user document
      await userCredential.user!.updateDisplayName(displayName);
      await _createUserDocument(userCredential.user!);
    } on FirebaseAuthException catch (e) {
      throw FirebaseAuthException(code: e.code, message: e.message);
    }
  }

  // Google Sign-In - COMMENTED OUT
  /*
  Future<UserCredential> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw FirebaseAuthException(
          code: 'cancelled',
          message: 'Google Sign-In was cancelled',
        );
      }

      final GoogleSignInAuthentication googleAuth = 
          await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(credential);

      if (userCredential.additionalUserInfo!.isNewUser) {
        await _createUserDocument(userCredential.user!);
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw FirebaseAuthException(code: e.code, message: e.message);
    } catch (e) {
      throw FirebaseAuthException(
        code: 'google_sign_in_failed',
        message: 'Google Sign-In failed: $e',
      );
    }
  }
  */

  // Create user document in Firestore
  Future<void> _createUserDocument(User user) async {
    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email,
      'displayName': user.displayName ?? user.email!.split('@')[0],
      'photoURL': user.photoURL,
      'isOnline': true,
      'contacts': [],
      'savedUsers': [],
      'createdAt': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
      'themePreference': 'system',
    });
  }

  // Update user profile
  Future<void> updateUserProfile({
    String? displayName,
    String? photoURL,
  }) async {
    if (displayName != null) {
      await currentUser!.updateDisplayName(displayName);
    }
    if (photoURL != null) {
      await currentUser!.updatePhotoURL(photoURL);
    }

    final updateData = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (displayName != null) updateData['displayName'] = displayName;
    if (photoURL != null) updateData['photoURL'] = photoURL;

    await _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .update(updateData);
  }

  // Add user to contacts
  Future<void> addToContacts(String contactUserId) async {
    await _firestore.collection('users').doc(currentUser!.uid).update({
      'contacts': FieldValue.arrayUnion([contactUserId]),
    });
  }

  // Save user
  Future<void> saveUser(String savedUserId) async {
    await _firestore.collection('users').doc(currentUser!.uid).update({
      'savedUsers': FieldValue.arrayUnion([savedUserId]),
    });
  }

  // Get user contacts
  Stream<List<String>> getUserContacts() {
    return _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .snapshots()
        .map(
          (snapshot) => List<String>.from(snapshot.data()?['contacts'] ?? []),
        );
  }

  // Get saved users
  Stream<List<String>> getSavedUsers() {
    return _firestore
        .collection('users')
        .doc(currentUser!.uid)
        .snapshots()
        .map(
          (snapshot) => List<String>.from(snapshot.data()?['savedUsers'] ?? []),
        );
  }

  // Sign out
  Future<void> signOut() async {
    if (currentUser != null) {
      await _firestore.collection('users').doc(currentUser!.uid).update({
        'isOnline': false,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    }

    // await _googleSignIn.signOut(); // COMMENTED OUT
    await _firebaseAuth.signOut();
  }

  // Get user data from Firestore
  Stream<DocumentSnapshot> getUserData(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }
}
