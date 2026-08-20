import 'dart:io';
import 'dart:math';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_qr_controller.dart';

class MSXWeb3QrPage extends StatefulWidget {
  const MSXWeb3QrPage({super.key});

  @override
  State<MSXWeb3QrPage> createState() => MSX_Web3QrPageState();
}

class MSX_Web3QrPageState extends MSXWalletBaseState<MSXWeb3QrPage, MSXWeb3QrController>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MobileScannerController? _cameraController;
  bool _hasPermission = false;
  bool _isHandlingPermission = false;
  bool _pendingResumeCheck = false;
  bool _permissionDialogOpen = false;
  int _cameraSessionId = 0;
  late AnimationController _animationController;
  late Animation<double> _animation;

  bool _isTorchOn = false;
  bool _isAvailable = true;
  bool _hasScanned = false;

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

      if (Platform.isAndroid) {
        final shouldShowRationale =
            await Permission.camera.shouldShowRequestRationale;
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

  Future<void> _checkTorchAvailability() async {
    final controller = _cameraController;
    if (controller == null) return;
    final hasTorch = await controller.torchEnabled;
    setState(() {
      _isAvailable = hasTorch;
    });
  }

  Future<void> _toggleTorch() async {
    final controller = _cameraController;
    if (!_isAvailable || controller == null) return;

    try {
      await controller.toggleTorch();
      setState(() {
        _isTorchOn = !_isTorchOn;
      });
    } catch (e) {
      XCMToast.error("error flash: $e");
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

    Permission permissionToRequest = Platform.isAndroid
        ? Permission.storage
        : Permission.photos;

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
        if (barcodeCapture?.barcodes.isNotEmpty ?? false) {
          _handleScanResult(barcodeCapture!.barcodes.first.rawValue!);
        } else {
          XCMToast.error(context.l10n().scan_qr_enable);
        }
      }
    } catch (e) {
      XCMToast.error('${context.l10n().scan_qr_error}: ${e.toString()}');
    } finally {
      setState(() {});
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
    final outerBoxSize = scannerSize;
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
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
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
                                      Color(0xffff6f23).withOpacity(0.1),
                                      Color(0xffff6f23),
                                      Color(0xffff6f23).withOpacity(0.1),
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
                  padding: const EdgeInsets.only(top: 24),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      context.l10n().web3_scan_tips,
                      textAlign: TextAlign.center,
                      style: context.font16().copyWith(
                            color: Color(0xFFf5f5f7),
                            fontWeight: MSXFontWeightXT.w500,
                          ),
                    ),
                  ),
                ),
                const SizedBox(
                  height: 60,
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
                    "${context.l10n().scan_qr}",
                    style: context.font18().copyWith(
                          color: Colors.white, //Color(0xFFf5f5f7),
                          fontWeight: MSXFontWeightXT.w600,
                        ),
                  ),
                ),
                Positioned(
                  right: 0,
                  child: Row(
                    children: [
                      GestureDetector(
                          onTap: _isAvailable ? _toggleTorch : null,
                          child: Image.asset(
                            MsximageAsset.assetPngMsxWeb3FlashImg,
                            width: 20,
                            height: 20,
                          )),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () {
                          _pickImageFromGallery();
                        },
                        child: SvgPicture.asset(
                          MsximageAsset.assetSvgMsxWeb3WhitePhotoImg,
                          height: 24,
                          width: 24,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  context.l10n().support_qr_type,
                  style: context.font16().copyWith(
                        color: Color(0xFFf5f5f7),
                        fontWeight: MSXFontWeightXT.w500,
                      ),
                ),
                const SizedBox(
                  height: 34,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                        onTap: () {},
                        child: Column(
                          children: [
                            SvgPicture.asset(
                              MsximageAsset.assetSvgMsxWeb3WhiteQrImg,
                              height: 55,
                              width: 55,
                            ),
                            const SizedBox(
                              height: 5,
                            ),
                            Text(
                              context.l10n().qr_address,
                              style: context.font14().copyWith(
                                    color: Color(0xFFf5f5f7),
                                    fontWeight: MSXFontWeightXT.w500,
                                  ),
                            )
                          ],
                        )),
                    const SizedBox(
                      width: 80,
                    ),
                    GestureDetector(
                        onTap: () {},
                        child: Column(
                          children: [
                            SvgPicture.asset(
                              MsximageAsset.assetSvgMsxWeb3WhiteWalletConnectImg,
                              height: 55,
                              width: 55,
                            ),
                            const SizedBox(
                              height: 5,
                            ),
                            Text(
                              context.l10n().wallet_connect_en,
                              style: context.font14().copyWith(
                                    color: Color(0xFFf5f5f7),
                                    fontWeight: MSXFontWeightXT.w500,
                                  ),
                            )
                          ],
                        )),
                  ],
                ),
              ],
            ),
          ),
          if (!_hasPermission)
            Positioned.fill(
              child: Container(
                  color: Colors.black, child: _buildPermissionPrompt()),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    final controller = _cameraController;
    return _hasPermission && controller != null
        ? MobileScanner(
            key: ValueKey(_cameraSessionId),
            controller: controller,
            useAppLifecycleState: false,
            fit: BoxFit.cover,
            onDetect: (capture) {
              if (_hasScanned) return; // ignore subsequent scans
              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                _hasScanned = true; // mark as scanned
                _handleScanResult(barcodes.first.rawValue!);
              }
            },
          )
        : Container(color: Colors.black);
  }

  void _handleScanResult(String result) async {
    _animationController.stop();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (result.startsWith("wc:")) {
        controller.onFoundUri(result,context);
        return;
      } else {
        MSXScanResult? scanResult = controller.parseWalletAddress(result);
        if (scanResult != null) {
          ChainInfo currentChain = MSXWeb3AccountService().getCurrentChain();
          if (currentChain.chainType == scanResult.type) {
            controller.onPushToSend(scanResult.address, context);
          } else {
            XCMToast.message(context.l10n().web3_scan_qrcode_chain_error);
          }
        } else {
          XCMToast.message(context.l10n().web3_scan_qrcode_error);
        }
      }
    });
  }

  Widget _buildCornerDecoration(double size) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: MSX_CornerPainter()),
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
                  "${context.l10n().scan_qr}",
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
                  '${context.l10n().scan_need_camera_permission_tips}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => _checkCameraPermission(userInitiated: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.cvColors().main,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: Text(
                    '${context.l10n().scan_enable_permission}',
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
    WidgetsBinding.instance.removeObserver(this);
    if (_isTorchOn) {
      _cameraController?.toggleTorch();
    }
    _cameraController?.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  MSXWeb3QrController createController() {
    return MSXWeb3QrController();
  }
}

class MSX_CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color(0xffff6f23)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final cornerRadius = 8.0;
    final lineLength = 16.0;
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
