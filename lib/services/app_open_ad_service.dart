import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 앱을 켤 때(처음 실행)만 한 번 보여 주는 AdMob 앱 오프닝 광고.
/// 다른 앱에 갔다가 돌아올 때는 보여 주지 않는다 (예배 중 YouTube에서 돌아올 때 방해하지 않게).
class AppOpenAdService {
  // AdMob 앱 오프닝 광고 단위 ID ('앱 시작 광고'). 비어 있으면 출시 빌드에서는 광고를 띄우지 않는다.
  static const _androidUnitId = 'ca-app-pub-7570680889732004/1923104996';
  // iOS는 AdMob에 iOS 앱을 따로 등록해야 함 (Info.plist의 앱 ID도 지금은 테스트 ID)
  static const _iosUnitId = '';

  // Google 공식 테스트 광고 단위 (디버그·프로필 빌드)
  static const _testAndroidUnitId = 'ca-app-pub-3940256099942544/9257395921';
  static const _testIosUnitId = 'ca-app-pub-3940256099942544/5575463023';

  static const _firstRunKey = 'ads_first_run_ms';
  static const _lastShownKey = 'ads_app_open_last_shown_ms';

  /// 설치한 첫날은 광고 없이
  static const firstDayFree = Duration(days: 1);

  /// 예배 중에 앱을 다시 켜도 또 나오지 않게
  static const minInterval = Duration(hours: 4);

  /// 앱을 켠 뒤 이 시간 안에 광고를 띄우지 못하면 이번에는 건너뛴다 (쓰는 도중에 갑자기 뜨지 않게)
  static const launchDeadline = Duration(seconds: 4);

  @visibleForTesting
  static bool shouldShow({
    required DateTime now,
    required DateTime firstRun,
    DateTime? lastShown,
  }) =>
      now.difference(firstRun) >= firstDayFree &&
      (lastShown == null || now.difference(lastShown) >= minInterval);

  static String? get _unitId {
    if (!Platform.isAndroid && !Platform.isIOS) return null;
    final id = kReleaseMode
        ? (Platform.isIOS ? _iosUnitId : _androidUnitId)
        : (Platform.isIOS ? _testIosUnitId : _testAndroidUnitId);
    return id.isEmpty ? null : id;
  }

  /// 앱 시작 직후 한 번 부른다. 광고가 실패해도 앱 사용에는 영향을 주지 않는다.
  static Future<void> showOnLaunch() async {
    try {
      await _showOnLaunch(Stopwatch()..start());
    } catch (e) {
      debugPrint('앱 오프닝 광고 건너뜀: $e');
    }
  }

  static Future<void> _showOnLaunch(Stopwatch sinceLaunch) async {
    final unitId = _unitId;
    if (unitId == null) return;

    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final firstRun = prefs.getInt(_firstRunKey);
    if (firstRun == null) {
      await prefs.setInt(_firstRunKey, now.millisecondsSinceEpoch);
      return;
    }
    final lastShown = prefs.getInt(_lastShownKey);
    if (!shouldShow(
      now: now,
      firstRun: DateTime.fromMillisecondsSinceEpoch(firstRun),
      lastShown: lastShown == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastShown),
    )) {
      return;
    }

    // 유럽 등 동의가 필요한 지역이면 Google 동의 창을 보여 준다. 동의 확인은 매번 새로 하되,
    // 지난번에 이미 광고를 요청할 수 있었다면 확인을 기다리지 않고 바로 광고를 받는다 (약 2초 단축)
    final consent = _gatherConsent();
    if (!await ConsentInformation.instance.canRequestAds() && !await consent) {
      return;
    }
    await MobileAds.instance.initialize();

    final timeLeft = launchDeadline - sinceLaunch.elapsed;
    if (timeLeft <= Duration.zero) return;
    final ad = await _load(unitId, timeLeft);
    if (ad == null) return;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => ad.dispose(),
      onAdFailedToShowFullScreenContent: (ad, _) => ad.dispose(),
    );
    await prefs.setInt(_lastShownKey, now.millisecondsSinceEpoch);
    await ad.show();
  }

  static Future<bool> _gatherConsent() async {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => done.complete()),
      (_) => done.complete(),
    );
    await done.future;
    return ConsentInformation.instance.canRequestAds();
  }

  /// 제한 시간 안에 불러온 광고만 돌려준다. 늦게 도착한 광고는 바로 버린다.
  static Future<AppOpenAd?> _load(String unitId, Duration timeLeft) async {
    final result = Completer<AppOpenAd?>();
    final timer = Timer(timeLeft, () {
      if (!result.isCompleted) result.complete(null);
    });
    await AppOpenAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          if (result.isCompleted) {
            ad.dispose();
          } else {
            result.complete(ad);
          }
        },
        onAdFailedToLoad: (_) {
          if (!result.isCompleted) result.complete(null);
        },
      ),
    );
    final ad = await result.future;
    timer.cancel();
    return ad;
  }
}
