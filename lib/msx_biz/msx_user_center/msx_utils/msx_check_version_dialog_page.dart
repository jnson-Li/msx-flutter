import 'dart:async';
import 'dart:io';

import 'package:app_installer/app_installer.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_app_version_model.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path/path.dart' as p;

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

int _activeCheckVersionDialogCount = 0;

/// 当前是否正在展示版本更新半屏弹窗（供营销资源位弹窗做优先级互斥避让）
bool get isCheckVersionDialogShowing => _activeCheckVersionDialogCount > 0;

void showCheckVersionDialog(
    BuildContext context, MSXAppVersionModel appVersionModel) {
  _activeCheckVersionDialogCount++;
  try {
    showModalBottomSheet(
      isDismissible: appVersionModel.alertType == 0 ? false : true,
      enableDrag: false,
      isScrollControlled: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return PopScope(
            canPop: appVersionModel.alertType == 0 ? false : true,
            child: MSXCheckVersionDialogPage(appVersionModel));
      },
    ).whenComplete(() {
      if (_activeCheckVersionDialogCount > 0) {
        _activeCheckVersionDialogCount--;
      }
    });
  } catch (_) {
    if (_activeCheckVersionDialogCount > 0) {
      _activeCheckVersionDialogCount--;
    }
    rethrow;
  }
}

class MSXCheckVersionDialogPage extends ConsumerStatefulWidget {
  final MSXAppVersionModel appVersionModel;

  const MSXCheckVersionDialogPage(this.appVersionModel, {Key? key})
      : super(key: key);

  @override
  ConsumerState<MSXCheckVersionDialogPage> createState() =>
      MSXCheckVersionDialogPageState();
}

