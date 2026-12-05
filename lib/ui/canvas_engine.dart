import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import '../models/art_models.dart';

const List<Color> kBrightColors = [
  Color(0xFF111111),
  Color(0xFFE53935),
  Color(0xFFFB8C00),
  Color(0xFFFDD835),
  Color(0xFF43A047),
  Color(0xFF00ACC1),
  Color(0xFF1E88E5),
  Color(0xFF8E24AA),
  Color(0xFFD81B60),
];

const List<Color> kPastelColors = [
  Color(0xFFFFCDD2),
  Color(0xFFFFE0B2),
  Color(0xFFFFF9C4),
  Color(0xFFC8E6C9),
  Color(0xFFB2EBF2),
  Color(0xFFBBDEFB),
  Color(0xFFE1BEE7),
  Color(0xFFF8BBD0),
  Color(0xFFECEFF1),
];

const List<Color> kNatureColors = [
  Color(0xFF2E7D32),
  Color(0xFF66BB6A),
  Color(0xFF8D6E63),
  Color(0xFF5D4037),
  Color(0xFF0288D1),
  Color(0xFF4DD0E1),
  Color(0xFFFBC02D),
  Color(0xFF795548),
  Color(0xFF37474F),
];

List<Color> paletteForBank(PaletteBank bank) {
  switch (bank) {
    case PaletteBank.brights:
      return kBrightColors;
    case PaletteBank.pastels:
      return kPastelColors;
    case PaletteBank.nature:
      return kNatureColors;
  }
}

class CanvasController extends ChangeNotifier {
  final List<DrawStroke> _strokes = [];
  final List<DrawStroke> _redoStrokes = [];
  final List<StickerPlacement> _stickers = [];
  final List<StickerPlacement> _redoStickers = [];
  DrawStroke? _activeStroke;
  ui.Image? _importedBackground;

  List<DrawStroke> get strokes => List.unmodifiable(_strokes);
  List<StickerPlacement> get stickers => List.unmodifiable(_stickers);
  DrawStroke? get activeStroke => _activeStroke;
  ui.Image? get importedBackground => _importedBackground;

  void startStroke(Offset point, Color color, double width, Utensil utensil) {
    _redoStrokes.clear();
    _redoStickers.clear();
    _activeStroke = DrawStroke(
      points: [point],
      color: color,
      width: width,
      utensil: utensil,
    );
    notifyListeners();
  }

  void appendPoint(Offset point) {
    final current = _activeStroke;
    if (current == null) return;
    current.points.add(point);
    notifyListeners();
  }

  void endStroke() {
    if (_activeStroke != null) {
      _strokes.add(_activeStroke!);
      _activeStroke = null;
      notifyListeners();
    }
  }

  void addSticker(StickerPlacement placement) {
    _redoStickers.clear();
    _stickers.add(placement);
    notifyListeners();
  }

  void setImportedBackground(ui.Image? image) {
    _importedBackground = image;
    _strokes.clear();
    _redoStrokes.clear();
    _stickers.clear();
    _redoStickers.clear();
    notifyListeners();
  }

  void undo() {
    if (_activeStroke != null) {
      _activeStroke = null;
      notifyListeners();
      return;
    }
    if (_strokes.isNotEmpty) {
      _redoStrokes.add(_strokes.removeLast());
      notifyListeners();
    } else if (_stickers.isNotEmpty) {
      _redoStickers.add(_stickers.removeLast());
      notifyListeners();
    }
  }

  void redo() {
    if (_redoStrokes.isNotEmpty) {
      _strokes.add(_redoStrokes.removeLast());
      notifyListeners();
    } else if (_redoStickers.isNotEmpty) {
      _stickers.add(_redoStickers.removeLast());
      notifyListeners();
    }
  }

  void clear() {
    _activeStroke = null;
    _strokes.clear();
    _redoStrokes.clear();
    _stickers.clear();
    _redoStickers.clear();
    _importedBackground = null;
    notifyListeners();
  }
}

class StudioCanvasPainter extends CustomPainter {
  final CanvasController controller;
  final ColoringTemplate template;

  StudioCanvasPainter({
    required this.controller,
    required this.template,
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    // Paper base
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFDF9),
    );

