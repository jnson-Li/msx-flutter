import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

///公共二维码页面
class MSXQrPage extends StatefulWidget {
  const MSXQrPage({
    super.key,
    this.isSemiTransparent = true,
    this.cameraPreviewBuilder,
  });

  @visibleForTesting
  final Widget Function(ValueChanged<BarcodeCapture> onDetect)?
      cameraPreviewBuilder;

  final bool isSemiTransparent;

  @override
  State<MSXQrPage> createState() => MSX_QrPageState();
}

class MSX_QrPageState extends State<MSXQrPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MobileScannerController? _cameraController;
  bool _hasPermission = false;
  bool _isHandlingPermission = false;
  bool _pendingResumeCheck = false;
  bool _permissionDialogOpen = false;
  int _cameraSessionId = 0;
  Timer? _scanResultTimer;
  late AnimationController _animationController;
  late Animation<double> _animation;

  final ImagePicker _picker = ImagePicker();

  MobileScannerController _createCameraController() {
    return MobileScannerController(
      formats: [BarcodeFormat.qrCode],
      autoStart: true,
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 1000,
    );
  }

  Future<PermissionStatus> _readCameraPermissionStatus({bool fromResume = false}) async {
    if (!fromResume) {
      return Permission.camera.status;
    }
    for (var i = 0; i < 5; i++) {
      await Future.delayed(Duration(milliseconds: 150 * (i + 1)));
      if (!mounted) break;
      final status = await Permission.camera.status;
      if (status.isGranted) {
        return status;
      }
      if (i == 4) {
        return status;
      }
    }
    return Permission.camera.status;
  }

  void _dismissPermissionDialogIfOpen() {
    if (!_permissionDialogOpen || !mounted) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    if (navigator.canPop()) {
      navigator.pop();
    }
    _permissionDialogOpen = false;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.linear,
      ),
    );
    _checkCameraPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _checkCameraPermission(fromResume: true);
        }
      });
    } else if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _pauseCamera();
    }
  }

  Future<void> _pauseCamera() async {
    final controller = _cameraController;
    if (controller == null) return;
    try {
      if (controller.value.isRunning) {
        await controller.stop();
      }
    } catch (_) {}
  }

  Future<void> _ensureCameraActive() async {
    if (!mounted) return;
    if (_hasPermission && _cameraController != null) return;

    await _ensureCameraInactive(updateState: false);

    if (!mounted) return;

    _cameraController = _createCameraController();
    setState(() {
      _hasPermission = true;
      _cameraSessionId++;
    });
  }

  Future<void> _ensureCameraInactive({bool updateState = true}) async {
    final controller = _cameraController;
    if (controller == null) {
      if (updateState && mounted && _hasPermission) {
        setState(() {
          _hasPermission = false;
          _cameraSessionId++;
        });
      }
      return;
    }

    _cameraController = null;
    if (updateState && mounted && _hasPermission) {
      setState(() {
        _hasPermission = false;
        _cameraSessionId++;
      });
      await WidgetsBinding.instance.endOfFrame;
    }

    try {
      if (controller.value.isRunning) {
        await controller.stop();
      }
    } catch (_) {}
    try {
      await controller.dispose();
    } catch (_) {}
  }

  Future<void> _checkCameraPermission({
    bool userInitiated = false,
    bool fromResume = false,
  }) async {
    if (_isHandlingPermission) {
      if (fromResume) {
        _pendingResumeCheck = true;
      }
      return;
    }
    _isHandlingPermission = true;
    try {
      final status = await _readCameraPermissionStatus(fromResume: fromResume);

      if (!mounted) return;

      if (status.isGranted) {
        _dismissPermissionDialogIfOpen();
        await _ensureCameraActive();
        return;
      }

      await _ensureCameraInactive();
      if (!mounted) return;

      if (status.isPermanentlyDenied || status.isRestricted) {
        if (userInitiated) {
          _showPermissionDeniedDialog();
        }
        return;
      }

      if (status.isDenied && !userInitiated) {
        return;
      }

      final newStatus = await Permission.camera.request();
      if (!mounted) return;

      if (Platform.isAndroid) {
        final shouldShowRationale = await Permission.camera.shouldShowRequestRationale;
        if (!shouldShowRationale && !newStatus.isGranted) {
          return;
        }
      }

      if (newStatus.isGranted) {
        await _ensureCameraActive();
      }
    } finally {
      _isHandlingPermission = false;
      if (_pendingResumeCheck) {
        _pendingResumeCheck = false;
        await _checkCameraPermission(fromResume: true);
      }
    }
  }

  void _showPermissionDeniedDialog({bool isCamera = true}) {
    if (_permissionDialogOpen) return;
    _permissionDialogOpen = true;
    showBasicDialog(
      context: context,
      title: isCamera
          ? context.l10n().scan_need_camera_permission
          : context.l10n().scan_need_album_permission,
      content: isCamera
          ? context.l10n().scan_open_camera_permission_tip
          : context.l10n().scan_open_album_permission_tip,
      contentIsCenter: true,
      barrierDismissible: false,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().to_set,
      positiveBgColor: context.cvColors().main,
      positiveOnPressed: () {
        openAppSettings();
      },
    ).whenComplete(() {
      _permissionDialogOpen = false;
    });
  }

  Future<void> _pickImageFromGallery() async {
    //Android 13+
    if (Platform.isAndroid && await _isAndroid33OrAbove()) {
      _processImageSelection();
      return;
    }

    Permission permissionToRequest = Platform.isAndroid ? Permission.storage : Permission.photos;

    var status = await permissionToRequest.status;

    if (status.isDenied) {
      if (Platform.isAndroid && await _isAndroid11Or12()) {
        if (await permissionToRequest.shouldShowRequestRationale) {
          _showPermissionDeniedDialog(isCamera: false);
          return;
        }
      } else {
        status = await permissionToRequest.request();
      }
    }

    if (!status.isGranted) {
      if (status.isPermanentlyDenied || !(await permissionToRequest.shouldShowRequestRationale)) {
        _showPermissionDeniedDialog(isCamera: false);
      }
      return;
    }

    _processImageSelection();
  }

  Future<bool> _isAndroid33OrAbove() async {
    if (!Platform.isAndroid) return false;
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    return androidInfo.version.sdkInt >= 33;
  }

  Future<bool> _isAndroid11Or12() async {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    return androidInfo.version.sdkInt >= 30 && androidInfo.version.sdkInt <= 32;
  }

  Future<void> _processImageSelection() async {
    setState(() {});
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final barcodeCapture = await _analyzeImage(image.path);
        // 选图与识别期间页面可能已关闭，先校验挂载状态再使用 context
        if (!mounted) return;
        final barcodes = barcodeCapture?.barcodes ?? const <Barcode>[];
        final rawValue = barcodes.isEmpty ? null : barcodes.first.rawValue;
        if (rawValue != null) {
          _handleScanResult(rawValue);
        } else {
          XCMToast.error(context.l10n().scan_qr_enable);
        }
      }
    } catch (e) {
      if (!mounted) return;
      XCMToast.error('${context.l10n().scan_qr_error}: ${e.toString()}');
    } finally {
      if (mounted) setState(() {});
    }
  }

  Future<BarcodeCapture?> _analyzeImage(String path) async {
    if (_cameraController != null) {
      return _cameraController!.analyzeImage(path);
    }
    final tempController = MobileScannerController(
      formats: [BarcodeFormat.qrCode],
      autoStart: false,
    );
    try {
      return await tempController.analyzeImage(path);
    } finally {
      await tempController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final scannerSize = min(size.width, size.height) * 0.66;
    final outerBoxSize = scannerSize + 12;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _buildCameraPreview()),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  children: [
                    Container(
                      width: scannerSize,
                      height: scannerSize,
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        // ignore: deprecated_member_use
                        color: Colors.white.withOpacity(0.2),
                      ),
                      child: Stack(
                        children: [
                          AnimatedBuilder(
                            animation: _animation,
                            builder: (context, child) => Positioned(
                              top: _animation.value * scannerSize,
                              child: Container(
                                height: 2,
                                width: scannerSize,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      // ignore: deprecated_member_use
                                      const Color(0xFFBCFF2F).withOpacity(0.1),
                                      const Color(0xFFBCFF2F),
                                      // ignore: deprecated_member_use
                                      const Color(0xFFBCFF2F).withOpacity(0.1),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildCornerDecoration(outerBoxSize),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: Text(
                    context.l10n().scan_qr,
                    style: context.font12().copyWith(color: Colors.white),
                  ),
                ),
                const SizedBox(
                  height: 60,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_hasPermission && _cameraController != null)
                      ValueListenableBuilder(
                        valueListenable: _cameraController!,
                        builder: (context, state, child) {
                          final torchState = state.torchState;
                          return Column(
                            children: [
                              InkWell(
                                onTap: () async {
                                  await _cameraController!.toggleTorch();
                                },
                                child: SvgPicture.asset(
                                  torchState == TorchState.off
                                      ? MsximageAsset.assetSvgMsxHomeFlashlightOn
                                      : MsximageAsset.assetSvgMsxHomeFlashlightOff,
                                  width: 52,
                                  height: 52,
                                ),
                              ),
                              const SizedBox(
                                height: 8,
                              ),
                              Text(
                                context.l10n().flashlight,
                                style: context.font14().copyWith(color: Colors.white),
                              )
                            ],
                          );
                        },
                      )
                    else
                      Column(
                        children: [
                          SvgPicture.asset(
                            MsximageAsset.assetSvgMsxHomeFlashlightOn,
                            width: 52,
                            height: 52,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n().flashlight,
                            style: context.font14().copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    const SizedBox(
                      width: 64,
                    ),
                    Column(
                      children: [
                        InkWell(
                          onTap: () {
                            _pickImageFromGallery();
                          },
                          child: SvgPicture.asset(
                            MsximageAsset.assetSvgMsxHomeSelectPhotoImg,
                            width: 52,
                            height: 52,
                          ),
                        ),
                        const SizedBox(
                          height: 8,
                        ),
                        Text(
                          context.l10n().album,
                          style: context.font14().copyWith(color: Colors.white),
                        )
                      ],
                    )
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 20,
            right: 20,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  child: InkWell(
                    onTap: () => context.pop(context),
                    child: SvgPicture.asset(
                      MsximageAsset.assetSvgMsxHomeWhiteBackImg,
                      height: 25,
                      width: 25,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.center,
                  child: Text(
                    context.l10n().scan_qr,
                    style: context.font18().copyWith(
                          color: Colors.white, //Color(0xFFf5f5f7),
                          fontWeight: MSXFontWeightXT.w600,
                        ),
                  ),
                )
              ],
            ),
          ),
          if (!_hasPermission)
            Positioned.fill(
              child: Container(color: Colors.black, child: _buildPermissionPrompt()),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    final controller = _cameraController;
    if (!_hasPermission || controller == null) {
      return Container(color: Colors.black);
    }
    return widget.cameraPreviewBuilder?.call(_onDetect) ??
        MobileScanner(
          key: ValueKey(_cameraSessionId),
          controller: controller,
          useAppLifecycleState: false,
          fit: BoxFit.cover,
          onDetect: _onDetect,
        );
  }

  void _onDetect(BarcodeCapture capture) {
    if (capture.barcodes.isEmpty) return;
    final value = capture.barcodes.first.rawValue;
    if (value != null) _handleScanResult(value);
  }

  void _handleScanResult(String result) {
    if (!mounted || result.isEmpty || _scanResultTimer != null) return;
    _animationController.stop();
    _scanResultTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
        _scanResultTimer = null;
        return;
      }
      context.pop(result);
    });
  }

  Widget _buildCornerDecoration(double size) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
          painter: MSX_CornerPainter(
              lineColor: widget.isSemiTransparent ? Colors.white : const Color(0xFFFF6F23))),
    );
  }

  Widget _buildPermissionPrompt() {
    return Stack(
      children: [
        Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 20,
          right: 20,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                child: InkWell(
                  onTap: () => context.pop(context),
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxHomeWhiteBackImg,
                    height: 25,
                    width: 25,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: Text(
                  context.l10n().scan_qr,
                  style: context.font18().copyWith(
                        color: Colors.white, //Color(0xFFf5f5f7),
                        fontWeight: MSXFontWeightXT.w600,
                      ),
                ),
              )
            ],
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n().scan_need_camera_permission_tips,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => _checkCameraPermission(userInitiated: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.cvColors().main,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: Text(
                    context.l10n().scan_enable_permission,
                    style: TextStyle(
                      fontSize: 16,
                      color: context.cvColors().black,
                    ),
                  ),
                ),
              ],
            ),
          ),
        )
      ],
    );
  }

  @override
  void dispose() {
    _scanResultTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _animationController.dispose();
    super.dispose();
  }
}

