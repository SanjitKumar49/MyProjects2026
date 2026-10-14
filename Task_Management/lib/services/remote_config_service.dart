import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../core/constants/app_constants.dart';

class RemoteConfigService extends GetxService {
  RemoteConfigService({FirebaseRemoteConfig? remoteConfig})
    : _injected = remoteConfig;

  final FirebaseRemoteConfig? _injected;

  FirebaseRemoteConfig get _config =>
      _injected ?? FirebaseRemoteConfig.instance;

  final RxInt revision = 0.obs;

  bool _initialised = false;
  bool _lastFetchFailed = false;

  bool get isInitialised => _initialised;
  bool get lastFetchFailed => _lastFetchFailed;

  Future<RemoteConfigService> init() async {
    try {
      await _config.setDefaults(AppConstants.remoteConfigDefaults);
      await _config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? AppConstants.remoteConfigFetchIntervalDebug
              : AppConstants.remoteConfigFetchInterval,
        ),
      );
      await _config.fetchAndActivate();
      _lastFetchFailed = false;
    } catch (_) {
      _lastFetchFailed = true;
    } finally {
      _initialised = true;
      revision.value++;
    }
    return this;
  }

  Future<void> refresh() async {
    try {
      await _config.fetchAndActivate();
      _lastFetchFailed = false;
    } catch (_) {
      _lastFetchFailed = true;
    }
    revision.value++;
  }

  bool _bool(String key) {
    final fallback = AppConstants.remoteConfigDefaults[key] as bool;
    try {
      return _config.getBool(key);
    } catch (_) {
      return fallback;
    }
  }

  int _int(String key) {
    final fallback = AppConstants.remoteConfigDefaults[key] as int;
    try {
      return _config.getInt(key);
    } catch (_) {
      return fallback;
    }
  }

  bool get adsEnabled => _bool(AppConstants.rcAdsEnabled);
  bool get bannerEnabled => adsEnabled && _bool(AppConstants.rcBannerEnabled);
  bool get interstitialEnabled =>
      adsEnabled && _bool(AppConstants.rcInterstitialEnabled);
  bool get rewardedEnabled =>
      adsEnabled && _bool(AppConstants.rcRewardedEnabled);

  int get interstitialFrequency => _int(AppConstants.rcInterstitialFrequency);

  Duration get adLoadTimeout {
    final seconds = _int(AppConstants.rcAdLoadTimeout).clamp(1, 30);
    return Duration(seconds: seconds);
  }
}
