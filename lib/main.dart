
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'editor_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const XWallApp());
}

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
      home: const IntroPage(),
    );
  }
}

class IntroPage extends StatefulWidget {
  const IntroPage({super.key});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  late final VideoPlayerController controller;
  bool ready = false;
  bool opened = false;

  @override
  void initState() {
    super.initState();
    startIntro();
  }

  Future<void> startIntro() async {
    controller = VideoPlayerController.asset(
      'assets/videos/intro.mp4',
    );

    try {
      await controller.initialize();

      if (!mounted) return;

      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );

      controller.addListener(checkVideo);
      setState(() => ready = true);

      await controller.play();
    } catch (_) {
      openHome();
    }
  }

  void checkVideo() {
    if (controller.value.isCompleted) {
      openHome();
    }
  }

  void openHome() {
    if (opened || !mounted) return;
    opened = true;

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  @override
  void dispose() {
    controller.removeListener(checkVideo);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF20D9E8),
              ),
            ),

          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 18,
            child: SafeArea(
              child: TextButton(
                onPressed: openHome,
                style: TextButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'SKIP  ›',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const platform = MethodChannel(
    'com.alzz.xwall/wallpaper',
  );

  final picker = ImagePicker();
  String? imagePath;
  bool busy = false;

  Future<void> chooseImage() async {
  try {
    final file = await picker.pickImage(
      source: ImageSource.gallery,
    );

    if (file == null || !mounted) return;

    final maskPath = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => MotionEditorPage(
          imagePath: file.path,
        ),
      ),
    );

    if (maskPath == null || !mounted) return;

    await platform.invokeMethod(
      'setImagePath',
      {
        'path': file.path,
        'maskPath': maskPath,
      },
    );

    setState(() {
      imagePath = file.path;
    });

    message('Area Motion berhasil disimpan.');
  } on PlatformException catch (e) {
    message(e.message ?? 'Gagal memilih gambar.');
  } catch (e) {
    message('Terjadi kesalahan saat membuka editor.');
  }
}

  Future<void> applyWallpaper() async {
    setState(() => busy = true);

    try {
      await platform.invokeMethod('applyWallpaper');
    } on PlatformException catch (e) {
      message(
        e.message ?? 'Tidak dapat membuka pengaturan wallpaper.',
      );
    } catch (_) {
      message('Fitur wallpaper tidak tersedia pada perangkat ini.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openSupport() async {
    final messageText =
        'Halo ALZZ, saya ingin request fitur atau konsultasi error aplikasi XWALL.';

    final uri = Uri.parse(
      'https://wa.me/62881026438718?text=${Uri.encodeComponent(messageText)}',
    );

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        message('Tidak dapat membuka WhatsApp.');
      }
    } catch (_) {
      message('Gagal membuka WhatsApp.');
    }
  }

  void message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'XWALL',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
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
                            Icon(
                              Icons.wallpaper_rounded,
                              size: 64,
                              color: Color(0xFF8294B5),
                            ),
                            SizedBox(height: 14),
                            Text(
                              'Preview wallpaper',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Pilih gambar karakter terlebih dahulu',
                              style: TextStyle(
                                color: Colors.white60,
                              ),
                            ),
                          ],
                        )
                      : Image.file(
                          File(imagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Center(
                            child: Text('Gambar dipilih'),
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'MOTION LIVE WALLPAPER',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Miringkan HP untuk menggerakkan wallpaper.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              FilledButton.icon(
                onPressed: busy ? null : applyWallpaper,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(
                  busy ? 'MEMBUKA...' : 'TERAPKAN WALLPAPER',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: const Color(0xFF5268D9),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Gerakan mengikuti sensor perangkat. Ketersediaan sensor dapat berbeda pada setiap HP.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white38,
                ),
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2638),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Copyright © ALZZ',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'XWALL - Motion Live Wallpaper',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                      ),
                    ),

                    const SizedBox(height: 10),

                    OutlinedButton.icon(
                      onPressed: openSupport,
                      icon: const Icon(
                        Icons.support_agent_rounded,
                      ),
                      label: const Text(
                        'SUPPORT & KONSULTASI ALZZ',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF20D9E8),
                        minimumSize: const Size.fromHeight(42),
                        side: const BorderSide(
                          color: Color(0xFF20D9E8),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


 

