import 'package:url_launcher/url_launcher.dart';

/// 앱 밖으로 여는 링크는 https이고 정해진 도메인일 때만 연다.
/// (YouTube 찬양 영상, Play 스토어, 개인정보처리방침 페이지, 설정의 출처 안내)
const _allowedHosts = {
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'youtu.be',
  'play.google.com',
  'herjy6372.github.io',
  'bibletoppt.com',
  'www.bibletoppt.com',
};

/// 허용된 https 링크인지 확인
bool isAllowedExternalLink(String? url) {
  if (url == null) return false;
  final uri = Uri.tryParse(url.trim());
  return uri != null &&
      uri.scheme == 'https' &&
      _allowedHosts.contains(uri.host.toLowerCase());
}

/// 허용된 링크를 외부 앱(브라우저·YouTube)으로 연다. 열지 못하면 false (예외를 던지지 않음)
Future<bool> openExternalLink(String? url) async {
  if (!isAllowedExternalLink(url)) return false;
  try {
    return await launchUrl(Uri.parse(url!.trim()),
        mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
