import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityService extends GetxService {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final RxBool isOnline = true.obs;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<ConnectivityService> init() async {
    try {
      final results = await _connectivity.checkConnectivity();
      isOnline.value = _hasConnection(results);
      _subscription = _connectivity.onConnectivityChanged.listen((results) {
        isOnline.value = _hasConnection(results);
      });
    } catch (_) {
      isOnline.value = true;
    }
    return this;
  }

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
