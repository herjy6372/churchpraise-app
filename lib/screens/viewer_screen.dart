import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';
import '../services/favorites_service.dart';
import '../utils/safe_link.dart';
import '../l10n.dart';

// ── Drawing models ────────────────────────────────────────────

enum DrawTool { none, pen, highlighter, eraser }

class _Pt {
  final double x, y;
  const _Pt(this.x, this.y);
  Map<String, dynamic> toJson() => {'x': x, 'y': y};
  static _Pt fromJson(Map<dynamic, dynamic> j) =>
      _Pt((j['x'] as num).toDouble(), (j['y'] as num).toDouble());
}

class _Stroke {
  final List<_Pt> pts;
  final int clr;
  final double w;
  final bool erase;
  final bool highlight;
  const _Stroke({required this.pts, required this.clr, required this.w, this.erase = false, this.highlight = false});
  Color get color => Color(clr);
  Map<String, dynamic> toJson() => {
    'pts': pts.map((p) => p.toJson()).toList(),
    'c': clr,
    'w': w,
    'e': erase,
    if (highlight) 'h': true,
  };
  static _Stroke fromJson(Map<dynamic, dynamic> j) => _Stroke(
    pts: (j['pts'] as List).map((p) => _Pt.fromJson(p as Map)).toList(),
    clr: j['c'] as int,
    w: (j['w'] as num).toDouble(),
    erase: j['e'] == true,
    highlight: j['h'] == true,
  );
}

// ── Annotation persistence ────────────────────────────────────

const _kAnnoPrefix = 'anno_v1_';

Future<List<_Stroke>> _loadAnno(String songId) async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString('$_kAnnoPrefix$songId');
  if (raw == null) return [];
  try {
    return (jsonDecode(raw) as List).map((s) => _Stroke.fromJson(s as Map)).toList();
  } catch (_) {
    return [];
  }
}

Future<void> _saveAnno(String songId, List<_Stroke> strokes) async {
  // 기다리는 동안 목록이 바뀌어도(다른 곡으로 넘김 등) 부른 순간의 필기를 저장한다
  final json = strokes.isEmpty
      ? null
      : jsonEncode(strokes.map((s) => s.toJson()).toList());
  final prefs = await SharedPreferences.getInstance();
  if (json == null) {
    await prefs.remove('$_kAnnoPrefix$songId');
  } else {
    await prefs.setString('$_kAnnoPrefix$songId', json);
  }
}

// ── Annotation painter ────────────────────────────────────────

