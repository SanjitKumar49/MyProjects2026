import 'dart:async';

import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/constants/app_constants.dart';
import 'remote_config_service.dart';

class AdService extends GetxService {
  AdService({this.remoteConfig});

  final RemoteConfigService? remoteConfig;

  RemoteConfigService get config =>
      remoteConfig ?? Get.find<RemoteConfigService>();

  bool _initialized = false;
  Future<void>? _initFuture;

  BannerAd? _banner;
  Timer? _bannerRetry;
  final Rxn<BannerAd> banner = Rxn<BannerAd>();
  final RxBool bannerLoaded = false.obs;
  final RxBool bannerFailed = false.obs;

  InterstitialAd? _interstitial;
  bool _interstitialLoading = false;
  Timer? _interstitialRetry;

  RewardedAd? _rewarded;
  bool _rewardedLoading = false;
  Timer? _rewardedRetry;

  final RxBool adFreeSession = false.obs;

  bool get adsInitialized => _initialized;

  Future<AdService> start() async {
    await _ensureInitialized();
    if (_initialized) {
      loadBanner();
      loadInterstitial();
      loadRewarded();
    }
    return this;
  }

  Future<void> _ensureInitialized() {
    if (_initialized) return Future<void>.value();
    return _initFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
    } catch (_) {
      _initialized = false;
      _initFuture = null;
    }
  }

  void loadBanner() {
    if (_banner != null || adFreeSession.value) return;
    if (!config.bannerEnabled) return;
    if (!_initialized) {
      unawaited(_ensureInitialized().then((_) {
        if (_initialized) loadBanner();
      }));
      return;
    }

    final ad = BannerAd(
      adUnitId: AppConstants.testBannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          bannerFailed.value = false;
          bannerLoaded.value = true;
        },
        onAdFailedToLoad: (ad, error) {
          bannerFailed.value = true;
          bannerLoaded.value = false;
          ad.dispose();
          if (identical(_banner, ad)) {
            _banner = null;
            banner.value = null;
          }
          _scheduleBannerRetry();
        },
      ),
    );

    _banner = ad;
    banner.value = ad;
    bannerLoaded.value = false;
    ad.load();
  }

  void _scheduleBannerRetry() {
    _bannerRetry?.cancel();
    _bannerRetry = Timer(AppConstants.adRetryDelay, loadBanner);
  }

  void hideBanner() {
    _bannerRetry?.cancel();
  }

  void loadInterstitial() {
    if (_interstitial != null || _interstitialLoading) return;
    if (!config.interstitialEnabled) return;
    if (!_initialized) {
      unawaited(_ensureInitialized().then((_) {
        if (_initialized) loadInterstitial();
      }));
      return;
    }

    _interstitialLoading = true;
    InterstitialAd.load(
      adUnitId: AppConstants.testInterstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          if (_interstitial != null) {
            ad.dispose();
            return;
          }
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _interstitialLoading = false;
          _scheduleInterstitialRetry();
        },
      ),
    );
  }

  void _scheduleInterstitialRetry() {
    _interstitialRetry?.cancel();
    _interstitialRetry = Timer(AppConstants.adRetryDelay, loadInterstitial);
  }

  Future<InterstitialAd?> _waitForInterstitialAd() async {
    final deadline = DateTime.now().add(config.adLoadTimeout);
    while (_interstitial == null && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    return _interstitial;
  }

  Future<bool> showInterstitialIfReady() async {
    if (!config.interstitialEnabled || adFreeSession.value) return false;
    if (!_initialized) {
      await _ensureInitialized().timeout(
        config.adLoadTimeout,
        onTimeout: () {},
      );
    }
    if (_interstitial == null) loadInterstitial();
    final ad = _interstitial ?? await _waitForInterstitialAd();
    if (ad == null) return false;

    _interstitial = null;
    var presented = false;

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (ad) {
        presented = true;
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadInterstitial();
      },
    );

    try {
      await ad.show();
      return presented;
    } catch (_) {
      ad.dispose();
      loadInterstitial();
      return false;
    }
  }

  void loadRewarded() {
    if (_rewarded != null || _rewardedLoading) return;
    if (!config.rewardedEnabled) return;
    if (!_initialized) {
      unawaited(_ensureInitialized().then((_) {
        if (_initialized) loadRewarded();
      }));
      return;
    }

    _rewardedLoading = true;
    RewardedAd.load(
      adUnitId: AppConstants.testRewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedLoading = false;
          if (_rewarded != null) {
            ad.dispose();
            return;
          }
          _rewarded = ad;
        },
        onAdFailedToLoad: (error) {
          _rewardedLoading = false;
          _scheduleRewardedRetry();
        },
      ),
    );
  }

  void _scheduleRewardedRetry() {
    _rewardedRetry?.cancel();
    _rewardedRetry = Timer(AppConstants.adRetryDelay, loadRewarded);
  }

  Future<RewardedAd?> _waitForRewardedAd() async {
    final deadline = DateTime.now().add(config.adLoadTimeout);
    while (_rewarded == null && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    return _rewarded;
  }

  Future<bool> showRewarded({
    required void Function(RewardItem reward) onUserEarnedReward,
  }) async {
    if (!config.rewardedEnabled || adFreeSession.value) return false;

    if (_rewarded == null) loadRewarded();
    final ad = _rewarded ?? await _waitForRewardedAd();
    if (ad == null) return false;

    _rewarded = null;
    var presented = false;

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (ad) {
        presented = true;
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadRewarded();
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (ad, reward) => onUserEarnedReward(reward),
      );
      return true;
    } catch (_) {
      ad.dispose();
      loadRewarded();
      return presented;
    }
  }

  void grantAdFreeSession() {
    adFreeSession.value = true;
    hideBanner();
    _interstitialRetry?.cancel();
    _rewardedRetry?.cancel();
    final interstitial = _interstitial;
    _interstitial = null;
    interstitial?.dispose();
    final rewarded = _rewarded;
    _rewarded = null;
    rewarded?.dispose();
  }

  @override
  void onClose() {
    _bannerRetry?.cancel();
    _interstitialRetry?.cancel();
    _rewardedRetry?.cancel();
    _banner?.dispose();
    _interstitial?.dispose();
    _rewarded?.dispose();
    super.onClose();
  }
}
