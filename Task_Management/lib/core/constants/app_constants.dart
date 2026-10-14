class AppConstants {
  AppConstants._();

  static const int pageSize = 20;

  static const int maxPages = 500;

  static const Duration searchDebounce = Duration(milliseconds: 400);

  static const String rcAdsEnabled = 'ads_enabled';
  static const String rcBannerEnabled = 'banner_enabled';
  static const String rcInterstitialEnabled = 'interstitial_enabled';
  static const String rcRewardedEnabled = 'rewarded_enabled';
  static const String rcInterstitialFrequency = 'interstitial_frequency';
  static const String rcAdLoadTimeout = 'ad_load_timeout';

  static const Map<String, dynamic> remoteConfigDefaults = <String, dynamic>{
    rcAdsEnabled: true,
    rcBannerEnabled: true,
    rcInterstitialEnabled: true,
    rcRewardedEnabled: true,
    rcInterstitialFrequency: 1,
    rcAdLoadTimeout: 5,
  };

  static const Duration remoteConfigFetchInterval = Duration(hours: 1);
  static const Duration remoteConfigFetchIntervalDebug = Duration.zero;

  static const String testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String testRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  static const Duration adRetryDelay = Duration(seconds: 20);
}
