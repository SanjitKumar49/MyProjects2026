import 'package:get/get.dart';

import 'remote_config_service.dart';

class AdFrequencyController extends GetxService {
  AdFrequencyController({this.remoteConfig});

  final RemoteConfigService? remoteConfig;

  int _operations = 0;
  int _shown = 0;
  bool _pending = false;

  int get operationCount => _operations;
  int get shownCount => _shown;
  bool get hasPendingShow => _pending;

  int get _frequency =>
      (remoteConfig ?? Get.find<RemoteConfigService>()).interstitialFrequency;

  bool registerOperationAndCheck() {
    final frequency = _frequency;
    if (frequency <= 0) return false;
    _operations++;
    if (_pending) return true;
    if (_operations % frequency == 0) {
      _pending = true;
      return true;
    }
    return false;
  }

  void markShown() {
    _pending = false;
    _shown++;
  }

  void markNotShown() {
    _pending = true;
  }

  void reset() {
    _operations = 0;
    _shown = 0;
    _pending = false;
  }
}
