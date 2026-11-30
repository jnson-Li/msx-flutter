import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_progress_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:video_player/video_player.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';

enum MSX_VideoStatus {
  /// 初识准备状态
  ready,

  /// 录制中状态
  recording,

  /// 录制完成
  recorded,

  /// 上传状态
  uploading,

  /// 上传失败
  failure,

  /// 上传成功
  success,
}

class MSXDefaultVerificationVideoPage extends StatefulWidget {
  const MSXDefaultVerificationVideoPage({
    super.key,
    required this.verifyCode,
    this.returnLocalFile = false,
    this.autoInitCamera = true,
    this.initialStatus,
    this.initialSeconds = 0,
    this.initialVideoPath,
    this.previewPlaceholder,
  });

  final String verifyCode;

  /// 是否在录制确认后直接回传本地视频路径（由照片/证件页统一发起上传）
  final bool returnLocalFile;

  /// 是否在进入页面后自动申请权限并初始化相机（单测可关闭）
  final bool autoInitCamera;

  /// 单测注入初始状态
  final MSX_VideoStatus? initialStatus;

  /// 单测注入初始录制秒数
  final int initialSeconds;

  /// 单测注入初始本地视频路径
  final String? initialVideoPath;

  /// 单测注入相机/视频底图占位组件
  final Widget? previewPlaceholder;

  @override
  State<MSXDefaultVerificationVideoPage> createState() =>
      MSX_DefaultVerificationVideoPageState();
}

