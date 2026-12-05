import 'package:material_ui/material_ui.dart';
import 'models/art_models.dart';
import 'ui/canvas_engine.dart';

void main() {
  runApp(const CrayonBoxStudioApp());
}

class CrayonBoxStudioApp extends StatelessWidget {
  const CrayonBoxStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CrayonBox Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF43A047),
          surface: const Color(0xFFFAF9F6),
        ),
        useMaterial3: true,
      ),
      home: const StudioScreen(),
    );
  }
}

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  final CanvasController _controller = CanvasController();
  final GlobalKey _canvasBoundaryKey = GlobalKey();

  PaletteBank _selectedBank = PaletteBank.brights;
  Color _selectedColor = kBrightColors[1];
  Utensil _selectedUtensil = Utensil.pencil;
  StickerType _selectedSticker = StickerType.star;
  ColoringTemplate _template = ColoringTemplate.none;
  double _brushSize = Utensil.pencil.defaultWidth;
  bool _isSaving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final ok = await saveCanvasToGallery(_canvasBoundaryKey);
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Saved to CrayonBoxStudio photos!' : 'Could not save artwork',
        ),
      ),
    );
  }

  Future<void> _handleOpen() async {
    final img = await pickArtworkFromDevice();
    if (img == null || !mounted) return;
    setState(() {
      _template = ColoringTemplate.none;
      _controller.setImportedBackground(img);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Artwork loaded onto canvas!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = paletteForBank(_selectedBank);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: SafeArea(
        child: Column(
          children: [
            // Header with logo and gallery actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/crayonbox_logo.jpg',
                    width: 42,
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'CrayonBox Studio',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Open Artwork',
                    onPressed: _handleOpen,
                    icon: const Icon(Icons.folder_open),
                  ),
                  IconButton(
                    tooltip: 'Save Artwork',
                    onPressed: _handleSave,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_alt),
                  ),
                ],
              ),
            ),

            // Palette bank tabs + color swatches
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  for (final bank in PaletteBank.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(bank.label),
                        selected: _selectedBank == bank,
                        onSelected: (_) {
                          setState(() {
                            _selectedBank = bank;
                            _selectedColor = paletteForBank(bank)[1];
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: colors.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final color = colors[index];
                  final isSelected = _selectedColor == color;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = color),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.black : Colors.black26,
                          width: isSelected ? 3 : 1.5,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),

            // Main drawing / coloring canvas
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black26),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: RepaintBoundary(
                      key: _canvasBoundaryKey,
                      child: GestureDetector(
                        onPanStart: (details) {
                          if (_selectedUtensil == Utensil.stamp) {
                            _controller.addSticker(
                              StickerPlacement(
                                position: details.localPosition,
                                size: _brushSize,
                                sticker: _selectedSticker,
                                tint: _selectedColor,
                              ),
                            );
                          } else {
                            _controller.startStroke(
                              details.localPosition,
                              _selectedColor,
                              _brushSize,
                              _selectedUtensil,
                            );
                          }
                        },
                        onPanUpdate: (details) {
                          if (_selectedUtensil != Utensil.stamp) {
                            _controller.appendPoint(details.localPosition);
                          }
                        },
                        onPanEnd: (__) {
                          if (_selectedUtensil != Utensil.stamp) {
                            _controller.endStroke();
                          }
                        },
                        child: CustomPaint(
                          painter: StudioCanvasPainter(
                            controller: _controller,
                            template: _template,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Coloring book template selector + Undo / Redo / Clear
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButton<ColoringTemplate>(
                      isExpanded: true,
                      value: _template,
                      items: ColoringTemplate.values
                          .map(
                            (tpl) => DropdownMenuItem(
                              value: tpl,
                              child: Text(tpl.label, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _template = val);
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'Undo',
                    onPressed: _controller.undo,
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: 'Redo',
                    onPressed: _controller.redo,
                    icon: const Icon(Icons.redo),
                  ),
                  IconButton(
                    tooltip: 'Clear Canvas',
                    onPressed: _controller.clear,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),

            // Brush size slider
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Text('Size', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      min: 4,
                      max: 90,
                      value: _brushSize.clamp(4, 90),
                      onChanged: (v) => setState(() => _brushSize = v),
                    ),
                  ),
                  Text('${_brushSize.round()}'),
                ],
              ),
            ),

            // Utensils bar
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: Utensil.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final utensil = Utensil.values[index];
                  final selected = _selectedUtensil == utensil;
                  return ChoiceChip(
                    label: Text(utensil.label),
                    selected: selected,
                    onSelected: (_) => setState(() {
                      _selectedUtensil = utensil;
                      _brushSize = utensil.defaultWidth;
                    }),
                  );
                },
              ),
            ),

            // Sticker picker bar when Stamps utensil is selected
            if (_selectedUtensil == Utensil.stamp)
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  itemCount: StickerType.values.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final st = StickerType.values[index];
                    final selected = _selectedSticker == st;
                    return ChoiceChip(
                      label: Text('${st.symbol} ${st.label}'),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedSticker = st),
                    );
                  },
                ),
              ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