class MSXCheckVersionDialogPageState
    extends ConsumerState<MSXCheckVersionDialogPage> {
  DownloadTask? _currentDownloadTask;
  double _downloadProgress = 0;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    if (_currentDownloadTask != null) {
      FileDownloader().cancelTaskWithId(_currentDownloadTask!.taskId);
    }
    _currentDownloadTask = null;
    _isDownloading = false;
    _downloadProgress = 0;
    super.dispose();
  }

  /// 下载APK
  void _doDownload() async {
    if (_isDownloading) {
      return;
    }
    final connectivityResults = await Connectivity().checkConnectivity();
    final hasNetwork =
        connectivityResults.any((result) => result != ConnectivityResult.none);
    if (!mounted) {
      return;
    }
    if (!hasNetwork) {
      XCMToast.warning(context.l10n().http_server_error_toast);
      return;
    }
    final String downloadUrl = widget.appVersionModel.url ?? "";
    if (downloadUrl.isEmpty) {
      XCMToast.warning(context.l10n().http_server_error_toast);
      return;
    }

    final String fileName = 'msx_${widget.appVersionModel.version ?? ''}.apk';
    final task = DownloadTask(
      url: downloadUrl,
      filename: fileName,
      baseDirectory: BaseDirectory.applicationSupport,
      directory: 'updates',
    );

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
      _currentDownloadTask = task;
    });

    try {
      // 下载前清理旧文件并确保目录存在
      try {
        final existingPath = await task.filePath();
        final parentDir = Directory(p.dirname(existingPath));
        if (!await parentDir.exists()) {
          await parentDir.create(recursive: true);
        }
        final existingFile = File(existingPath);
        if (await existingFile.exists()) {
          await existingFile.delete();
        }
      } catch (e) {
        logger.w('清理旧升级包失败: $e');
      }

      final TaskStatusUpdate result = await FileDownloader().download(
        task,
        onStatus: (s) {},
        onProgress: (p) {
          if (!mounted) {
            return;
          }
          setState(() {
            _downloadProgress = p;
          });
        },
        onElapsedTime: (d) {},
        elapsedTimeInterval: const Duration(seconds: 2),
      );

      if (!mounted) {
        return;
      }

      if (result.status == TaskStatus.complete) {
        final savedPath = await task.filePath();
        if (!mounted) {
          return;
        }
        try {
          XCMToast.warning(context.l10n().version_update_complete);
          AppInstaller.installApk(savedPath);
        } catch (e) {
          logger.e('安装更新 APK 失败: $e');
        }
      } else if (result.status != TaskStatus.canceled) {
        XCMToast.warning(context.l10n().c2c_upgrade_merchant_failure);
      } else {}
    } catch (e) {
      logger.e('下载更新包异常: $e');
      if (mounted) {
        XCMToast.warning(context.l10n().c2c_upgrade_merchant_failure);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _currentDownloadTask = null;
          _downloadProgress = 0;
        });
      } else {
        _isDownloading = false;
        _currentDownloadTask = null;
        _downloadProgress = 0;
      }
    }
  }

  /// 判断是否可以下载APK
  bool _canDownloadApk() {
    String downloadUrl = widget.appVersionModel.url ?? "";
    if (defaultTargetPlatform == TargetPlatform.android &&
        !MSXUserCenterRepository.usesGooglePlayVersionUpdates &&
        downloadUrl.isNotEmpty) {
      return true;
    }
    return false;
  }

  Future<void> _launchUpdateLink() async {
    final usesGooglePlay = MSXUserCenterRepository.usesGooglePlayVersionUpdates;
    if (usesGooglePlay || MSXUserCenterRepository.usesAppStoreVersionUpdates) {
      final storeUri = usesGooglePlay
          ? Uri.parse(MSXHostAppRepository.googlePlayUrl)
          : widget.appVersionModel.appStoreUpdateUri;
      if (storeUri == null) return;
      try {
        if (await launchUrl(storeUri, mode: LaunchMode.externalApplication)) {
          return;
        }
      } on PlatformException catch (error) {
        logger.w('打开应用商店更新页失败: ${error.code}');
      }
      if (mounted) {
        XCMToast.warning(context.l10n().xcard_application_open_failed);
      }
      return;
    }

    final rawUrl = widget.appVersionModel.url;
    if (rawUrl != null && rawUrl.isNotNullOrBlank) {
      final uri = Uri.tryParse(rawUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    /// 跳官网
    MSXStarterRepository().launchURL(
        '${MSXAppInfoManager().getScheme()}://${MSXLineSwitchManager().h5Host}/${MSXAppInfoManager().getWebLang()}/app');
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final containerWidth = screenSize.width - 32 * 2;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Center(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // 弹窗主卡片容器：白色/深色自适应圆角背景
            Container(
              width: containerWidth,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: const BorderRadius.all(
                  Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 顶部插图区域：居中展示版本升级火箭插图
                  Center(
                    child: Image.asset(
                      context.asset(
                        MsximageAsset.assetPngMsxUserUpgradePopupIcon,
                        noDark: true,
                      ),
                      width: 170,
                      height: 170,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 主标题展示：更新 App 提示
                  Text(
                    context.l10n().dialog_update_app_title,
                    style: context.cvColors().textFirst.s20W600,
                  ),
                  // 版本号信息展示
                  if (widget.appVersionModel.version != null &&
                      widget.appVersionModel.version!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'V${widget.appVersionModel.version}',
                      style: context.cvColors().textSecond.s14W400,
                    ),
                  ],
                  const SizedBox(height: 16),
                  // 更新内容小标题
                  Text(
                    context.l10n().dialog_update_content_title,
                    style: context.cvColors().textFirst.s14W500,
                  ),
                  const SizedBox(height: 8),
                  // 更新日志详情描述：优先展示后台配置说明，缺省时使用通用优化文案；使用约束框防止长日志造成弹窗溢出
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 120),
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: Text(
                        (widget.appVersionModel.description != null &&
                                widget.appVersionModel.description!
                                    .trim()
                                    .isNotEmpty)
                            ? widget.appVersionModel.description!
                            : context.l10n().dialog_update_default_desc,
                        style: context.cvColors().textSecond.s14W400,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // 操作按钮区域：完整实现滑块交互效果与功能
                  MSXSlideToUpdateButton(
                    text: context.l10n().dialog_update_slide_to_update,
                    isDownloading: _isDownloading,
                    downloadProgress: _downloadProgress,
                    onSlideSuccess: () {
                      // 防止抖动连点
                      EasyThrottle.throttle(
                        'do-download',
                        const Duration(milliseconds: 1000),
                        () {
                          if (_canDownloadApk()) {
                            _doDownload();
                          } else {
                            unawaited(_launchUpdateLink());
                          }
                        },
                      );
                    },
                  ),
                ],
              ),
            ),

            /// 强制升级不显示关闭按钮
            widget.appVersionModel.alertType != 0
                ? InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: SvgPicture.asset(
                        context.assetNoDark(MsximageAsset
                            .assetSvgMsxIconsIconDialogUpdateClose),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ]),
        ),
      ),
    );
  }
}

/// 滑动更新按钮组件：完整实现滑块拖拽交互、荧光绿进度填充与状态回弹
class MSXSlideToUpdateButton extends StatefulWidget {
  final String text;
  final bool isDownloading;
  final double downloadProgress;
  final VoidCallback onSlideSuccess;

  const MSXSlideToUpdateButton({
    super.key,
    required this.text,
    required this.isDownloading,
    required this.downloadProgress,
    required this.onSlideSuccess,
  });

  @override
  State<MSXSlideToUpdateButton> createState() => _MSXSlideToUpdateButtonState();
}

