import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../core/enums/enums.dart';
import '../../core/utils/error_messages.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_frequency_controller.dart';

class AuthController extends GetxController {
  AuthController({
    required AuthRepository authRepository,
    required UserRepository userRepository,
  }) : _auth = authRepository,
       _users = userRepository;

  final AuthRepository _auth;
  final UserRepository _users;

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  final Rxn<User> firebaseUser = Rxn<User>();

  final Rxn<UserModel> profile = Rxn<UserModel>();

  StreamSubscription<User?>? _authSubscription;

  String get displayName => profile.value?.name.isNotEmpty == true
      ? profile.value!.name
      : (firebaseUser.value?.email ?? 'User');

  UserRole get role => profile.value?.role ?? UserRole.member;
  bool get isAdmin => role.isAdmin;
  bool get isSignedIn => firebaseUser.value != null;

  bool canManage(String ownerId) => profile.value?.canManage(ownerId) ?? false;

  @override
  void onInit() {
    super.onInit();

    final existing = _auth.currentUser;
    if (existing != null) {
      firebaseUser.value = existing;
      unawaited(_loadProfile(existing.uid));
    }

    _authSubscription = _auth.authStateChanges.listen(
      _onAuthStateChanged,
      onError: (_) {},
    );
  }

  void _onAuthStateChanged(User? user) {
    firebaseUser.value = user;
    if (user == null) {
      profile.value = null;
      _redirectForSignedOutUser();
    } else {
      unawaited(_loadProfile(user.uid));
      _redirectForSignedInUser();
    }
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final loaded = await _users.getProfile(uid);
      profile.value =
          loaded ??
          UserModel(
            uid: uid,
            name: '',
            email: firebaseUser.value?.email ?? '',
            role: UserRole.member,
          );
    } catch (_) {
      profile.value ??= UserModel(
        uid: uid,
        name: '',
        email: firebaseUser.value?.email ?? '',
        role: UserRole.member,
      );
    }
  }

  Future<void> refreshProfile() async {
    final uid = firebaseUser.value?.uid;
    if (uid != null) await _loadProfile(uid);
  }

  void _redirectForSignedOutUser() {
    if (Get.currentRoute == Routes.splash) return;
    if (Get.currentRoute == Routes.login ||
        Get.currentRoute == Routes.register) {
      return;
    }
    Get.offAllNamed<void>(Routes.login);
  }

  void _redirectForSignedInUser() {
    if (Get.currentRoute == Routes.splash) return;
    if (Get.currentRoute == Routes.login ||
        Get.currentRoute == Routes.register) {
      Get.offAllNamed<void>(Routes.taskList);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    errorMessage.value = null;
    isLoading.value = true;
    try {
      await _auth.login(email: email, password: password);
      return true;
    } catch (error) {
      errorMessage.value = ErrorMessages.fromFirebaseAuth(error);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    errorMessage.value = null;
    isLoading.value = true;
    try {
      final credential = await _auth.register(email: email, password: password);
      final uid = credential.user?.uid;
      if (uid == null) {
        throw const GenericAuthFailure();
      }
      await _users.createProfile(uid: uid, name: name, email: email);
      return true;
    } catch (error) {
      errorMessage.value = ErrorMessages.fromAny(error);
      return _auth.isSignedIn;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    errorMessage.value = null;
    try {
      await _auth.logout();
      if (Get.isRegistered<AdFrequencyController>()) {
        Get.find<AdFrequencyController>().reset();
      }
    } catch (error) {
      errorMessage.value = ErrorMessages.fromAny(error);
    }
  }

  void clearError() => errorMessage.value = null;

  @override
  void onClose() {
    _authSubscription?.cancel();
    super.onClose();
  }
}

class GenericAuthFailure implements Exception {
  const GenericAuthFailure();
}
