import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'items_provider.dart'; // for firestoreServiceProvider
import '../models/user_model.dart';


// Firebase Auth instance
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

// Current user stream
final authStateProvider = StreamProvider<User?>((ref) {
  final auth = ref.watch(firebaseAuthProvider);
  return auth.authStateChanges();
});

// Current user provider
final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) => user,
    loading: () => null,
    error: (_, __) => null,
  );
});

// Current user model stream (Real-time profile updates + Subscription Data)
final userModelProvider = StreamProvider<UserModel?>((ref) {
  final currentUser = ref.watch(currentUserProvider);
  if (currentUser == null) return Stream.value(null);
  
  final firestoreService = ref.watch(firestoreServiceProvider);
  
  // Create a merged stream manually
  final userStream = firestoreService.getUserStream(currentUser.uid);
  final subStream = firestoreService.getSubscriptionStream(currentUser.uid);

  return _mergeStreams(userStream, subStream);
});

// Helper to merge streams
Stream<UserModel?> _mergeStreams(Stream<UserModel?> userStream, Stream<Map<String, dynamic>?> subStream) async* {
  // Wait for first values
  await for (final user in userStream) {
    if (user == null) {
      yield null;
      continue;
    }
    
    // We need the latest subscription data. 
    // This simple approach waits for user update then fetches sub. 
    // For true real-time on BOTH, we'd need CombineLatest from rxdart or a complex StreamController.
    // Given constraints, let's just listen to userStream and *fetch* sub data, 
    // OR just use a cleaner implementation if possible.
    // Actually, listening to `subStream.first` inside loop is bad.
    // Let's use a simpler approach: Just yield the user for now, 
    // and rely on a separate provider for active Subscription if needed? 
    // NO, the requirement is to merge.
    
    // Better Standard Dart Approach:
    // Listen to both.
    // But since I can't write 50 lines of StreamController logic here easily,
    // I will use a StreamController.
    
    // NOTE: For simplicity in this constrained environment, I will use a simplified approach:
    // Listen to user stream, and nested listen to sub stream.
    
    // ACTUALLY, riverpod allows watching other providers!
    // I can split this into `userProfileProvider` and `userSubscriptionProvider`.
    // Then `userModelProvider` just combines `ref.watch(userProfileProvider.stream)`... wait, stream provider combining is hard.
    
    // Let's stick to the inline StreamController approach.
    // I'll implementation a helper below.
    yield* _combineLatest(userStream, subStream);
  }
}

Stream<UserModel?> _combineLatest(Stream<UserModel?> userAbs, Stream<Map<String, dynamic>?> subAbs) {
  final controller = StreamController<UserModel?>();
  UserModel? lastUser;
  Map<String, dynamic>? lastSub;

  void update() {
    if (lastUser != null) {
      if (lastSub != null) {
        controller.add(lastUser!.copyWith(
          subscriptionTier: lastSub!['subscriptionTier'],
          subscriptionStatus: lastSub!['subscriptionStatus'],
          subscriptionExpiry: (lastSub!['subscriptionExpiry'] as Timestamp?)?.toDate(),
        ));
      } else {
        controller.add(lastUser);
      }
    } else {
      controller.add(null);
    }
  }

  userAbs.listen((u) { lastUser = u; update(); });
  subAbs.listen((s) { lastSub = s; update(); });

  return controller.stream;
}

// Auth service provider
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(firebaseAuthProvider));
});

class AuthService {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  AuthService(this._auth);

  // Email/Password Sign Up
  Future<UserCredential?> signUpWithEmail(String email, String password, String name) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      // Update display name
      await credential.user?.updateDisplayName(name);
      await credential.user?.reload();
      
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Email/Password Sign In
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Google Sign In
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        // The user canceled the sign-in
        return null; 
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Once signed in, return the UserCredential
      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Google Sign In failed: $e';
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // Password Reset
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Wrong password provided.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Authentication error: ${e.message}';
    }
  }
}
