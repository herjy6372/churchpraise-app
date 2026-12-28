import '../l10n.dart';

/// 태그 이름·값을 화면 언어로 보여 준다. 저장된 태그와 필터는 한국어 값을 그대로 쓴다.
String tagLabel(String value) => switch (value) {
      '박자' => tr(value, 'Time'),
      '조성' => tr(value, 'Key'),
      '리듬' => tr(value, 'Rhythm'),
      '주제' => tr(value, 'Theme'),
      '8비트' => tr(value, '8-beat'),
      '16비트' => tr(value, '16-beat'),
      '감사' => tr(value, 'Thanksgiving'),
      '은혜' => tr(value, 'Grace'),
      '성령' => tr(value, 'Holy Spirit'),
      '고난' => tr(value, 'Suffering'),
      '사랑' => tr(value, 'Love'),
      _ => value,
    };

class TagCategory {
  static const timeSignature = '박자';
  static const key           = '조성';
  static const rhythm        = '리듬';
  static const theme         = '주제';
  static const bpm           = 'BPM';

  static const all = [timeSignature, key, rhythm, theme, bpm];
}

class TagDefinitions {
  static const Map<String, List<String>> options = {
    TagCategory.timeSignature: ['4/4', '3/4', '6/8', '2/4'],
    TagCategory.key:           ['C', 'D♭', 'D', 'E♭', 'E', 'F', 'F#', 'G', 'A♭', 'A', 'B♭', 'B'],
    TagCategory.rhythm:        ['8비트', '16비트'],
    TagCategory.theme:         ['감사', '은혜', '성령', '고난', '사랑'],
    TagCategory.bpm:           ['80', '84', '88', '92', '96', '100'],
  };

  static List<String> optionsFor(String category) => options[category] ?? [];
}