class MSX_CornerPainter extends CustomPainter {
  final Color lineColor;

  MSX_CornerPainter({this.lineColor = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final cornerRadius = 8.0;
    final lineLength = 30.0;
    final expand = 0.5;

    final rect = Rect.fromLTWH(
      -expand,
      -expand,
      size.width + 2 * expand,
      size.height + 2 * expand,
    );

    final path = Path();

    path.moveTo(rect.left, rect.top + lineLength);
    path.lineTo(rect.left, rect.top + cornerRadius);
    path.arcToPoint(
      Offset(rect.left + cornerRadius, rect.top),
      radius: Radius.circular(cornerRadius),
    );
    path.lineTo(rect.left + lineLength, rect.top);

    path.moveTo(rect.right - lineLength, rect.top);
    path.lineTo(rect.right - cornerRadius, rect.top);
    path.arcToPoint(
      Offset(rect.right, rect.top + cornerRadius),
      radius: Radius.circular(cornerRadius),
    );
    path.lineTo(rect.right, rect.top + lineLength);

    path.moveTo(rect.right, rect.bottom - lineLength);
    path.lineTo(rect.right, rect.bottom - cornerRadius);
    path.arcToPoint(
      Offset(rect.right - cornerRadius, rect.bottom),
      radius: Radius.circular(cornerRadius),
    );
    path.lineTo(rect.right - lineLength, rect.bottom);

    path.moveTo(rect.left + lineLength, rect.bottom);
    path.lineTo(rect.left + cornerRadius, rect.bottom);
    path.arcToPoint(
      Offset(rect.left, rect.bottom - cornerRadius),
      radius: Radius.circular(cornerRadius),
    );
    path.lineTo(rect.left, rect.bottom - lineLength);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
