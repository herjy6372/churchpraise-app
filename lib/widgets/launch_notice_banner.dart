import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n.dart';

/// 정식 출시 안내. 닫으면 다시 보이지 않는다.
class LaunchNoticeBanner extends StatefulWidget {
  const LaunchNoticeBanner({super.key});

  static const prefKey = 'launch_notice_dismissed_v1';

  @override
  State<LaunchNoticeBanner> createState() => _LaunchNoticeBannerState();
}

class _LaunchNoticeBannerState extends State<LaunchNoticeBanner> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted && prefs.getBool(LaunchNoticeBanner.prefKey) != true) {
        setState(() => _visible = true);
      }
    });
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(LaunchNoticeBanner.prefKey, true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
        child: Row(
          children: [
            Icon(Icons.celebration, color: cs.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tr('성경&찬양이 Google Play에 정식 출시되었습니다.\n함께해 주셔서 감사합니다!', 'Bible & Praise is now on Google Play.\nThank you for being with us!'),
                style: TextStyle(
                  color: cs.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.close, color: cs.onPrimaryContainer),
              tooltip: tr('닫기', 'Close'),
              onPressed: _dismiss,
            ),
          ],
        ),
      ),
    );
  }
}
