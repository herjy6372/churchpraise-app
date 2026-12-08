/// 저장된 목록을 항목별로 읽는다. 모두 읽었으면 true, 읽지 못한 것이 있으면 false.
/// [strict]이면 건너뛰지 않고 예외를 그대로 던진다.
bool readEntries<T>(
  bool strict,
  Iterable<T> Function() decode,
  void Function(T entry) read,
) {
  final Iterable<T> entries;
  try {
    entries = decode();
  } catch (_) {
    if (strict) rethrow;
    return false;
  }
  var ok = true;
  for (final e in entries) {
    try {
      read(e);
    } catch (_) {
      if (strict) rethrow;
      ok = false;
    }
  }
  return ok;
}
