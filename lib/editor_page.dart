
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class BrushStroke {
  final List<Offset> points;
  final double width;
  final bool erase;

  BrushStroke({
    required this.points,
    required this.width,
    required this.erase,
  });
}

class MotionEditorPage extends StatefulWidget {
  final String imagePath;

  const MotionEditorPage({
    super.key,
    required this.imagePath,
  });

  @override
  State<MotionEditorPage> createState() => _MotionEditorPageState();
}

class _MotionEditorPageState extends State<MotionEditorPage> {
  Size? imageSize;
  final List<BrushStroke> strokes = [];

  List<Offset> currentPoints = [];

  double brushSize = 28;
  bool eraser = false;
  bool loading = true;
  bool saving = false;

  static const cyan = Color(0xFF20D9E8);

  @override
  void initState() {
    super.initState();
    loadImage();
  }

  Future<void> loadImage() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();

      final size = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );

      frame.image.dispose();
      codec.dispose();

      if (!mounted) return;

      setState(() {
        imageSize = size;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  void undo() {
    if (strokes.isEmpty) return;

    setState(() {
      strokes.removeLast();
    });
  }

  Offset normalizePoint(Offset point, Size size) {
    return Offset(
      (point.dx / size.width).clamp(0.0, 1.0),
      (point.dy / size.height).clamp(0.0, 1.0),
    );
  }

  void startDrawing(Offset point, Size size) {
    setState(() {
      currentPoints = [normalizePoint(point, size)];
    });
  }

  void continueDrawing(Offset point, Size size) {
    setState(() {
      currentPoints.add(normalizePoint(point, size));
    });
  }

  void finishDrawing() {
    if (currentPoints.isEmpty) return;

    setState(() {
      strokes.add(
        BrushStroke(
          points: List.from(currentPoints),
          width: brushSize /
              (imageSize?.width ?? 1),
          erase: eraser,
        ),
      );

      currentPoints = [];
    });
  }

  Future<String?> saveMask() async {
    if (imageSize == null || strokes.isEmpty) {
      return null;
    }

    setState(() => saving = true);

    try {
      final recorder = ui.PictureRecorder();

      final canvas = Canvas(recorder);
      final width = imageSize!.width;
      final height = imageSize!.height;

      canvas.saveLayer(
        Rect.fromLTWH(0, 0, width, height),
        Paint(),
      );

      for (final stroke in strokes) {
        if (stroke.points.isEmpty) continue;

        final paint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke.width * width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..blendMode = stroke.erase
              ? BlendMode.clear
              : BlendMode.srcOver;

        if (stroke.points.length == 1) {
          canvas.drawCircle(
            Offset(
              stroke.points.first.dx * width,
              stroke.points.first.dy * height,
            ),
            stroke.width * width / 2,
            Paint()
              ..color = Colors.white
              ..blendMode = stroke.erase
                  ? BlendMode.clear
                  : BlendMode.srcOver,
          );
        } else {
          final path = Path()
            ..moveTo(
              stroke.points.first.dx * width,
              stroke.points.first.dy * height,
            );

          for (final point in stroke.points.skip(1)) {
            path.lineTo(
              point.dx * width,
              point.dy * height,
            );
          }

          canvas.drawPath(path, paint);
        }
      }

      canvas.restore();

      final picture = recorder.endRecording();

      final image = await picture.toImage(
        width.toInt(),
        height.toInt(),
      );

      final data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      image.dispose();
      picture.dispose();

      if (data == null) {
        throw Exception('Gagal membuat mask');
      }

      final Uint8List bytes = data.buffer.asUint8List();

      final maskFile = File(
        '${widget.imagePath}.mask.png',
      );

      await maskFile.writeAsBytes(
        bytes,
        flush: true,
      );

      return maskFile.path;
    } catch (e) {
      return null;
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<void> applyEditor() async {
    if (strokes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tandai area gambar terlebih dahulu.'),
        ),
      );
      return;
    }

    final path = await saveMask();

    if (!mounted) return;

    if (path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan area brush.'),
        ),
      );
      return;
    }

    Navigator.pop(context, path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101827),
      appBar: AppBar(
        title: const Text(
          'MOTION BRUSH',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF101827),
        actions: [
          IconButton(
            onPressed: strokes.isEmpty ? null : undo,
            tooltip: 'Undo',
            icon: const Icon(Icons.undo),
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: cyan,
              ),
            )
          : imageSize == null
              ? const Center(
                  child: Text('Gagal membuka gambar.'),
                )
              : Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Cat bagian gambar yang ingin digerakkan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                        ),
                      ),
                    ),

                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final scale = math.min(
                            constraints.maxWidth /
                                imageSize!.width,
                            constraints.maxHeight /
                                imageSize!.height,
                          );

                          final displayWidth =
                              imageSize!.width * scale;

                          final displayHeight =
                              imageSize!.height * scale;

                          final displaySize = Size(
                            displayWidth,
                            displayHeight,
                          );

                          return Center(
                            child: SizedBox(
                              width: displayWidth,
                              height: displayHeight,
                              child: GestureDetector(
                                onPanStart: (details) {
                                  startDrawing(
                                    details.localPosition,
                                    displaySize,
                                  );
                                },
                                onPanUpdate: (details) {
                                  continueDrawing(
                                    details.localPosition,
                                    displaySize,
                                  );
                                },
                                onPanEnd: (_) => finishDrawing(),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.file(
                                      File(widget.imagePath),
                                      fit: BoxFit.fill,
                                    ),
                                    CustomPaint(
                                      painter: MaskPainter(
                                        strokes: strokes,
                                        currentPoints:
                                            currentPoints,
                                        brushWidth:
                                            brushSize /
                                                imageSize!.width,
                                        eraser: eraser,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Color(0xFF1B2638),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(22),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      eraser = false;
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.brush,
                                  ),
                                  label: const Text('BRUSH'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor:
                                        eraser ? Colors.white70 : cyan,
                                    side: BorderSide(
                                      color: eraser
                                          ? Colors.white24
                                          : cyan,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      eraser = true;
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.auto_fix_normal,
                                  ),
                                  label: const Text('ERASER'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor:
                                        eraser ? cyan : Colors.white70,
                                    side: BorderSide(
                                      color: eraser
                                          ? cyan
                                          : Colors.white24,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          Row(
                            children: [
                              const Icon(
                                Icons.brush,
                                color: cyan,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              const Text('Ukuran brush'),
                              Expanded(
                                child: Slider(
                                  value: brushSize,
                                  min: 5,
                                  max: 100,
                                  activeColor: cyan,
                                  onChanged: (value) {
                                    setState(() {
                                      brushSize = value;
                                    });
                                  },
                                ),
                              ),
                              Text(
                                brushSize.round().toString(),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          FilledButton.icon(
                            onPressed: saving
                                ? null
                                : applyEditor,
                            icon: const Icon(
                              Icons.check_circle_outline,
                            ),
                            label: Text(
                              saving
                                  ? 'MENYIMPAN...'
                                  : 'SIMPAN AREA MOTION',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(
                                0xFF5268D9,
                              ),
                              minimumSize:
                                  const Size.fromHeight(50),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class MaskPainter extends CustomPainter {
  final List<BrushStroke> strokes;
  final List<Offset> currentPoints;
  final double brushWidth;
  final bool eraser;

  MaskPainter({
    required this.strokes,
    required this.currentPoints,
    required this.brushWidth,
    required this.eraser,
  });

  static const cyan = Color(0x6620D9E8);

  void drawStroke(
    Canvas canvas,
    BrushStroke stroke,
    Size size,
  ) {
    if (stroke.points.isEmpty) return;

    final paint = Paint()
      ..color = stroke.erase ? Colors.transparent : cyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke.width * size.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..blendMode = stroke.erase
          ? BlendMode.clear
          : BlendMode.srcOver;

    if (stroke.points.length == 1) {
      canvas.drawCircle(
        Offset(
          stroke.points.first.dx * size.width,
          stroke.points.first.dy * size.height,
        ),
        stroke.width * size.width / 2,
        Paint()
          ..color = stroke.erase
              ? Colors.transparent
              : cyan
          ..blendMode = stroke.erase
              ? BlendMode.clear
              : BlendMode.srcOver,
      );
      return;
    }

    final path = Path()
      ..moveTo(
        stroke.points.first.dx * size.width,
        stroke.points.first.dy * size.height,
      );

    for (final point in stroke.points.skip(1)) {
      path.lineTo(
        point.dx * size.width,
        point.dy * size.height,
      );
    }

    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(
      Offset.zero & size,
      Paint(),
    );

    for (final stroke in strokes) {
      drawStroke(canvas, stroke, size);
    }

    if (currentPoints.isNotEmpty) {
      drawStroke(
        canvas,
        BrushStroke(
          points: currentPoints,
          width: brushWidth,
          erase: eraser,
        ),
        size,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MaskPainter oldDelegate) {
    return true;
  }
}


