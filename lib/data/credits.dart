import 'package:flutter/material.dart';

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
  static const List<CreditItem> items = [
    CreditItem(
      icon: Icons.picture_as_pdf_outlined,
      title: '찬양 악보(PDF) 출처',
      source: 'bibletoppt.com',
      url: 'https://bibletoppt.com/hymn/sheet-music',
    ),
    CreditItem(
      icon: Icons.play_circle_outline,
      title: '찬양 음원',
      source: 'Beecompany(비컴퍼니) YouTube',
      url: 'https://www.youtube.com/@BeecompanyCCM',
    ),
    CreditItem(
      icon: Icons.menu_book_outlined,
      title: '성경·교독문 출처',
      source: 'bibletoppt.com (텍스트만)',
      url: 'https://bibletoppt.com/hymn/sheet-music',
    ),
    CreditItem(
      icon: Icons.translate,
      title: '영어 성경 WEB·ASV',
      source: 'eBible.org (퍼블릭 도메인)',
    ),
    CreditItem(
      icon: Icons.code,
      title: '기타 기능 제작',
      source: '개발자(Terablack)',
    ),
  ];
}
