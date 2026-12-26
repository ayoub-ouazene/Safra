import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import 'id_scan_result.dart';
import 'id_scan_service.dart';

/// Guided, local-only capture of both sides of an Algerian ID card.
class IdScanPage extends StatefulWidget {
  const IdScanPage({super.key});

  @override
  State<IdScanPage> createState() => _IdScanPageState();
}

class _IdScanPageState extends State<IdScanPage> with WidgetsBindingObserver {
  Future<void> _cameraWork = Future.value();
  Future<void>? _captureWork;
  int _generation = 0;
  final _reader = IdScanService();
  CameraController? _camera;
  String? _frontPath;
  bool _busy = false;
  bool _changingLight = false;
  bool _lightOn = false;
  bool _initializing = true;
  IdScanFailureReason? _failure;

  bool get _back => _frontPath != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleCamera(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _scheduleCamera(state == AppLifecycleState.resumed);
  }

  void _scheduleCamera(bool active) {
    final generation = ++_generation;
    final previous = _camera;
    _camera = null;
    _lightOn = false;
    _initializing = active;
    if (mounted) setState(() {});
    _cameraWork = _cameraWork.then((_) async {
      await previous?.dispose();
      if (active && mounted && generation == _generation) {
        await _initialize(generation);
      }
    });
  }

  Future<void> _initialize(int generation) async {
    CameraController? pending;
    try {
      final cameras = await availableCameras();
      final description = cameras
          .where((camera) => camera.lensDirection == CameraLensDirection.back)
          .firstOrNull;
      if (description == null) {
        throw CameraException('no_camera', 'No back camera');
      }
      final controller = CameraController(
        description,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      pending = controller;
      await controller.initialize();
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _camera = controller;
        pending = null;
        _initializing = false;
      });
    } catch (_) {
      if (mounted && generation == _generation)
        setState(() => _initializing = false);
    } finally {
      await pending?.dispose();
    }
  }

  Future<void> _capture() {
    return _captureWork ??= _captureOnce().whenComplete(() {
      _captureWork = null;
    });
  }

  Future<void> _captureOnce() async {
    final camera = _camera;
    if (_busy ||
        _changingLight ||
        camera == null ||
        !camera.value.isInitialized) {
      return;
    }
    setState(() {
      _busy = true;
      _failure = null;
    });
    String? backPath;
    try {
      final photo = await camera.takePicture();
      if (!mounted || camera != _camera) {
        await _delete(photo.path);
        return;
      }
      if (!_back) {
        setState(() {
          _frontPath = photo.path;
          _busy = false;
        });
        return;
      }
      backPath = photo.path;
      final result = await _reader.read(
        frontPath: _frontPath!,
        backPath: backPath,
        previewAspect: 1 / camera.value.aspectRatio,
      );
      if (mounted) Navigator.of(context).pop<IdScanResult>(result);
    } on IdScanFailure catch (error) {
      if (mounted) setState(() => _failure = error.reason);
    } catch (_) {
      if (mounted) setState(() => _failure = IdScanFailureReason.unreadable);
    } finally {
      if (backPath != null) {
        await _delete(backPath);
        await _delete(_frontPath);
        _frontPath = null;
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleLight() async {
    final camera = _camera;
    if (camera == null || _busy || _changingLight) return;
    setState(() => _changingLight = true);
    try {
      await camera.setFlashMode(_lightOn ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => _lightOn = !_lightOn);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.idScanLightUnavailable)),
        );
      }
    } finally {
      if (mounted) setState(() => _changingLight = false);
    }
  }

  Future<void> _restart() async {
    await _delete(_frontPath);
    if (mounted) {
      setState(() {
        _frontPath = null;
        _failure = null;
      });
    }
  }

  static Future<void> _delete(String? path) async {
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // The OS also clears the camera cache; deletion failure is not a UI error.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ++_generation;
    final camera = _camera;
    _camera = null;
    unawaited(_cameraWork.then((_) => camera?.dispose()));
    unawaited(_releaseReader());

    super.dispose();
  }

  Future<void> _releaseReader() async {
    await _captureWork;
    try {
      await _reader.dispose();
    } finally {
      await _delete(_frontPath);
    }
  }

  String _failureText(BuildContext context) => switch (_failure) {
    IdScanFailureReason.notAlgerianId => context.l10n.idScanWrongDocument,
    IdScanFailureReason.expired => context.l10n.idScanExpired,
    IdScanFailureReason.invalidBirthDate => context.l10n.idScanInvalidDate,
    _ => context.l10n.idScanUnreadable,
  };

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: const Color(0xFF102722),
        appBar: AppBar(
          backgroundColor: const Color(0xFF102722),
          foregroundColor: Colors.white,
          title: Text(context.l10n.idScanTitle),
          actions: [
            IconButton(
              tooltip: _lightOn
                  ? context.l10n.idScanLightOff
                  : context.l10n.idScanLightOn,
              onPressed: camera == null || _busy || _changingLight
                  ? null
                  : _toggleLight,
              icon: Icon(_lightOn ? Icons.flashlight_on : Icons.flashlight_off),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
                child: Column(
                  children: [
                    Text(
                      _back
                          ? context.l10n.idScanBack
                          : context.l10n.idScanFront,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.idScanGuide,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFD3E3DC)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: camera == null
                      ? Text(
                          _initializing
                              ? context.l10n.idScanOpeningCamera
                              : context.l10n.idScanCameraUnavailable,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: AspectRatio(
                            aspectRatio: 1 / camera.value.aspectRatio,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CameraPreview(camera),
                                const CustomPaint(painter: _CardFramePainter()),
                                if (_busy)
                                  Container(
                                    color: Colors.black54,
                                    alignment: Alignment.center,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          context.l10n.idScanReading,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
              if (_failure != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Text(
                    _failureText(context),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFFD8D4)),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: camera == null || _busy || _changingLight
                            ? null
                            : _capture,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(
                          _failure == null
                              ? context.l10n.idScanCapture
                              : context.l10n.idScanRescan,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    if (_back || _failure != null)
                      TextButton(
                        onPressed: _busy ? null : _restart,
                        child: Text(
                          context.l10n.idScanStartOver,
                          style: const TextStyle(color: Colors.white),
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

class _CardFramePainter extends CustomPainter {
  const _CardFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.86;
    final height = width / 1.586;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: width,
      height: height,
    );
    final card = RRect.fromRectAndRadius(rect, const Radius.circular(18));
    final shade = Path()..addRect(Offset.zero & size);
    final opening = Path()..addRRect(card);
    canvas.drawPath(
      Path.combine(PathOperation.difference, shade, opening),
      Paint()..color = Colors.black.withValues(alpha: 0.47),
    );
    canvas.drawRRect(
      card,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