class MSX_DefaultVerificationVideoPageState
    extends State<MSXDefaultVerificationVideoPage>
    with
        LifecycleAware,
        LifecycleMixin,
        WidgetsBindingObserver,
        TickerProviderStateMixin {
  final _repository = MSXIdentityVerificationRepository();

  /// 可用的相机
  List<CameraDescription>? _cameras;

  /// 相机控制器
  CameraController? _controller;

  /// 状态
  MSX_VideoStatus _status = MSX_VideoStatus.ready;

  /// 使用的摄像头方向
  CameraLensDirection _lensDirection = CameraLensDirection.front;

  /// 视频文件
  XFile? _videoFile;

  Timer? _recordTimer;
  int _seconds = 0;

  double? _uploadProgress;

  @override
  void initState() {
    // 必须在 super.initState() 之前完成字段赋值，因为 LifecycleMixin.initState 会同步触发 LifecycleEvent.push
    _status = widget.initialStatus ?? MSX_VideoStatus.ready;
    _seconds = widget.initialSeconds;
    if (widget.initialVideoPath != null) {
      _videoFile = XFile(widget.initialVideoPath!);
    }
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _stopRecordTimer();
    _controller?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        if (widget.autoInitCamera && _status == MSX_VideoStatus.ready) {
          WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
            if (!mounted) return;
            _initCamera();
          });
        }
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showVerifyCode =
        _status == MSX_VideoStatus.ready || _status == MSX_VideoStatus.recording;
    return PopScope(
      canPop:
          _status == MSX_VideoStatus.ready || _status == MSX_VideoStatus.success,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _giveUpVideoAndPop();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              _mainWidget(context),
              // 上下渐变暗化遮罩，确保白色数字与操作图标在亮色背景下保持可读性
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 220,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.65),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 180,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.65),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _topBar(context, showFlipCamera: showVerifyCode),
                    if (showVerifyCode) _verifyCodeOverlay(context),
                    const Spacer(),
                    _bottomControls(context),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 顶部操作栏：左侧关闭，录制/准备态右侧翻转摄像头
  Widget _topBar(BuildContext context, {required bool showFlipCamera}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          InkWell(
            key: const Key('kyc_video_close_button'),
            onTap: () {
              if (_giveUpVideoAndPop()) {
                context.popHybrid();
              }
            },
            borderRadius: BorderRadius.circular(20),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(Icons.close, color: Colors.white, size: 26),
            ),
          ),
          const Spacer(),
          if (showFlipCamera)
            InkWell(
              key: const Key('kyc_video_flip_camera_button'),
              onTap: _status == MSX_VideoStatus.ready ? _changeDirection : null,
              borderRadius: BorderRadius.circular(20),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.autorenew_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 上方数字验证码与念出数字提示
  Widget _verifyCodeOverlay(BuildContext context) {
    final spacedDigits = widget.verifyCode.split('').join('  ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              spacedDigits,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w600,
                letterSpacing: 4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.l10n().kyc_video_read_above_numbers,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  /// 主视图（全屏相机预览 / 全屏视频回放）
  Widget _mainWidget(BuildContext context) {
    switch (_status) {
      case MSX_VideoStatus.ready:
      case MSX_VideoStatus.recording:
        if (widget.previewPlaceholder != null) {
          return SizedBox.expand(child: widget.previewPlaceholder);
        }
        final controller = _controller;
        if (controller != null && controller.value.isInitialized) {
          final previewSize = controller.value.previewSize;
          if (previewSize != null &&
              previewSize.width > 0 &&
              previewSize.height > 0) {
            return SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  // 相机原始尺寸为横屏宽高，竖屏预览时对调宽高以保持正确比例
                  width: previewSize.height,
                  height: previewSize.width,
                  child: CameraPreview(controller),
                ),
              ),
            );
          }
          return Center(child: CameraPreview(controller));
        }
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      case MSX_VideoStatus.recorded:
      case MSX_VideoStatus.uploading:
      case MSX_VideoStatus.failure:
      case MSX_VideoStatus.success:
        final filePath = _videoFile?.path;
        if (filePath != null || widget.previewPlaceholder != null) {
          return MSX_VideoPlayerWidget(
            filePath: filePath ?? '',
            previewPlaceholder: widget.previewPlaceholder,
          );
        }
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
    }
  }

  /// 底部控制区（准备态 / 录制中 / 录制完成 / 上传中）
  Widget _bottomControls(BuildContext context) {
    switch (_status) {
      case MSX_VideoStatus.ready:
        return Center(
          child: InkWell(
            key: const Key('kyc_video_record_button'),
            onTap: _startOrStopRecording,
            borderRadius: BorderRadius.circular(36),
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: MSXJCBaseColor.red4,
                ),
              ),
            ),
          ),
        );
      case MSX_VideoStatus.recording:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _formattedSeconds(),
              key: const Key('kyc_video_timer_text'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              key: const Key('kyc_video_stop_button'),
              onTap: _startOrStopRecording,
              borderRadius: BorderRadius.circular(36),
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: MSXJCBaseColor.red4,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ],
        );
      case MSX_VideoStatus.recorded:
      case MSX_VideoStatus.failure:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Expanded(
                child: MSXRoundedButton(
                  context.l10n().advanced_anew_video,
                  height: 48,
                  borderRadius: 24,
                  backgroundColor: Colors.white,
                  textColor: const Color(0xFF111214),
                  onPressed: () {
                    _seconds = 0;
                    _uploadProgress = null;
                    setState(() {
                      _status = MSX_VideoStatus.ready;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: MSXRoundedButton(
                  context.l10n().upload_video,
                  height: 48,
                  borderRadius: 24,
                  backgroundColor: MSXJCBaseColor.green4,
                  textColor: Colors.white,
                  onPressed: _onUploadPressed,
                ),
              ),
            ],
          ),
        );
      case MSX_VideoStatus.uploading:
      case MSX_VideoStatus.success:
        return Center(
          child: MSXProgressWidget(
            size: 60,
            progress: _uploadProgress,
          ),
        );
    }
  }

  String _formattedSeconds() {
    return '00:${_seconds < 10 ? '0$_seconds' : _seconds.toString()}';
  }

  void _onUploadPressed() {
    final filePath = _videoFile?.path;
    if (filePath == null || filePath.isEmpty) return;
    if (widget.returnLocalFile) {
      context.pop(filePath);
      return;
    }
    setState(() {
      _status = MSX_VideoStatus.uploading;
    });
    _repository
        .upLoadFile(
      filePath: filePath,
      onSendProgress: (count, total) {
        if (!mounted || total <= 0) return;
        setState(() {
          _uploadProgress = count / total;
        });
      },
    )
        .then((value) {
      if (!mounted) return;
      final url = value;
      if (url != null) {
        XCMToast.success(context.l10n().uploaded);
        _status = MSX_VideoStatus.success;
        // 通过pop的方式把值传给上一界面
        context.pop(url);
      }
    }).onError((error, stackTrace) {
      if (!mounted) return;
      XCMToast.warning(context.l10n().network_error_and_retry);
      setState(() {
        _status = MSX_VideoStatus.failure;
      });
      logger.e(error.toString());
    });
  }

  /// 放弃视频
  bool _giveUpVideoAndPop() {
    if (_status != MSX_VideoStatus.ready && _status != MSX_VideoStatus.success) {
      showBasicDialog(
        context: context,
        title: context.l10n().jc_reminder,
        content: context.l10n().file_is_finish_video,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().jc_sure,
        positiveOnPressed: () {
          final path = _videoFile?.path;
          if (path != null && path.isNotEmpty) {
            try {
              final file = File(path);
              if (file.existsSync()) {
                file.deleteSync();
              }
            } catch (e) {
              logger.e(e.toString());
            }
          }
          // 关闭弹窗
          context.pop();
          // 退出界面
          context.popHybrid();
        },
      );
      return false;
    }
    return true;
  }

  // region Recording
  /// 权限检测
  void _checkPermission(VoidCallback onPass) {
    MSXJCPermission.camera.check(context, onPass: () {
      MSXJCPermission.microphone.check(context, onPass: onPass, onCancel: () {
        // 关闭弹窗
        context.pop();
        // 退出界面
        context.popHybrid();
      });
    }, onCancel: () {
      // 关闭弹窗
      context.pop();
      // 退出界面
      context.popHybrid();
    });
  }

  /// 初始化相机
  void _initCamera() {
    _checkPermission(() async {
      final cameras = await availableCameras();
      if (!mounted) return;
      // 优先使用前置摄像头
      _lensDirection = CameraLensDirection.front;
      var targetCamera = cameras.firstWhereOrNull(
          (element) => element.lensDirection == CameraLensDirection.front);
      // 否则使用后置摄像头
      if (targetCamera == null) {
        _lensDirection = CameraLensDirection.back;
        targetCamera = cameras.firstWhereOrNull(
            (element) => element.lensDirection == CameraLensDirection.back);
      }
      if (targetCamera == null) return;
      _cameras = cameras;

      _controller = CameraController(
        targetCamera,
        ResolutionPreset.medium,
        // imageFormatGroup: ImageFormatGroup.jpeg,
      );
      setState(() {});
      await _controller?.initialize();
      if (!mounted) return;
      setState(() {});
    });
  }

  /// 切换摄像头方向
  void _changeDirection() async {
    final cameras = _cameras;
    if (cameras == null) return;
    CameraDescription? targetCamera;
    switch (_lensDirection) {
      case CameraLensDirection.front:
        _lensDirection = CameraLensDirection.back;
        targetCamera = cameras.firstWhereOrNull(
            (element) => element.lensDirection == CameraLensDirection.back);
        break;
      case CameraLensDirection.back:
        _lensDirection = CameraLensDirection.front;
        targetCamera = cameras.firstWhereOrNull(
            (element) => element.lensDirection == CameraLensDirection.front);
        break;
      case CameraLensDirection.external:
        break;
    }
    if (targetCamera == null) return;

    /// 先释放上一个控制器
    await _controller?.dispose();
    _controller = null;

    /// 重新初始化
    _controller = CameraController(
      targetCamera,
      ResolutionPreset.high,
    );
    if (!mounted) return;
    setState(() {});
    await _controller?.initialize();
    if (!mounted) return;
    setState(() {});
  }

  /// 开始/停止 视频录制
  void _startOrStopRecording() async {
    final controller = _controller;
    if (controller == null) return;

    if (!controller.value.isRecordingVideo) {
      // 没有在录制就开始录制
      MSXLoading.show();
      await controller.startVideoRecording();
      MSXLoading.dismiss();
      _status = MSX_VideoStatus.recording;
      _startRecordTimer();
    } else {
      // 停止录制，并返回录制文件
      MSXLoading.show();
      _videoFile = await controller.stopVideoRecording();
      MSXLoading.dismiss();
      _status = MSX_VideoStatus.recorded;
      _stopRecordTimer();
    }
    if (!mounted) return;
    setState(() {});
  }

