import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/theme/app_theme.dart';
import '../routes/app_routes.dart';
import '../services/ad_service.dart';
import '../services/remote_config_service.dart';
import 'app_pages.dart';
import 'bindings/initial_binding.dart';
import 'firebase_error_view.dart';

class TaskManagementApp extends StatefulWidget {
  const TaskManagementApp({super.key, required this.firebaseReady});

  final bool firebaseReady;

  @override
  State<TaskManagementApp> createState() => _TaskManagementAppState();
}

class _TaskManagementAppState extends State<TaskManagementApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (Get.isRegistered<RemoteConfigService>()) {
        Get.find<RemoteConfigService>().refresh();
      }
      if (Get.isRegistered<AdService>()) {
        final ads = Get.find<AdService>();
        ads.loadBanner();
        ads.loadInterstitial();
        ads.loadRewarded();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.firebaseReady) {
      return MaterialApp(
        title: 'Task Manager',
        debugShowCheckedModeBanner: false,
        home: const FirebaseErrorView(),
      );
    }

    return GetMaterialApp(
      title: 'Task Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      initialBinding: InitialBinding(),
      initialRoute: Routes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
    );
  }
}