class _AnnoPainter extends CustomPainter {
  final List<_Stroke> strokes;
  final _Stroke? current;
  const _AnnoPainter(this.strokes, this.current);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final s in [...strokes, ?current]) {
      _draw(canvas, s);
    }
    canvas.restore();
  }

  void _draw(Canvas canvas, _Stroke s) {
    if (s.pts.isEmpty) return;
    final paint = Paint()
      ..strokeWidth = s.w
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke;

    if (s.erase) {
      paint
        ..blendMode = BlendMode.clear
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    } else if (s.highlight) {
      paint
        ..color = s.color   // alpha already baked in
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.bevel
        ..isAntiAlias = false;
    } else {
      paint
        ..color = s.color
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    }

    if (s.pts.length == 1) {
      canvas.drawCircle(
        Offset(s.pts.first.x, s.pts.first.y),
        s.w / 2,
        paint..style = PaintingStyle.fill,
      );
      return;
    }
    final path = Path()..moveTo(s.pts.first.x, s.pts.first.y);
    for (final pt in s.pts.skip(1)) {
      path.lineTo(pt.x, pt.y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_AnnoPainter old) => true;
}

// ── ViewerScreen ──────────────────────────────────────────────

class ViewerScreen extends StatefulWidget {
  final Song initialSong;
  final List<Song> songList;

  const ViewerScreen({
    super.key,
    required this.initialSong,
    required this.songList,
  });

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  // Navigation
  late Song _song;
  late int _idx;

  // PDF
  List<Uint8List> _pages = [];
  double _pageW = 0;
  double _totalH = 0;
  bool _loading = true;
  String? _noFileMsg;
  // 악보를 불러오는 중에 다른 곡으로 넘기거나 화면을 닫으면, 이전 불러오기 결과는 버린다
  int _loadGen = 0;

  // Drawing
  DrawTool _tool = DrawTool.none;
  final List<_Stroke> _strokes = [];
  final List<_Stroke> _redoStack = [];
  _Stroke? _current;
  Color _penColor = Colors.red;
  double _penWidth = 4.0;
  Color _hlColor = Colors.yellow;
  double _hlWidth = 20.0;
  double _eraserWidth = 28.0;
  bool _unsaved = false;

  // UI
  final _txCtrl = TransformationController();
  bool _showUI = true;
  bool _toolbarAtBottom = false;

  @override
  void initState() {
    super.initState();
    _song = widget.initialSong;
    _idx = widget.songList.indexOf(_song);
    _loadPdf();
    _loadToolbarPref();
  }

  Future<void> _loadToolbarPref() async {
    final prefs = await SharedPreferences.getInstance();
    final pos = prefs.getString('viewer_toolbar_position') ?? 'top';
    if (mounted) setState(() => _toolbarAtBottom = pos == 'bottom');
  }

  Future<void> _toggleToolbarPosition() async {
    final prefs = await SharedPreferences.getInstance();
    final newVal = !_toolbarAtBottom;
    await prefs.setString('viewer_toolbar_position', newVal ? 'bottom' : 'top');
    if (mounted) setState(() => _toolbarAtBottom = newVal);
  }

  @override
  void dispose() {
    if (_unsaved) _saveAnno(_song.id, _strokes);
    _txCtrl.dispose();
    super.dispose();
  }

  // ── PDF / Image loading ───────────────────────────────────

  Future<void> _loadPdf() async {
    final gen = ++_loadGen;
    bool stale() => !mounted || gen != _loadGen;
    setState(() { _loading = true; _noFileMsg = null; _pages = []; });

    bool exists = true;
    if (_song.isLocalFile) {
      exists = await File(_song.assetPath).exists();
    } else {
      try {
        await rootBundle.load(_song.assetPath);
      } catch (_) {
        exists = false;
      }
    }

    if (stale()) return;
    if (!exists) {
      final saved = await _loadAnno(_song.id);
      if (stale()) return;
      setState(() {
        _strokes..clear()..addAll(saved);
        _loading = false;
        _noFileMsg = _song.isLocalFile ? tr('악보 파일을 찾을 수 없습니다', 'Score file not found') : tr('악보 파일 준비 중', 'Score coming soon');
      });
      return;
    }

    try {
      final pages = <Uint8List>[];
      double pw = 0, th = 0;

      if (_song.isLocalFile && !_song.isPdf) {
        final bytes = await File(_song.assetPath).readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        pw = frame.image.width.toDouble();
        th = frame.image.height.toDouble();
        frame.image.dispose();
        pages.add(bytes);
      } else {
        final doc = _song.isLocalFile
            ? await PdfDocument.openFile(_song.assetPath)
            : await PdfDocument.openAsset(_song.assetPath);
        // 기본 찬송가 악보는 원본 그림 해상도가 페이지 크기의 약 1.4배라 2배로 그려도 충분하다
        // (3배는 메모리만 2.25배 더 씀). 직접 올린 PDF는 선명한 벡터일 수 있어 3배 유지.
        final renderScale = _song.isLocalFile ? 3.0 : 2.0;
        try {
          for (int i = 1; i <= doc.pagesCount; i++) {
            if (stale()) return;
            final page = await doc.getPage(i);
            try {
              final render = await page.render(
                width: page.width * renderScale,
                height: page.height * renderScale,
                format: PdfPageImageFormat.png,
                backgroundColor: '#ffffff',
              );
              if (render == null) throw StateError('render failed');
              pages.add(render.bytes);
              pw = (render.width ?? 0).toDouble();
              th += (render.height ?? 0).toDouble();
            } finally {
              await page.close();
            }
          }
        } finally {
          await doc.close();
        }
      }

      if (stale()) return;
      final saved = await _loadAnno(_song.id);
      if (stale()) return;
      setState(() {
        _pages = pages;
        _pageW = pw;
        _totalH = th;
        _strokes..clear()..addAll(saved);
        _loading = false;
        _unsaved = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageW > 0) {
          final scale = MediaQuery.of(context).size.width / _pageW;
          _txCtrl.value = Matrix4.diagonal3Values(scale, scale, 1.0);
        }
      });
    } catch (e) {
      if (stale()) return;
      setState(() { _loading = false; _noFileMsg = tr('로드 오류', 'Could not load the score'); });
    }
  }

  // ── Drawing ───────────────────────────────────────────────

  void _onPointerDown(PointerDownEvent e) {
    if (_tool == DrawTool.none) return;
    final isHL = _tool == DrawTool.highlighter;
    final isErase = _tool == DrawTool.eraser;
    setState(() {
      _current = _Stroke(
        pts: [_Pt(e.localPosition.dx, e.localPosition.dy)],
        clr: isErase
            ? Colors.white.toARGB32()
            : isHL
                ? _hlColor.withValues(alpha: 0.45).toARGB32()
                : _penColor.toARGB32(),
        w: isErase ? _eraserWidth : isHL ? _hlWidth : _penWidth,
        erase: isErase,
        highlight: isHL,
      );
      _redoStack.clear();
    });
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (_current == null) return;
    // 진행 중인 획에 점을 직접 추가한다. 획을 매번 새로 만들면
    // (1) 이동마다 점 목록 전체를 복사하고(O(n²)), (2) 생성자에 넘기지 않은
    // 필드(예: highlight)가 기본값으로 바뀌어 버린다.
    // 이 목록은 _onPointerDown에서 만든 growable 리스트이고 _onPointerUp 전까지
    // 다른 곳에서 참조하지 않으며, _AnnoPainter.shouldRepaint는 항상 true다.
    setState(() {
      _current!.pts.add(_Pt(e.localPosition.dx, e.localPosition.dy));
    });
  }

  void _onPointerUp(PointerUpEvent e) {
    if (_current == null) return;
    setState(() {
      _strokes.add(_current!);
      _current = null;
      _unsaved = true;
    });
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() { _redoStack.add(_strokes.removeLast()); _unsaved = true; });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    setState(() { _strokes.add(_redoStack.removeLast()); _unsaved = true; });
  }

  void _clearAll() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tr('전체 지우기', 'Clear all')),
        content: Text(tr('모든 필기를 삭제하시겠습니까?', 'Delete all your notes on this score?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('취소', 'Cancel'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() { _strokes.clear(); _redoStack.clear(); _unsaved = true; });
            },
            child: Text(tr('삭제', 'Delete')),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _unsaved = false);
    await _saveAnno(_song.id, _strokes);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('저장됐습니다', 'Saved')),
          duration: Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── Navigation ─────────────────────────────────────────────

  void _navigate(int delta) async {
    final newIdx = _idx + delta;
    if (newIdx < 0 || newIdx >= widget.songList.length) return;
    final saving = _unsaved ? _saveAnno(_song.id, _strokes) : null;
    // 곡을 바꾸는 순간 이전 곡의 필기를 비운다. 새 악보를 불러오는 중에 또 넘기거나
    // 화면을 닫아도 이전 곡의 필기가 새 곡에 저장되지 않게 하기 위해서다.
    setState(() {
      _idx = newIdx;
      _song = widget.songList[newIdx];
      _tool = DrawTool.none;
      _strokes.clear();
      _redoStack.clear();
      _current = null;
      _unsaved = false;
      _loading = true;
    });
    await saving;
    if (mounted) _loadPdf();
  }

  // ── Build ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    final toolbar = _showUI ? _buildTopBar() : const SizedBox.shrink();

    final viewer = Expanded(
      child: GestureDetector(
        onTap: _tool == DrawTool.none
            ? () => setState(() => _showUI = !_showUI)
            : null,
        child: _buildViewer(),
      ),
    );

    final drawBar = _tool != DrawTool.none ? _buildDrawToolbar() : const SizedBox.shrink();

    final List<Widget> columnChildren = _toolbarAtBottom
        ? [viewer, drawBar, toolbar]
        : [toolbar, viewer, drawBar];

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
          if (_unsaved) _saveAnno(_song.id, _strokes);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: columnChildren),
      ),
    );
  }

  Widget _buildViewer() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_noFileMsg != null && _pages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.music_note, color: Color(0xFFCCCCCC), size: 80),
            const SizedBox(height: 16),
            Text(_noFileMsg!,
                style: const TextStyle(color: Color(0xFFAAAAAA), fontSize: 16)),
            if (_song.youtubeUrl != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.play_circle_outline, color: Colors.white),
                label: Text(tr('YouTube로 보기', 'Watch on YouTube'),
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => openExternalLink(_song.youtubeUrl),
              ),
            ],
          ],
        ),
      );
    }

    final screenH = MediaQuery.of(context).size.height;
    final scaledH = _totalH * (MediaQuery.of(context).size.width / _pageW);
    final verticalMargin = (scaledH > screenH) ? scaledH : screenH;

    return InteractiveViewer(
      panEnabled: _tool == DrawTool.none,
      scaleEnabled: _tool == DrawTool.none,
      constrained: false,
      boundaryMargin: EdgeInsets.symmetric(horizontal: 80, vertical: verticalMargin),
      minScale: 0.3,
      maxScale: 5.0,
      transformationController: _txCtrl,
      child: Stack(
        children: [
          Column(
            children: _pages
                .map((bytes) => Image.memory(bytes, fit: BoxFit.contain))
                .toList(),
          ),
          Positioned(
            top: 0, left: 0,
            child: Listener(
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUp,
              behavior: _tool != DrawTool.none
                  ? HitTestBehavior.opaque
                  : HitTestBehavior.translucent,
              child: CustomPaint(
                painter: _AnnoPainter(_strokes, _current),
                size: Size(_pageW, _totalH),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final cs = Theme.of(context).colorScheme;
    final iconColor = cs.onSurface;
    // 휴대폰 폭에서는 버튼을 조금 좁히고 곡 순서를 제목 줄에 붙여 화면을 넘지 않게 한다
    final narrow = _isNarrow;
    final position = '${_idx + 1}/${widget.songList.length}';
    final bar = Material(
      color: cs.surface,
      elevation: 2,
      child: SafeArea(
        bottom: _toolbarAtBottom,
        top: !_toolbarAtBottom,
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: iconColor),
              onPressed: () async {
                if (_unsaved) await _save();
                if (mounted) {
                  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
                  Navigator.pop(context);
                }
              },
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _song.shortLabel,
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    narrow ? '$position ${_song.title}' : _song.title,
                    style: TextStyle(color: iconColor.withValues(alpha: 0.55), fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            ValueListenableBuilder(
              valueListenable: FavoritesService.instance.favorites,
              builder: (context, favs, _) {
                final isFav = favs.containsKey(_song.id);
                return IconButton(
                  icon: Icon(
                    isFav ? Icons.star : Icons.star_border,
                    color: isFav ? Colors.amber : iconColor,
                  ),
                  onPressed: () => FavoritesService.instance.toggle(_song.id),
                );
              },
            ),
            if (_song.youtubeUrl != null)
              IconButton(
                icon: const Icon(Icons.play_circle_outline, color: Colors.red),
                tooltip: 'YouTube',
                onPressed: () => openExternalLink(_song.youtubeUrl),
              ),
            IconButton(
              icon: Icon(
                Icons.draw,
                color: _tool != DrawTool.none ? cs.primary : iconColor,
              ),
              tooltip: tr('필기 모드', 'Drawing mode'),
              onPressed: () => setState(() {
                _tool = _tool == DrawTool.none ? DrawTool.pen : DrawTool.none;
                if (_tool != DrawTool.none) _showUI = true;
              }),
            ),
            // 필기 중에는 아래 필기 도구 줄에 저장 버튼이 있다
            if (_unsaved && _tool == DrawTool.none)
              IconButton(
                icon: Icon(Icons.save, color: Colors.green.shade600),
                tooltip: tr('저장', 'Save'),
                onPressed: _save,
              ),
            IconButton(
              icon: Icon(Icons.chevron_left, color: _idx > 0 ? iconColor : iconColor.withValues(alpha: 0.3)),
              onPressed: _idx > 0 ? () => _navigate(-1) : null,
            ),
            if (!narrow)
              Text(
                position,
                style: TextStyle(color: iconColor.withValues(alpha: 0.6), fontSize: 12),
              ),
            IconButton(
              icon: Icon(Icons.chevron_right,
                  color: _idx < widget.songList.length - 1 ? iconColor : iconColor.withValues(alpha: 0.3)),
              onPressed: _idx < widget.songList.length - 1 ? () => _navigate(1) : null,
            ),
            IconButton(
              icon: Icon(
                _toolbarAtBottom ? Icons.vertical_align_top : Icons.vertical_align_bottom,
                color: iconColor.withValues(alpha: 0.6),
                size: 20,
              ),
              tooltip: _toolbarAtBottom ? tr('툴바 위로', 'Move toolbar up') : tr('툴바 아래로', 'Move toolbar down'),
              onPressed: _toggleToolbarPosition,
            ),
          ],
        ),
      ),
    );
    return _compactButtons(narrow, bar);
  }

  /// 도구 줄이 한 줄에 다 들어가지 않는 폭 (휴대폰 세로)
  bool get _isNarrow => MediaQuery.sizeOf(context).width < 540;

  Widget _compactButtons(bool narrow, Widget child) {
    if (!narrow) return child;
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(40, 48),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      child: child,
    );
  }

  Widget _buildDrawToolbar() {
    final isPen = _tool == DrawTool.pen;
    final isHL = _tool == DrawTool.highlighter;
    final isErase = _tool == DrawTool.eraser;
    final double curW = isPen ? _penWidth : isHL ? _hlWidth : _eraserWidth;
    final double minW = isPen ? 1 : isHL ? 5 : 10;
    final double maxW = isPen ? 30 : isHL ? 50 : 80;
    final narrow = _isNarrow;
    final colorButtons = [
      if (isPen)
        for (final c in [Colors.red, Colors.blue, const Color(0xFF111111), Colors.deepOrange, Colors.purple])
          _colorBtn(c),
      if (isHL)
        for (final c in [Colors.yellow, Colors.cyanAccent, Colors.lightGreenAccent, Colors.pinkAccent, Colors.orangeAccent])
          _hlColorBtn(c),
    ];

    final bar = Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.88),
        border: const Border(top: BorderSide(color: Colors.white12)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ─ 툴 + 색상 + 액션 ─
            Row(
              children: [
                _toolBtn(Icons.draw, DrawTool.pen, tr('펜', 'Pen')),
                _toolBtn(Icons.highlight, DrawTool.highlighter, tr('형광펜', 'Highlighter')),
                _toolBtn(Icons.auto_fix_normal, DrawTool.eraser, tr('지우개', 'Eraser')),
                if (!narrow) ...[
                  const SizedBox(width: 4),
                  const SizedBox(height: 32, child: VerticalDivider(color: Colors.white24, width: 1)),
                  const SizedBox(width: 4),
                  ...colorButtons,
                ],
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.undo, color: _strokes.isNotEmpty ? Colors.white : Colors.white24),
                  onPressed: _strokes.isNotEmpty ? _undo : null,
                  iconSize: 22,
                ),
                IconButton(
                  icon: Icon(Icons.redo, color: _redoStack.isNotEmpty ? Colors.white : Colors.white24),
                  onPressed: _redoStack.isNotEmpty ? _redo : null,
                  iconSize: 22,
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline, color: _strokes.isNotEmpty ? Colors.redAccent : Colors.white24),
                  onPressed: _strokes.isNotEmpty ? _clearAll : null,
                  iconSize: 22,
                ),
                IconButton(
                  icon: Icon(Icons.save, color: _unsaved ? Colors.lightGreenAccent : Colors.white38),
                  onPressed: _unsaved ? _save : null,
                  iconSize: 22,
                ),
              ],
            ),
            // ─ 휴대폰 폭에서는 색상을 둘째 줄에 (지우개일 때도 높이를 유지해 악보가 움직이지 않게) ─
            if (narrow)
              SizedBox(
                height: 36,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: colorButtons,
                ),
              ),
            // ─ 크기 슬라이더 ─
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Text(
                    isErase ? tr('지우개 ', 'Eraser ') : (isHL ? tr('형광펜 ', 'Highlighter ') : tr('굵기 ', 'Size ')),
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  Text(
                    '${curW.round()}px',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: Colors.white70,
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Colors.white,
                        overlayColor: Colors.white24,
                        trackHeight: 2,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                      ),
                      child: Slider(
                        value: curW,
                        min: minW,
                        max: maxW,
                        onChanged: (v) => setState(() {
                          if (isPen) { _penWidth = v; }
                          else if (isHL) { _hlWidth = v; }
                          else { _eraserWidth = v; }
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return _compactButtons(narrow, bar);
  }

  Widget _toolBtn(IconData icon, DrawTool t, String label) {
    final active = _tool == t;
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: () => setState(() => _tool = t),
        child: Container(
          width: 42, height: 42,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: active ? Colors.white.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? Colors.white54 : Colors.white12,
            ),
          ),
          child: Icon(icon, color: active ? Colors.yellow : Colors.white70, size: 22),
        ),
      ),
    );
  }

  Widget _colorBtn(Color c) {
    final selected = _penColor.toARGB32() == c.toARGB32() && _tool == DrawTool.pen;
    return GestureDetector(
      onTap: () => setState(() { _penColor = c; _tool = DrawTool.pen; }),
      child: Container(
        width: 26, height: 26,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.white30,
            width: selected ? 2.5 : 1,
          ),
        ),
      ),
    );
  }

  Widget _hlColorBtn(Color c) {
    final selected = _hlColor.toARGB32() == c.toARGB32() && _tool == DrawTool.highlighter;
    return GestureDetector(
      onTap: () => setState(() { _hlColor = c; _tool = DrawTool.highlighter; }),
      child: Container(
        width: 26, height: 26,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.65),
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.white30,
            width: selected ? 2.5 : 1,
          ),
        ),
      ),
    );
  }
}
