import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const WaveTankApp());
}

class WaveTankApp extends StatelessWidget {
  const WaveTankApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Acoustic Wave Tank',
      theme: ThemeData.dark(useMaterial3: true),
      home: const WaveTankScreen(),
    );
  }
}

enum WaterPalette { ocean, lagoon, midnight, emerald }

class WaveTankScreen extends StatefulWidget {
  const WaveTankScreen({super.key});

  @override
  State<WaveTankScreen> createState() => _WaveTankScreenState();
}

class _WaveTankScreenState extends State<WaveTankScreen> {
  static const int _cols = 68;
  static const int _rows = 90;

  late List<List<double>> _current;
  late List<List<double>> _previous;

  double _damping = 0.975;
  bool _rainMode = false;
  WaterPalette _palette = WaterPalette.ocean;

  Timer? _loop;
  int _tick = 0;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _resetWater();
    _loop = Timer.periodic(const Duration(milliseconds: 22), (_) {
      if (!mounted) return;
      _stepWavePhysics();
    });
  }

  void _resetWater() {
    _current = List.generate(_rows, (_) => List.filled(_cols, 0.0));
    _previous = List.generate(_rows, (_) => List.filled(_cols, 0.0));
    setState(() {});
  }

  void _disturbAt(Offset localPos, Size boxSize, {double strength = 220.0}) {
    final gx = ((localPos.dx / boxSize.width) * _cols).floor();
    final gy = ((localPos.dy / boxSize.height) * _rows).floor();

    for (int dy = -2; dy <= 2; dy++) {
      for (int dx = -2; dx <= 2; dx++) {
        final nx = gx + dx;
        final ny = gy + dy;
        if (nx > 1 && nx < _cols - 2 && ny > 1 && ny < _rows - 2) {
          final dist = sqrt(dx * dx + dy * dy);
          if (dist <= 2.2) {
            _previous[ny][nx] = strength * (1.0 - dist / 2.5);
          }
        }
      }
    }
  }

  void _stepWavePhysics() {
    _tick++;

    if (_rainMode && _tick % 7 == 0) {
      final rx = 4 + _rng.nextInt(_cols - 8);
      final ry = 4 + _rng.nextInt(_rows - 8);
      _previous[ry][rx] = 190.0;
    }

    for (int y = 1; y < _rows - 1; y++) {
      for (int x = 1; x < _cols - 1; x++) {
        final neighbors =
            _previous[y - 1][x] +
            _previous[y + 1][x] +
            _previous[y][x - 1] +
            _previous[y][x + 1];
        double nextVal = (neighbors / 2.0) - _current[y][x];
        nextVal *= _damping;
        _current[y][x] = nextVal.clamp(-255.0, 255.0);
      }
    }

    // Swap buffers
    final temp = _previous;
    _previous = _current;
    _current = temp;

    setState(() {});
  }

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F18),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Acoustic Wave Tank',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _rainMode = !_rainMode);
            },
            icon: Icon(
              _rainMode ? Icons.water_drop : Icons.water_drop_outlined,
            ),
            tooltip: 'Toggle Rain',
          ),
          IconButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              _resetWater();
            },
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Calm Water',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final boxSize = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  return GestureDetector(
                    onTapDown: (d) {
                      HapticFeedback.selectionClick();
                      _disturbAt(d.localPosition, boxSize, strength: 250.0);
                    },
                    onPanUpdate: (d) {
                      _disturbAt(d.localPosition, boxSize, strength: 165.0);
                    },
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white12, width: 1.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: CustomPaint(
                          painter: _WaveTankPainter(
                            heights: _previous,
                            palette: _palette,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _paletteChip(
                    WaterPalette.ocean,
                    'Deep Ocean',
                    const Color(0xFF0284C7),
                  ),
                  _paletteChip(
                    WaterPalette.lagoon,
                    'Lagoon',
                    const Color(0xFF0D9488),
                  ),
                  _paletteChip(
                    WaterPalette.midnight,
                    'Midnight',
                    const Color(0xFF4F46E5),
                  ),
                  _paletteChip(
                    WaterPalette.emerald,
                    'Emerald',
                    const Color(0xFF059669),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Text(
                  'Wave Sustain:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Expanded(
                  child: Slider(
                    value: _damping,
                    min: 0.92,
                    max: 0.992,
                    onChanged: (v) => setState(() => _damping = v),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _paletteChip(WaterPalette p, String label, Color color) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: _palette == p,
        onSelected: (_) {
          HapticFeedback.selectionClick();
          setState(() => _palette = p);
        },
        avatar: CircleAvatar(backgroundColor: color, radius: 6),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _WaveTankPainter extends CustomPainter {
  final List<List<double>> heights;
  final WaterPalette palette;

  _WaveTankPainter({required this.heights, required this.palette});

  Color _baseColor() {
    switch (palette) {
      case WaterPalette.ocean:
        return const Color(0xFF072540);
      case WaterPalette.lagoon:
        return const Color(0xFF062E2B);
      case WaterPalette.midnight:
        return const Color(0xFF17153B);
      case WaterPalette.emerald:
        return const Color(0xFF062C1E);
    }
  }

  Color _crestColor() {
    switch (palette) {
      case WaterPalette.ocean:
        return const Color(0xFF7DD3FC);
      case WaterPalette.lagoon:
        return const Color(0xFF5EEAD4);
      case WaterPalette.midnight:
        return const Color(0xFFA5B4FC);
      case WaterPalette.emerald:
        return const Color(0xFF6EE7B7);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rows = heights.length;
    final cols = heights[0].length;
    final cw = size.width / cols;
    final ch = size.height / rows;

    final base = _baseColor();
    final crest = _crestColor();
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    final paint = Paint();
    for (int r = 1; r < rows - 1; r++) {
      for (int c = 1; c < cols - 1; c++) {
        final h = heights[r][c];
        if (h.abs() < 1.2) continue;

        final norm = (h / 140.0).clamp(-1.0, 1.0);
        if (norm > 0) {
          paint.color = Color.lerp(base, crest, norm)!;
        } else {
          paint.color = Color.lerp(base, Colors.black, -norm * 0.75)!;
        }

        canvas.drawRect(
          Rect.fromLTWH(c * cw, r * ch, cw + 0.5, ch + 0.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WaveTankPainter oldDelegate) => true;
}
