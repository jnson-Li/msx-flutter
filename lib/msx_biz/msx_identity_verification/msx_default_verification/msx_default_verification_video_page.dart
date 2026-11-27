import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_progress_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:video_player/video_player.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/generated/jc_assets.dart';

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
  });

  final String verifyCode;

  /// 是否在录制确认后直接回传本地视频路径（由照片/证件页统一发起上传）
  final bool returnLocalFile;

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
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _controller?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
          _showVideoTipDialog(
            context,
            onConfirm: () {
              _initCamera();
            },
          );
        });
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
    return PopScope(
      canPop: _status == MSX_VideoStatus.ready,
      onPopInvoked: (didPop) {
        _giveUpVideoAndPop();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().upload_auth_video,
          onWillPop: _giveUpVideoAndPop,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topWidget(context),
            Expanded(
              child: Container(
                color: Colors.black,
                child: _mainWidget(context),
              ),
            ),
            _bottomWidget(context),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  /// 头部
  Widget _topWidget(BuildContext context) {
    return Container(
      height: 80,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n().advanced_hint_number,
            textAlign: TextAlign.center,
            style: context
                .h8()
                .copyWith(color: context.cvColors().textFirst),
          ),
          const SizedBox(height: 10),
          Text(
            widget.verifyCode,
            style: context.display3().copyWith(color: context.cvColors().main),
          ),
        ],
      ),
    );
  }

  /// 主视图
  Widget _mainWidget(BuildContext context) {
    switch (_status) {
      case MSX_VideoStatus.ready:
      case MSX_VideoStatus.recording:
        final controller = _controller;
        if (controller != null && controller.value.isInitialized) {
          return Stack(
            children: [
              Center(
                child: CameraPreview(controller),
              ),
              Positioned(
                left: 0,
                bottom: 0,
                right: 0,
                child: Visibility(
                  visible: _status == MSX_VideoStatus.recording,
                  child: LinearProgressIndicator(
                    value: _seconds / 15,
                    backgroundColor: context.cvColors().inputBackground,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(context.cvColors().main),
                  ),
                ),
              ),
            ],
          );
        } else {
          return Center(
            child: CircularProgressIndicator(
              color: context.cvColors().main,
            ),
          );
        }
      case MSX_VideoStatus.recorded:
      case MSX_VideoStatus.uploading:
      case MSX_VideoStatus.failure:
      case MSX_VideoStatus.success:
        final filePath = _videoFile?.path;
        if (filePath != null) {
          return MSX_VideoPlayerWidget(
            filePath: filePath,
            onPlaySeconds: (seconds) {
              setState(() {
                _seconds = seconds;
              });
            },
          );
        } else {
          return Center(
            child: CircularProgressIndicator(
              color: context.cvColors().main,
            ),
          );
        }
        break;
    }
  }

  /// 底部
  Widget _bottomWidget(BuildContext context) {
    Widget actionWidget;
    switch (_status) {
      case MSX_VideoStatus.ready:
        actionWidget = Row(
          children: [
            const Expanded(child: SizedBox()),
            Expanded(
              child: Container(
                alignment: Alignment.center,
                child: InkWell(
                  onTap: _startOrStopRecording,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIdentityVideoIco,
                        noDark: true),
                    width: 60,
                    height: 60,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: _changeDirection,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIdentityCamera),
                    width: 34,
                    height: 34,
                  ),
                ),
              ),
            ),
          ],
        );
        break;
      case MSX_VideoStatus.recording:
        actionWidget = Container(
          alignment: Alignment.center,
          child: InkWell(
            onTap: _startOrStopRecording,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIdentityVideoStop,
                  noDark: true),
              width: 60,
              height: 60,
            ),
          ),
        );
        break;
      case MSX_VideoStatus.recorded:
      case MSX_VideoStatus.failure:
        // 录制完成/上传失败底部操作栏：重新录制与上传视频按钮统一使用全圆角胶囊与明暗反色样式（浅色黑底白字、深色白底黑字）
        actionWidget = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Row(
            children: [
              Expanded(
                child: MSXRoundedButton(
                  context.l10n().advanced_anew_video,
                  height: 50,
                  borderRadius: 25,
                  backgroundColor: context.cvColors().bgInversePrimary,
                  textColor: context.cvColors().textInverseMain,
                  onPressed: () {
                    _seconds = 0;
                    _uploadProgress = null;
                    setState(() {
                      _status = MSX_VideoStatus.ready;
                    });
                  },
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: MSXRoundedButton(
                  context.l10n().upload_video,
                  height: 50,
                  borderRadius: 25,
                  backgroundColor: context.cvColors().bgInversePrimary,
                  textColor: context.cvColors().textInverseMain,
                  onPressed: () {
                    final filePath = _videoFile?.path;
                    if (filePath == null) return;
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
                        setState(() {
                          _uploadProgress = count / total;
                        });
                      },
                    )
                        .then((value) {
                      final url = value;
                      if (url != null) {
                        XCMToast.success(context.l10n().uploaded);
                        _status = MSX_VideoStatus.success;
                        // 通过pop的方式把值传给上一界面
                        context.pop(url);
                      }
                    }).onError((error, stackTrace) {
                      XCMToast.warning(context.l10n().network_error_and_retry);
                      setState(() {
                        _status = MSX_VideoStatus.failure;
                      });
                      logger.e(error.toString());
                    });
                  },
                ),
              ),
            ],
          ),
        );
        break;
      case MSX_VideoStatus.uploading:
      case MSX_VideoStatus.success:
        actionWidget = Container(
          alignment: Alignment.center,
          child: MSXProgressWidget(
            size: 60,
            progress: _uploadProgress,
          ),
        );
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      height: 150,
      child: Column(
        children: [
          const SizedBox(height: 15),
          Text(
            '00:${_seconds < 10 ? '0$_seconds' : _seconds.toString()}',
            style: context.h3(),
          ),
          const SizedBox(height: 20),
          actionWidget,
        ],
      ),
    );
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
          if (path != null) Directory(path).delete();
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
    setState(() {});
    await _controller?.initialize();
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

