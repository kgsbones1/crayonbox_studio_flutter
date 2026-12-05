import 'package:material_ui/material_ui.dart';

enum Utensil {
  pencil('Pencil', 8.0, 0.88),
  pen('Marker Pen', 14.0, 1.0),
  dashedPen('Dashed Line', 10.0, 1.0),
  rainbow('Rainbow Brush', 22.0, 0.95),
  charcoal('Charcoal', 24.0, 0.42),
  crayon('Crayon', 26.0, 0.72),
  highlighter('Highlighter', 30.0, 0.34),
  posterPaint('Poster Paint', 26.0, 1.0),
  watercolor('Watercolor', 36.0, 0.25),
  sprayPaint('Spray Paint', 44.0, 0.85),
  splatter('Splatter', 32.0, 0.90),
  glitter('Glitter Paint', 24.0, 0.95),
  roller('Paint Roller', 68.0, 1.0),
  bucket('Bucket Fill', 1.0, 1.0),
  stamp('Stamps', 72.0, 1.0),
  eraser('Eraser', 36.0, 1.0);

  final String label;
  final double defaultWidth;
  final double defaultAlpha;
  const Utensil(this.label, this.defaultWidth, this.defaultAlpha);
}

enum PaletteBank {
  brights('Brights'),
  pastels('Pastels'),
  nature('Nature');

  final String label;
  const PaletteBank(this.label);
}

enum StickerType {
  star('★', 'Star'),
  heart('♥', 'Heart'),
  rocket('🚀', 'Rocket'),
  dino('🦕', 'Dino'),
  rainbow('🌈', 'Rainbow'),
  smile('😊', 'Smile'),
  sun('☀️', 'Sun'),
  sparkle('✨', 'Sparkle');

  final String symbol;
  final String label;
  const StickerType(this.symbol, this.label);
}

enum ColoringTemplate {
  none('Blank Paper'),
  princess('Princess & Castle'),
  animals('Forest Friends'),
  nature('Meadow & Woods'),
  fairies('Garden Fairy');

  final String label;
  const ColoringTemplate(this.label);
}

class DrawStroke {
  final List<Offset> points;
  final Color color;
  final double width;
  final Utensil utensil;

  const DrawStroke({
    required this.points,
    required this.color,
    required this.width,
    required this.utensil,
  });
}

class StickerPlacement {
  final Offset position;
  final double size;
  final StickerType sticker;
  final Color tint;

  const StickerPlacement({
    required this.position,
    required this.size,
    required this.sticker,
    required this.tint,
  });
}
