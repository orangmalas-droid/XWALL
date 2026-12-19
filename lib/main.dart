import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'dart:io';

void main() => runApp(const XWallApp());

class XWallApp extends StatelessWidget {
  const XWallApp({super.key});

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF101827);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'XWALL',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF687DFF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const platform = MethodChannel('com.alzz.xwall/wallpaper');
  final picker = ImagePicker();
  String? imagePath;
  bool busy = false;

  Future<void> chooseImage() async {
    try {
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      await platform.invokeMethod('setImagePath', {'path': file.path});
      setState(() => imagePath = file.path);
    } on PlatformException catch (e) {
      message(e.message ?? 'Gagal memilih gambar.');
    } catch (_) {
      message('Tidak dapat membuka galeri.');
    }
  }

  Future<void> applyWallpaper() async {
    setState(() => busy = true);
    try {
      await platform.invokeMethod('applyWallpaper');
    } on PlatformException catch (e) {
      message(e.message ?? 'Tidak dapat membuka pengaturan wallpaper.');
    } catch (_) {
      message('Fitur wallpaper tidak tersedia pada perangkat ini.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('XWALL', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2)),
        centerTitle: true,
        backgroundColor: const Color(0xFF101827),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B2638),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: imagePath == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.wallpaper_rounded, size: 64, color: Color(0xFF8294B5)),
                            SizedBox(height: 14),
                            Text('Preview wallpaper', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                            SizedBox(height: 6),
                            Text('Pilih gambar karakter terlebih dahulu', style: TextStyle(color: Colors.white60)),
                          ],
                        )
                      : Image.file(
                          // The selected image is only a preview in the app.
                          // Native wallpaper service uses the same saved path.
                          File(imagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(child: Text('Gambar dipilih')),
                        ),
                ),
              ),
              const SizedBox(height: 22),
              const Text('MOTION LIVE WALLPAPER',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 11, letterSpacing: 2)),
              const SizedBox(height: 8),
              const Text(
                'Miringkan HP untuk menggerakkan wallpaper.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: chooseImage,
                icon: const Icon(Icons.image_outlined),
                label: const Text('PILIH GAMBAR'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: busy ? null : applyWallpaper,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(busy ? 'MEMBUKA...' : 'TERAPKAN WALLPAPER'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: const Color(0xFF5268D9),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Gerakan mengikuti sensor perangkat. Ketersediaan sensor dapat berbeda pada setiap HP.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.white38),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