/// 视频录制提示
Future<dynamic> _showVideoTipDialog(BuildContext context,
    {VoidCallback? onConfirm}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 47),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxIdentityVerificationVideoTip),
                    ),
                    const SizedBox(height: 25),
                    Text(
                      context.l10n().advanced_hint,
                      style: context.h3().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                    const SizedBox(height: 30),
                    // 开始录制按钮：遵循明暗反色主按钮样式（浅色黑底白字、深色白底黑字）
                    MSXRoundedButton(
                      context.l10n().start_recording,
                      height: 48,
                      borderRadius: 24,
                      backgroundColor: context.cvColors().bgInversePrimary,
                      textColor: context.cvColors().textInverseMain,
                      onPressed: () {
                        context.popHybrid();
                        onConfirm?.call();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 45),
              InkWell(
                onTap: () {
                  context.popHybrid();
                  onConfirm?.call();
                },
                child: Image.asset(
                  context.asset(MsximageAsset.assetPngMsxHomeClose, noDark: true),
                  width: 40,
                  height: 40,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class MSX_VideoPlayerWidget extends StatefulWidget {
  const MSX_VideoPlayerWidget({required this.filePath, this.onPlaySeconds});

  final String filePath;

  final ValueChanged<int>? onPlaySeconds;

  @override
  State<MSX_VideoPlayerWidget> createState() => MSX_VideoPlayerWidgetState();
}

class MSX_VideoPlayerWidgetState extends State<MSX_VideoPlayerWidget> {
  late VideoPlayerController _controller;

  bool _isPlaying = false;

  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.filePath))
      ..addListener(() {
        final bool isPlaying = _controller.value.isPlaying;
        if (isPlaying != _isPlaying) {
          setState(() {
            _isPlaying = isPlaying;
          });
        }
        setState(() {
          _progress = _controller.value.position.inSeconds /
              _controller.value.duration.inSeconds;
        });
        widget.onPlaySeconds?.call(_controller.value.position.inSeconds);
      })
      ..initialize().then((value) {
        setState(() {});
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: _controller.value.isInitialized
              ? Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: VideoPlayer(_controller),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      bottom: 0,
                      right: 0,
                      child: Center(
                        child: Visibility(
                          visible: _isPlaying == false,
                          child: InkWell(
                            onTap: _onPlay,
                            child: Image.asset(
                              context.asset(
                                  MsximageAsset.assetPngMsxIdentityVideoPlay,
                                  noDark: true),
                              width: 60,
                              height: 60,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : CircularProgressIndicator(
                  color: context.cvColors().main,
                ),
        ),
        Positioned(
          left: 0,
          bottom: 0,
          right: 0,
          child: LinearProgressIndicator(
            value: _progress,
            backgroundColor: context.cvColors().inputBackground,
            valueColor: AlwaysStoppedAnimation<Color>(context.cvColors().main),
          ),
        ),
      ],
    );
  }

  _onPlay() async {
    if (_controller.value.isPlaying == false) {
      await _controller.play();
    }
  }
}