class _MSXSlideToUpdateButtonState extends State<MSXSlideToUpdateButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  Animation<double>? _anim;
  Timer? _autoResetTimer;
  double _dragRatio = 0.0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(() {
        if (_anim != null) {
          setState(() {
            _dragRatio = _anim!.value;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant MSXSlideToUpdateButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 下载结束或中止时平滑重置滑块状态至起点
    if (oldWidget.isDownloading && !widget.isDownloading) {
      _animateReset();
    }
  }

  @override
  void dispose() {
    _autoResetTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  /// 拖拽更新：实时更新滑块位移百分比
  void _onDragUpdate(DragUpdateDetails details, double maxDistance) {
    if (widget.isDownloading || maxDistance <= 0) return;
    setState(() {
      _dragRatio =
          (_dragRatio + details.primaryDelta! / maxDistance).clamp(0.0, 1.0);
    });
  }

  /// 拖拽结束：判断是否超过阈值触发升级或回弹重置
  void _onDragEnd(DragEndDetails details) {
    if (widget.isDownloading) return;
    if (_dragRatio >= 0.85) {
      _animateComplete();
    } else {
      _animateReset();
    }
  }

  /// 滑动成功：动画滑至终点并执行回调
  void _animateComplete() {
    _anim = Tween<double>(begin: _dragRatio, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.duration = const Duration(milliseconds: 120);
    _animController.forward(from: 0.0).then((_) {
      if (!mounted) return;
      HapticFeedback.lightImpact();
      widget.onSlideSuccess();
      // 若未进入下载流程（如跳转 AppStore/官网或网络检查未通过），延迟后自动平滑复位，保持滑块可用
      _autoResetTimer?.cancel();
      _autoResetTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted && !widget.isDownloading) {
          _animateReset();
        }
      });
    });
  }

  /// 回弹重置：将滑块平滑收缩恢复至初始位置
  void _animateReset() {
    if (!mounted) return;
    _anim = Tween<double>(begin: _dragRatio, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.duration = const Duration(milliseconds: 240);
    _animController.forward(from: 0.0);
  }

  /// 点击轻微向前弹跳提示可滑动
  void _nudgeHint() {
    if (_animController.isAnimating) return;
    _anim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.15), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 0.15, end: 0.0), weight: 60),
    ]).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeInOut));
    _animController.duration = const Duration(milliseconds: 300);
    _animController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        const totalHeight = 56.0;
        const thumbSize = 44.0;
        const thumbPadding = 6.0;
        final maxDistance = totalWidth - thumbSize - thumbPadding * 2;

        final effectiveRatio = widget.isDownloading ? 1.0 : _dragRatio;
        final thumbLeft = thumbPadding +
            (maxDistance > 0 ? maxDistance * effectiveRatio : 0.0);
        // 绿色填充宽度：起始于左侧，随拖拽向右平滑延伸；滑动至最右端时全量覆盖整条胶囊轨道
        final double greenWidth;
        if (effectiveRatio <= 0.0) {
          greenWidth = 0.0;
        } else if (effectiveRatio >= 1.0) {
          greenWidth = totalWidth;
        } else {
          final normalWidth = thumbLeft + thumbSize / 2;
          if (effectiveRatio < 0.8) {
            greenWidth = normalWidth;
          } else {
            final t = (effectiveRatio - 0.8) / 0.2;
            greenWidth = normalWidth + (totalWidth - normalWidth) * t;
          }
        }

        // 文字透明度随拖拽向右逐渐变淡消失，下载中保持常显展示进度百分比
        final textOpacity =
            widget.isDownloading ? 1.0 : (1.0 - effectiveRatio).clamp(0.0, 1.0);

        // 无障碍语义支持：为屏幕阅读器提供语义按钮与双击激活支持，屏蔽内部碎片化图形节点
        return Semantics(
          button: true,
          enabled: !widget.isDownloading,
          label: widget.text,
          excludeSemantics: true,
          onTap: widget.isDownloading ? null : _animateComplete,
          child: GestureDetector(
            onTap: () {
              if (widget.isDownloading) return;
              _nudgeHint();
            },
            onHorizontalDragStart: (_) {
              if (!widget.isDownloading) _animController.stop();
            },
            onHorizontalDragUpdate: (details) =>
                _onDragUpdate(details, maxDistance),
            onHorizontalDragEnd: _onDragEnd,
            onHorizontalDragCancel: _animateReset,
            child: Container(
              height: totalHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(totalHeight / 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(totalHeight / 2),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 荧光绿拖拽进度填充层：随着滑块拖动向右延伸
                    if (greenWidth > 0)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: greenWidth,
                        child: Container(
                          color: context.cvColors().primary,
                        ),
                      ),
                    // 中心提示文字：展示滑动更新提示或下载进度百分比
                    Center(
                      child: Opacity(
                        opacity: textOpacity,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: thumbSize + thumbPadding * 2),
                          child: Text(
                            widget.isDownloading
                                ? '${widget.text} (${(widget.downloadProgress * 100).clamp(0, 100).toStringAsFixed(0)}%)'
                                : widget.text,
                            style: context.cvColors().textFirst.s16W500,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    // 滑块圆形拖拽手柄：黑色圆底带向右白色箭头
                    Positioned(
                      left: thumbLeft,
                      child: Container(
                        width: thumbSize,
                        height: thumbSize,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1D1F24),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
