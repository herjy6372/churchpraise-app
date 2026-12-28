import 'package:flutter/material.dart';
import '../l10n.dart';

/// 설정 → 앱 정보에 보여 주는 출처·제작 안내
class CreditItem {
  final IconData icon;
  final String title;
  final String source;
  final String? url; // null이면 링크 없이 글만 표시

  const CreditItem({
    required this.icon,
    required this.title,
    required this.source,
    this.url,
  });
}

class Credits {
  static List<CreditItem> get items => [
    CreditItem(
      icon: Icons.picture_as_pdf_outlined,
      title: tr('찬양 악보(PDF) 출처', 'Hymn scores (PDF)'),
      source: 'bibletoppt.com',
      url: 'https://bibletoppt.com/hymn/sheet-music',
    ),
    CreditItem(
      icon: Icons.play_circle_outline,
      title: tr('찬양 음원', 'Hymn recordings'),
      source: tr('Beecompany(비컴퍼니) YouTube', 'Beecompany YouTube'),
      url: 'https://www.youtube.com/@BeecompanyCCM',
    ),
    CreditItem(
      icon: Icons.menu_book_outlined,
      title: tr('성경·교독문 출처', 'Korean Bible and responsive readings'),
      source: tr('bibletoppt.com (텍스트만)', 'bibletoppt.com (text only)'),
      url: 'https://bibletoppt.com/hymn/sheet-music',
    ),
    CreditItem(
      icon: Icons.translate,
      title: tr('영어 성경 WEB·ASV', 'English Bible WEB, ASV'),
      source: tr('eBible.org (퍼블릭 도메인)', 'eBible.org (public domain)'),
    ),
    CreditItem(
      icon: Icons.code,
      title: tr('기타 기능 제작', 'App development'),
      source: tr('개발자(Terablack)', 'Developer (Terablack)'),
    ),
  ];
}