// endregion

  /// 开启定时器
  void _startRecordTimer() {
    setState(() {
      _seconds = 0;
    });
    _recordTimer ??= Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _seconds += 1;
      });
      if (_seconds >= 15) {
        _stopRecordTimer();
        _startOrStopRecording();
      }
    });
  }

  /// 关闭定时器
  void _stopRecordTimer() {
    if (_recordTimer != null) {
      _recordTimer?.cancel();
      _recordTimer = null;
    }
  }
}

class MSX_VideoPlayerWidget extends StatefulWidget {
  const MSX_VideoPlayerWidget({
    super.key,
    required this.filePath,
    this.previewPlaceholder,
  });

  final String filePath;

  /// 单测占位视图：不初始化原生视频播放器，直接展示全屏占位与播放按钮
  final Widget? previewPlaceholder;

  @override
  State<MSX_VideoPlayerWidget> createState() => MSX_VideoPlayerWidgetState();
}

class MSX_VideoPlayerWidgetState extends State<MSX_VideoPlayerWidget> {
  VideoPlayerController? _controller;
  VoidCallback? _controllerListener;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    if (widget.previewPlaceholder != null || widget.filePath.isEmpty) {
      return;
    }
    final controller = VideoPlayerController.file(File(widget.filePath));
    _controllerListener = () {
      if (!mounted) return;
      final bool isPlaying = controller.value.isPlaying;
      if (isPlaying != _isPlaying) {
        setState(() {
          _isPlaying = isPlaying;
        });
      }
    };
    controller.addListener(_controllerListener!);
    _controller = controller;
    controller.initialize().then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    if (_controllerListener != null) {
      _controller?.removeListener(_controllerListener!);
    }
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.previewPlaceholder != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.previewPlaceholder!,
          Center(child: _playButton()),
        ],
      );
    }
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    final size = controller.value.size;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (size.width > 0 && size.height > 0)
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: VideoPlayer(controller),
              ),
            )
          else
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
          if (!_isPlaying) Center(child: _playButton()),
        ],
      ),
    );
  }

  Widget _playButton() {
    return GestureDetector(
      key: const Key('kyc_video_play_button'),
      onTap: _togglePlayPause,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.45),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Colors.white,
          size: 36,
        ),
      ),
    );
  }

  Future<void> _togglePlayPause() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }
}
