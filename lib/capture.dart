import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'ui.dart';
import 'domain.dart';
import 'validation.dart';
import 'motion.dart';

bool secureCamera(Uri url) =>
    url.scheme == 'https' ||
    ['localhost', '127.0.0.1', '::1'].contains(url.host);

class DetectionGate {
  bool taken = false;
  bool accept(String? code) {
    if (taken || code == null || code.trim().isEmpty) return false;
    taken = true;
    return true;
  }
}

class CaptureScreen extends StatefulWidget {
  final bool barcode;
  final Future<List<CameraDescription>> Function() devices;
  const CaptureScreen({
    super.key,
    required this.barcode,
    this.devices = availableCameras,
  });
  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen>
    with WidgetsBindingObserver {
  CameraController? camera;
  MobileScannerController? scanner;
  final gate = DetectionGate();
  bool busy = false, flash = false, starting = false;
  int generation = 0;
  String? problem;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    open();
  }

  Future<void> open() async {
    if (starting || !mounted) return;
    if (kIsWeb && !secureCamera(Uri.base)) {
      problem = 'La caméra nécessite une page HTTPS ou localhost. Utilisez la galerie ou la saisie manuelle.';
      return;
    }
    final version = ++generation;
    starting = true;
    problem = null;
    try {
      if (widget.barcode) {
        scanner = MobileScannerController(
          detectionSpeed: DetectionSpeed.noDuplicates,
          formats: const [
            BarcodeFormat.ean13,
            BarcodeFormat.ean8,
            BarcodeFormat.upcA,
            BarcodeFormat.upcE,
            BarcodeFormat.code128,
            BarcodeFormat.itf14,
          ],
        );
      } else {
        final cameras = await widget.devices();
        if (!mounted || version != generation) return;
        if (cameras.isEmpty) {
          problem = 'Caméra indisponible. Aucun appareil détecté. Importez une photo depuis la galerie.';
          return;
        }
        final device = cameras.firstWhere(
          (d) => d.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        final ctl = CameraController(
          device,
          ResolutionPreset.high,
          enableAudio: false,
        );
        camera = ctl;
        await ctl.initialize();
      }
    } catch (e) {
      if (mounted && version == generation) {
        problem = e is CameraException && e.code.startsWith('CameraAccess')
            ? 'Caméra indisponible. Autorisez la caméra dans les réglages puis réessayez.'
            : 'Caméra indisponible. Vérifiez les autorisations et fermez les autres applications qui utilisent la caméra.';
      }
    } finally {
      if (mounted && version == generation) {
        starting = false;
        setState(() {});
      }
    }
  }

  Future<void> close() async {
    generation++;
    busy = false;
    starting = false;
    final old = camera, reader = scanner;
    camera = null;
    scanner = null;
    flash = false;
    try {
      await old?.dispose();
    } on CameraException {
      /* L’appareil a déjà été déconnecté. */
    }
    try {
      await reader?.dispose();
    } on MobileScannerException {
      /* Lecteur déconnecté. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive &&
            (camera?.value.isInitialized == true ||
                scanner?.value.isRunning == true) ||
        state == AppLifecycleState.hidden) {
      unawaited(close());
      if (mounted) setState(() {});
    }
    if (state == AppLifecycleState.resumed &&
        !gate.taken &&
        !busy &&
        camera == null &&
        scanner == null) {
      open();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(close());
    super.dispose();
  }

  void detect(BarcodeCapture capture) {
    if (!mounted ||
        scanner == null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    for (final item in capture.barcodes) {
      if (gate.accept(item.rawValue)) {
        HapticFeedback.lightImpact();
        final kind = switch (item.format) {
          BarcodeFormat.code128 => CodeKind.code128,
          BarcodeFormat.upcE => CodeKind.upce,
          _ => CodeKind.gtin,
        };
        Navigator.pop(context, codeKey(item.rawValue!, kind));
        return;
      }
    }
  }

  Future<void> shoot() async {
    if (busy || camera == null) return;
    final version = generation;
    setState(() => busy = true);
    try {
      final shot = await camera!.takePicture();
      final bytes = await shot.readAsBytes();
      if (mounted &&
          version == generation &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, bytes);
      }
    } catch (_) {
      if (mounted && version == generation) {
        setState(() {
          problem = 'Photo impossible. Réessayez ou importez une image.';
          busy = false;
        });
      }
    }
  }

  Future<void> toggle() async {
    try {
      if (widget.barcode) {
        await scanner?.toggleTorch();
      } else {
        await camera?.setFlashMode(flash ? FlashMode.off : FlashMode.torch);
      }
      if (mounted) setState(() => flash = !flash);
    } catch (_) {
      if (mounted) toast(context, 'Flash indisponible sur cet appareil');
    }
  }

  Widget failure(String msg) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: col([
        glyph('Camera', 42, sun),
        txt(msg, 16, white),
        btn('Réessayer', () async {
          await close();
          if (mounted) {
            setState(() {});
            open();
          }
        }, color: sun),
        btn(
          'Autres méthodes',
          () => Navigator.pop(context, widget.barcode ? '' : Uint8List(0)),
          color: white,
        ),
      ]),
    ),
  );
  @override
  Widget build(BuildContext c) {
    final ready = camera?.value.isInitialized == true;
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: col([
            row(
              Row(
                children: [
                  circle('X', () => Navigator.pop(c)),
                  gap(),
                  Expanded(
                    child: h(
                      widget.barcode ? 'Code-barres' : 'Photo du stock',
                      22,
                      white,
                    ),
                  ),
                ],
              ),
              ifFlash(),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: ColoredBox(
                  color: Colors.black,
                  child: problem != null
                      ? failure(problem!)
                      : widget.barcode && scanner != null
                      ? MobileScanner(
                          key: ObjectKey(scanner),
                          controller: scanner,
                          onDetect: detect,
                          useAppLifecycleState: true,
                          errorBuilder: (_, error) => failure(
                            'Lecture impossible. Autorisez la caméra ou saisissez le code manuellement.',
                          ),
                          overlayBuilder: (_, constraints) => Center(
                            child: Container(
                              width: constraints.maxWidth * .9,
                              height: 220,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(25),
                                border: Border.all(color: white, width: 3),
                              ),
                              child: const ScanLine(),
                            ),
                          ),
                        )
                      : ready
                      ? Center(child: CameraPreview(camera!))
                      : const Center(
                          child: CircularProgressIndicator(color: sun),
                        ),
                ),
              ),
            ),
            txt(
              widget.barcode
                  ? 'Placez le code-barres dans le cadre.'
                  : 'Cadrez vos aliments. La photo reste sur cet appareil.',
              15,
              white,
            ),
            if (!widget.barcode && ready)
              btn(
                busy ? 'Capture…' : 'Prendre une photo',
                busy ? null : shoot,
                icon: 'Camera',
                color: sun,
              ),
            linkBack(c),
          ], 16),
        ),
      ),
    );
  }

  Widget linkBack(BuildContext c) => btn(
    widget.barcode
        ? 'Saisir le code manuellement'
        : 'Importer depuis la galerie',
    () => Navigator.pop(c, widget.barcode ? '' : Uint8List(0)),
    color: white,
  );
  Widget ifFlash() =>
      problem == null &&
          (scanner != null || camera?.value.isInitialized == true)
      ? circle('Zap', toggle, color: flash ? sun : white)
      : const SizedBox.shrink();
}
