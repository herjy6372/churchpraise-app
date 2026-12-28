import 'dart:ui' show PlatformDispatcher;

/// 설정에서 고르는 화면 언어
enum AppLanguage { system, korean, english }

/// 화면 문구의 언어. 문구는 [tr]로 쓰는 자리에서 한국어·영어를 함께 적는다.
///
/// 저장·검색에 쓰는 값(태그 이름, 한글 책 이름 등)은 언어와 관계없이 그대로 두고
/// 화면에 보여 줄 때만 바꾼다.
class L10n {
  L10n._();

  /// 지금 영어로 보여 주는지. AppSettings가 바꾼다.
  static bool isEnglish = false;

  /// [language]를 실제 언어로 바꾼다. 시스템 설정이면 기기 언어가 한국어일 때만 한국어.
  static bool resolveEnglish(AppLanguage language, {String? deviceLanguage}) =>
      switch (language) {
        AppLanguage.korean => false,
        AppLanguage.english => true,
        AppLanguage.system =>
          (deviceLanguage ??
                  PlatformDispatcher.instance.locale.languageCode) !=
              'ko',
      };

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _weekdaysKo = ['월', '화', '수', '목', '금', '토', '일'];

  static String month(int m) => tr('$m월', _months[m - 1]);

  static String monthDay(DateTime d) =>
      tr('${d.month}월 ${d.day}일', '${_months[d.month - 1]} ${d.day}');

  static String monthDayWeekday(DateTime d) => tr(
        '${monthDay(d)} (${_weekdaysKo[d.weekday - 1]})',
        '${_weekdaysEn[d.weekday - 1]}, ${monthDay(d)}',
      );
}

/// 지금 언어에 맞는 문구
String tr(String ko, String en) => L10n.isEnglish ? en : ko;
