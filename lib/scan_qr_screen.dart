import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen>
    with WidgetsBindingObserver {
  late MobileScannerController controller;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      returnImage: false,
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!controller.value.isInitialized) {
      return;
    }

    switch (state) {
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        return;
      case AppLifecycleState.resumed:
        if (controller.value.isInitialized) {
          // controller.start();
        }
        break;
      case AppLifecycleState.inactive:
        break;
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
    await controller.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;

    final barcode = barcodes[0];

    if (barcode.rawValue != null) {
      _isProcessing = true;
      final String code = barcode.rawValue!;
      final Uri? uri = Uri.tryParse(code);
      final bool isUrl =
          uri != null && (uri.isScheme('http') || uri.isScheme('https'));

      if (isUrl) {
        try {
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri);
            // After returning from browser, we might want to reset processing or stay false until user comes back.
            // For now, let's reset it after a short delay or when they return.
            // Check if we need to restart processing:
            if (mounted) {
              setState(() {
                // _isProcessing = false;
              });
            }
            return;
          }
        } catch (e) {
          // Fallback to dialog if launch fails
          debugPrint('Could not launch user: $e');
        }
      }

      if (!mounted) return;

      // Show result dialog if not a URL or failed to launch
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('QR Code Detected'),
          content: SelectableText(code),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                // _isProcessing = false;
              },
              child: const Text('OK'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                // Copy to clipboard logic could go here
                // _isProcessing = false;
              },
              child: const Text('Copy'),
            ),
          ],
        ),
      ).then((_) {
        // _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        actions: [
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: controller,
              builder: (context, state, child) {
                if (!state.isInitialized || !state.isRunning) {
                  return const Icon(Icons.flash_off);
                }
                switch (state.torchState) {
                  case TorchState.auto:
                    return const Icon(Icons.flash_auto);
                  case TorchState.off:
                    return const Icon(Icons.flash_off);
                  case TorchState.on:
                    return const Icon(Icons.flash_on);
                  case TorchState.unavailable:
                    return const Icon(Icons.no_flash);
                }
              },
            ),
            onPressed: () => controller.toggleTorch(),
          ),
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: controller,
              builder: (context, state, child) {
                return Icon(
                  state.cameraDirection == CameraFacing.front
                      ? Icons.camera_front
                      : Icons.camera_rear,
                );
              },
            ),
            onPressed: () => controller.switchCamera(),
          ),
        ],
      ),
      body: MobileScanner(
        controller: controller,
        onDetect: _handleBarcode,
        overlayBuilder: (context, constraints) {
          return Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.primary,
                width: 4,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(50),
          );
        },
      ),
    );
  }
}