    // Imported photo/artwork if loaded
    final bg = controller.importedBackground;
    if (bg != null) {
      final src = Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble());
      final dst = Offset.zero & size;
      canvas.drawImageRect(bg, src, dst, Paint());
    }

    // Committed and active strokes
    for (final stroke in controller.strokes) {
      _paintStroke(canvas, stroke);
    }
    if (controller.activeStroke != null) {
      _paintStroke(canvas, controller.activeStroke!);
    }

    // Stickers
    for (final sticker in controller.stickers) {
      final painter = TextPainter(
        text: TextSpan(
          text: sticker.sticker.symbol,
          style: TextStyle(
            fontSize: sticker.size,
            color: sticker.tint,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          sticker.position.dx - painter.width / 2,
          sticker.position.dy - painter.height / 2,
        ),
      );
    }

    // Coloring book outlines
    _paintTemplate(canvas, size, template);
  }

  void _paintStroke(Canvas canvas, DrawStroke stroke) {
    if (stroke.points.isEmpty) return;

    if (stroke.utensil == Utensil.eraser) {
      final paint = Paint()
        ..color = const Color(0xFFFFFDF9)
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      _drawPolyline(canvas, stroke.points, paint);
      return;
    }

    if (stroke.utensil == Utensil.rainbow) {
      for (int i = 0; i < stroke.points.length - 1; i++) {
        final hue = ((i * 8.0) % 360.0);
        final paint = Paint()
          ..color = HSVColor.fromAHSV(stroke.utensil.defaultAlpha, hue, 0.9, 1.0).toColor()
          ..strokeWidth = stroke.width
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        canvas.drawLine(stroke.points[i], stroke.points[i + 1], paint);
      }
      return;
    }

    if (stroke.utensil == Utensil.dashedPen) {
      final paint = Paint()
        ..color = stroke.color.withValues(alpha: stroke.utensil.defaultAlpha)
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      for (int i = 0; i < stroke.points.length - 1; i += 2) {
        canvas.drawLine(stroke.points[i], stroke.points[i + 1], paint);
      }
      return;
    }

    if (stroke.utensil == Utensil.sprayPaint || stroke.utensil == Utensil.splatter) {
      final rng = Random(stroke.points.first.dx.toInt() + stroke.points.length);
      final dotRadius = stroke.utensil == Utensil.splatter ? 4.5 : 2.0;
      final dotsPerStep = stroke.utensil == Utensil.splatter ? 10 : 18;
      final paint = Paint()
        ..color = stroke.color.withValues(alpha: stroke.utensil.defaultAlpha);

      for (final pt in stroke.points) {
        for (int d = 0; d < dotsPerStep; d++) {
          final angle = rng.nextDouble() * pi * 2;
          final dist = rng.nextDouble() * (stroke.width * 0.6);
          canvas.drawCircle(
            Offset(pt.dx + cos(angle) * dist, pt.dy + sin(angle) * dist),
            dotRadius * (0.4 + rng.nextDouble() * 0.8),
            paint,
          );
        }
      }
      return;
    }

    if (stroke.utensil == Utensil.glitter) {
      final rng = Random(stroke.points.length * 13 + 7);
      final paint = Paint()
        ..color = stroke.color.withValues(alpha: stroke.utensil.defaultAlpha);
      for (final pt in stroke.points) {
        final offset = Offset(
          pt.dx + (rng.nextDouble() - 0.5) * stroke.width,
          pt.dy + (rng.nextDouble() - 0.5) * stroke.width,
        );
        canvas.drawCircle(offset, 2.5 + rng.nextDouble() * 3.0, paint);
      }
      return;
    }

    final paint = Paint()
      ..color = stroke.color.withValues(alpha: stroke.utensil.defaultAlpha)
      ..strokeWidth = stroke.width
      ..strokeCap = stroke.utensil == Utensil.roller ? StrokeCap.square : StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    _drawPolyline(canvas, stroke.points, paint);
  }

  void _drawPolyline(Canvas canvas, List<Offset> points, Paint paint) {
    if (points.length == 1) {
      canvas.drawCircle(points.first, paint.strokeWidth / 2, paint..style = PaintingStyle.fill);
      return;
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  void _paintTemplate(Canvas canvas, Size size, ColoringTemplate tpl) {
    if (tpl == ColoringTemplate.none) return;
    final linePaint = Paint()
      ..color = const Color(0xFF222222)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final cy = size.height / 2;

    switch (tpl) {
      case ColoringTemplate.princess:
        canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy + 40), width: 180, height: 140), linePaint);
        final roof = Path()
          ..moveTo(cx - 105, cy - 30)
          ..lineTo(cx, cy - 115)
          ..lineTo(cx + 105, cy - 30)
          ..close();
        canvas.drawPath(roof, linePaint);
        canvas.drawCircle(Offset(cx, cy + 75), 32, linePaint);
      case ColoringTemplate.animals:
        canvas.drawCircle(Offset(cx, cy), 68, linePaint);
        canvas.drawCircle(Offset(cx - 48, cy - 58), 24, linePaint);
        canvas.drawCircle(Offset(cx + 48, cy - 58), 24, linePaint);
        canvas.drawCircle(Offset(cx - 22, cy - 10), 6, linePaint);
        canvas.drawCircle(Offset(cx + 22, cy - 10), 6, linePaint);
      case ColoringTemplate.nature:
        canvas.drawCircle(Offset(size.width - 75, 85), 38, linePaint);
        canvas.drawLine(Offset(cx, cy + 110), Offset(cx, cy - 10), linePaint);
        canvas.drawCircle(Offset(cx, cy - 45), 62, linePaint);
      case ColoringTemplate.fairies:
        canvas.drawOval(Rect.fromCenter(center: Offset(cx - 65, cy - 20), width: 90, height: 55), linePaint);
        canvas.drawOval(Rect.fromCenter(center: Offset(cx + 65, cy - 20), width: 90, height: 55), linePaint);
        canvas.drawCircle(Offset(cx, cy - 55), 24, linePaint);
        canvas.drawLine(Offset(cx, cy - 31), Offset(cx, cy + 65), linePaint);
      case ColoringTemplate.none:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant StudioCanvasPainter oldDelegate) => true;
}

Future<bool> saveCanvasToGallery(GlobalKey boundaryKey) async {
  try {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return false;
    final image = await renderObject.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return false;
    await Gal.putImageBytes(byteData.buffer.asUint8List(), album: 'CrayonBoxStudio');
    return true;
  } catch (_) {
    return false;
  }
}

Future<ui.Image?> pickArtworkFromDevice() async {
  final picker = ImagePicker();
  final picked = await picker.pickImage(source: ImageSource.gallery);
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}
