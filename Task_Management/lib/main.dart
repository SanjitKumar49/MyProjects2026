import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'services/ad_frequency_controller.dart';
import 'services/ad_service.dart';
import 'services/connectivity_service.dart';
import 'services/remote_config_service.dart';

Future<void> main() => bootstrap();

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = true;
  try {
    await Firebase.initializeApp();
  } catch (_) {
    firebaseReady = false;
  }

  Get.put(RemoteConfigService(), permanent: true);
  Get.put(ConnectivityService(), permanent: true);
  Get.put(AdFrequencyController(), permanent: true);
  Get.put(AdService(), permanent: true);

  if (firebaseReady) {
    unawaited(Get.find<RemoteConfigService>().init());
    unawaited(Get.find<ConnectivityService>().init());
  }

  runApp(TaskManagementApp(firebaseReady: firebaseReady));

  if (firebaseReady) {
    unawaited(Get.find<AdService>().start());
  }
}
