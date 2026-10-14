import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../../services/ad_service.dart';
import '../../../../services/remote_config_service.dart';

class BannerAdWidget extends StatelessWidget {
  const BannerAdWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final ads = Get.find<AdService>();
    final remoteConfig = Get.find<RemoteConfigService>();
    return Obx(() {
      remoteConfig.revision.value;
      if (!remoteConfig.bannerEnabled) return const SizedBox.shrink();
      if (ads.adFreeSession.value) return const SizedBox.shrink();
      final ad = ads.banner.value;
      if (ad == null || !ads.bannerLoaded.value) return const SizedBox.shrink();
      return Container(
        alignment: Alignment.center,
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      );
    });
  }
}
