import 'dart:async';

import 'package:get/get.dart';

import '../../core/utils/error_messages.dart';
import '../../routes/app_routes.dart';
import 'auth_controller.dart';

class SplashController extends GetxController {
  static const Duration _minimumDisplay = Duration(milliseconds: 900);

  final RxString errorMessage = ''.obs;
  final RxBool isReady = false.obs;

  @override
  void onInit() {
    super.onInit();
    unawaited(_decideStartRoute());
  }

  Future<void> _decideStartRoute() async {
    try {
      await Future<void>.delayed(_minimumDisplay);
      if (Get.find<AuthController>().isSignedIn) {
        await Get.offAllNamed<void>(Routes.taskList);
      } else {
        await Get.offAllNamed<void>(Routes.login);
      }
    } catch (error) {
      errorMessage.value = ErrorMessages.fromAny(error);
    } finally {
      isReady.value = true;
    }
  }

  void retry() {
    errorMessage.value = '';
    unawaited(_decideStartRoute());
  }
}
