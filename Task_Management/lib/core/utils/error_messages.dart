import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import 'app_exceptions.dart';

class ErrorMessages {
  ErrorMessages._();

  static String fromFirebaseAuth(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'The email address is badly formatted.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
          return 'No account found with this email.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'email-already-in-use':
          return 'An account already exists with this email.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
        case 'operation-not-allowed':
          return 'Email/Password sign-in is not enabled in Firebase.';
        case 'network-request-failed':
          return 'Network error. Check your connection and try again.';
        default:
          return error.message ?? 'Authentication failed. Please try again.';
      }
    }
    if (error is AppException) return error.message;
    if (error is PlatformException) {
      return 'Unexpected platform error. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  static String fromFirestore(Object error) {
    if (error is StaleDataException) return error.message;
    if (error is AppException) return error.message;

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to perform this action.';
        case 'unavailable':
          return 'Network unavailable. Showing last saved data.';
        case 'not-found':
          return 'The requested document was not found.';
        case 'aborted':
          return 'The operation was cancelled due to a conflict. Please retry.';
        case 'failed-precondition':
          return 'A required Firestore index is missing. '
              'Deploy the indexes from firestore.indexes.json.';
        case 'deadline-exceeded':
          return 'The request timed out. Please try again.';
        case 'resource-exhausted':
          return 'Quota exceeded. Please try again later.';
        case 'invalid-argument':
          return 'Invalid data supplied.';
        default:
          return error.message ?? 'Firestore error. Please try again.';
      }
    }
    if (error is NetworkException) return error.message;
    return 'Something went wrong. Please try again.';
  }

  static String fromAny(Object error) {
    if (error is FirebaseAuthException) return fromFirebaseAuth(error);
    if (error is FirebaseException) return fromFirestore(error);
    if (error is AppException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
