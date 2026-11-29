import 'package:churchpraise/data/credits.dart';
import 'package:churchpraise/data/hymn_data.dart';
import 'package:churchpraise/utils/safe_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('허용된 https 링크만 통과', () {
    expect(isAllowedExternalLink('https://www.youtube.com/watch?v=abc'), isTrue);
    expect(isAllowedExternalLink('https://youtu.be/abc'), isTrue);
    expect(isAllowedExternalLink(
        'https://play.google.com/store/apps/details?id=com.terablack.churchpraise'), isTrue);
    expect(isAllowedExternalLink(
        'https://herjy6372.github.io/churchpraise/privacy_policy.html'), isTrue);
  });

  test('http, 다른 도메인, 다른 스킴, 빈 값은 거부', () {
    expect(isAllowedExternalLink('http://www.youtube.com/watch?v=abc'), isFalse);
    expect(isAllowedExternalLink('https://youtube.com.evil.example/x'), isFalse);
    expect(isAllowedExternalLink('https://example.com/'), isFalse);
    expect(isAllowedExternalLink('intent://scan/#Intent;scheme=zxing;end'), isFalse);
    expect(isAllowedExternalLink('file:///etc/hosts'), isFalse);
    expect(isAllowedExternalLink(''), isFalse);
    expect(isAllowedExternalLink(null), isFalse);
  });

  test('앱에 들어 있는 찬송가 YouTube 링크는 모두 허용됨', () {
    final bad = HymnData.youtubeUrls.values
        .where((u) => !isAllowedExternalLink(u))
        .toList();
    expect(bad, isEmpty);
  });

  test('설정의 출처 안내 링크는 모두 허용됨', () {
    final links = Credits.items.map((c) => c.url).whereType<String>().toList();
    expect(links, isNotEmpty);
    for (final u in links) {
      expect(isAllowedExternalLink(u), isTrue, reason: u);
    }
    expect(isAllowedExternalLink('https://bibletoppt.com.evil.example/'), isFalse);
  });
}
