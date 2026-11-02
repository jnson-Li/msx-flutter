import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_dialog_page.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';

/// 图片 Provider 构造器签名（生产环境默认 CachedNetworkImageProvider，测试环境可注入 MemoryImage）
typedef MSXResourceImageProviderBuilder = ImageProvider Function(String url);

/// 全局单例营销弹窗协调器：
/// 保证全应用同一时刻最多展示 1 个资源位弹窗，并主动避让系统升级弹窗、生物识别启动锁及其他已打开的模态框
class MSXResourcePopupCoordinator {
  static final MSXResourcePopupCoordinator instance =
      MSXResourcePopupCoordinator();

  final bool Function() _hasBlockingSystemModal;
  bool _isShowingPopup = false;

  MSXResourcePopupCoordinator({
    bool Function()? hasBlockingSystemModal,
  }) : _hasBlockingSystemModal =
            hasBlockingSystemModal ?? _defaultHasBlockingSystemModal;

  /// 当前是否已有资源位弹窗正在展示
  bool get isShowingPopup => _isShowingPopup;

  /// 当前是否存在更高优先级的系统弹窗或锁屏遮罩
  bool get isBlockedBySystemModal => _hasBlockingSystemModal();

  static bool _defaultHasBlockingSystemModal() {
    return dialogObserver.isDialogShown ||
        isCheckVersionDialogShowing ||
        MSXLocalAuthManager().isLockActive;
  }

  /// 尝试弹出资源位弹窗：若已有弹窗在展示或存在高优系统模态框则静默放弃本次展示（不记曝光）
  Future<bool> presentPopup({
    BuildContext? hostContext,
    required MSXPopupResource popup,
    required bool isDark,
    required String? language,
    required VoidCallback onImpressionCommitted,
    required ValueChanged<String> onOpenUrl,
    ValueListenable<bool>? hostActiveListenable,
    Duration impressionThreshold = const Duration(milliseconds: 300),
    MSXResourceImageProviderBuilder? imageProviderBuilder,
  }) async {
    if (_isShowingPopup || isBlockedBySystemModal) {
      return false;
    }

    final targetContext = (hostContext != null && hostContext.mounted)
        ? hostContext
        : Global.navigatorKey.currentContext;
    if (targetContext == null || !targetContext.mounted) {
      return false;
    }

    _isShowingPopup = true;
    try {
      await showGeneralDialog<void>(
        context: targetContext,
        useRootNavigator: true,
        barrierDismissible: false,
        barrierLabel: 'msx_resource_popup',
        barrierColor: const Color(0x99000000),
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (dialogContext, animation, secondaryAnimation) {
          return MSXResourcePopupDialog(
            popup: popup,
            isDark: isDark,
            language: language,
            onImpressionCommitted: onImpressionCommitted,
            onOpenUrl: onOpenUrl,
            hostActiveListenable: hostActiveListenable,
            impressionThreshold: impressionThreshold,
            imageProviderBuilder: imageProviderBuilder,
          );
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      );
      return true;
    } catch (error) {
      logger.w(
        '[MSXResourcePopupCoordinator] presentPopup failed: '
        '${error.runtimeType}',
      );
      return false;
    } finally {
      _isShowingPopup = false;
    }
  }
}

/// 站内资源位弹窗组件：
/// 同时支持 `contentMode = 2`（全图海报模式，文字与按钮直接绘制于海报图上）与 `contentMode = 1`（图文卡片模式），
/// 内置 300ms 前台顶层真实曝光计时器，退后台或被覆盖时自动暂停/取消虚假曝光。
class MSXResourcePopupDialog extends StatefulWidget {
  final MSXPopupResource popup;
  final bool isDark;
  final String? language;
  final VoidCallback onImpressionCommitted;
  final ValueChanged<String> onOpenUrl;
  final ValueListenable<bool>? hostActiveListenable;
  final Duration impressionThreshold;
  final MSXResourceImageProviderBuilder? imageProviderBuilder;

  const MSXResourcePopupDialog({
    super.key,
    required this.popup,
    required this.isDark,
    required this.language,
    required this.onImpressionCommitted,
    required this.onOpenUrl,
    this.hostActiveListenable,
    this.impressionThreshold = const Duration(milliseconds: 300),
    this.imageProviderBuilder,
  });

  @override
  State<MSXResourcePopupDialog> createState() => _MSXResourcePopupDialogState();
}

class _MSXResourcePopupDialogState extends State<MSXResourcePopupDialog>
    with WidgetsBindingObserver {
  static const double _kDefaultPosterAspectRatio = 320.0 / 400.0;

  Timer? _impressionTimer;
  bool _impressionCommitted = false;
  bool _isClosing = false;
  AppLifecycleState _appLifecycleState = AppLifecycleState.resumed;

  ImageStream? _posterStream;
  ImageStreamListener? _posterStreamListener;
  double _posterAspectRatio = _kDefaultPosterAspectRatio;

  String get _resolvedIconUrl => resolvePopupResourceIcon(
        widget.popup,
        isDark: widget.isDark,
        language: widget.language,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final currentLifecycle = WidgetsBinding.instance.lifecycleState;
    if (currentLifecycle != null) {
      _appLifecycleState = currentLifecycle;
    }
    widget.hostActiveListenable?.addListener(_onHostActiveChanged);

    if (widget.popup.contentMode == MSXPopupContentMode.image) {
      _resolvePosterDimensions();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncImpressionTimer();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 路由栈焦点变化（如顶层覆盖新弹窗或恢复顶层）时同步启停 300ms 真实曝光计时器
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncImpressionTimer();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLifecycleState = state;
    _syncImpressionTimer();
  }

  void _onHostActiveChanged() {
    if (!mounted) return;
    final hostActive = widget.hostActiveListenable?.value ?? true;
    if (!hostActive && !_impressionCommitted) {
      // 宿主 Tab 在满 300ms 曝光前切走或被新页面压栈时，取消计时并静默收起弹窗，不计入已曝光
      _cancelImpressionTimer();
      _closeDialogSilently();
      return;
    }
    _syncImpressionTimer();
  }

  /// 监听海报原图尺寸以动态适配全图模式宽高比，防止不同活动海报被硬裁剪或产生白边
  void _resolvePosterDimensions() {
    final url = _resolvedIconUrl;
    if (url.isEmpty) return;

    try {
      final provider = _buildImageProvider(url);
      final stream = provider.resolve(ImageConfiguration.empty);
      final listener = ImageStreamListener(
        (ImageInfo info, bool synchronousCall) {
          final width = info.image.width;
          final height = info.image.height;
          if (width > 0 && height > 0 && mounted) {
            final ratio = width / height;
            if ((ratio - _posterAspectRatio).abs() > 0.01) {
              setState(() {
                _posterAspectRatio = ratio.clamp(0.45, 2.2);
              });
            }
          }
        },
        onError: (Object error, StackTrace? stackTrace) {
          logger.w(
            '[MSXResourcePopupDialog] decode poster dimension failed: '
            '${error.runtimeType}',
          );
        },
      );
      _posterStream = stream;
      _posterStreamListener = listener;
      stream.addListener(listener);
    } catch (error) {
      logger.w(
        '[MSXResourcePopupDialog] resolve poster provider failed: '
        '${error.runtimeType}',
      );
    }
  }

  ImageProvider _buildImageProvider(String url) {
    final customBuilder = widget.imageProviderBuilder;
    if (customBuilder != null) {
      return customBuilder(url);
    }
    return CachedNetworkImageProvider(url);
  }

  /// 同步 300ms 真实曝光计时器：
  /// 仅当应用处于前台 resumed、当前弹窗位于路由栈最顶层且宿主 Tab 仍处于激活态时计时
  void _syncImpressionTimer() {
    if (!mounted || _impressionCommitted || _isClosing) {
      _cancelImpressionTimer();
      return;
    }

    final isAppForeground = _appLifecycleState == AppLifecycleState.resumed;
    final isTopRoute = ModalRoute.of(context)?.isCurrent ?? true;
    final isHostActive = widget.hostActiveListenable?.value ?? true;

    if (isAppForeground && isTopRoute && isHostActive) {
      _impressionTimer ??= Timer(widget.impressionThreshold, _commitImpression);
    } else {
      _cancelImpressionTimer();
    }
  }

  void _cancelImpressionTimer() {
    _impressionTimer?.cancel();
    _impressionTimer = null;
  }

  void _commitImpression() {
    if (_impressionCommitted) return;
    _impressionCommitted = true;
    _cancelImpressionTimer();
    widget.onImpressionCommitted();
  }

  void _handleUserClose() {
    if (_isClosing) return;
    _commitImpression();
    _closeDialogSilently();
  }

  void _handleActionTap() {
    if (_isClosing) return;
    _commitImpression();
    final targetUrl = widget.popup.appUrl;
    _closeDialogSilently();
    if (targetUrl.trim().isNotEmpty) {
      widget.onOpenUrl(targetUrl);
    }
  }

  void _closeDialogSilently() {
    if (_isClosing || !mounted) return;
    _isClosing = true;
    _cancelImpressionTimer();
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  void dispose() {
    _cancelImpressionTimer();
    widget.hostActiveListenable?.removeListener(_onHostActiveChanged);
    WidgetsBinding.instance.removeObserver(this);
    if (_posterStream != null && _posterStreamListener != null) {
      _posterStream!.removeListener(_posterStreamListener!);
    }
    _posterStream = null;
    _posterStreamListener = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final cardWidth = math.min(320.0, screenSize.width * 0.92);
    final maxPosterHeight = screenSize.height * 0.72;

    // 弹窗整体外层骨架：全屏半透明遮罩点击可关闭，主体居中展示圆角内容区与下方 20pt 圆形关闭按钮
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop && !_isClosing) {
          _commitImpression();
        }
      },
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey<String>('msx_resource_popup_backdrop'),
                behavior: HitTestBehavior.opaque,
                onTap: _handleUserClose,
                child: const SizedBox.expand(),
              ),
            ),
            SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  widget.popup.contentMode == MSXPopupContentMode.image
                      ? _buildPosterCard(
                          cardWidth: cardWidth,
                          maxPosterHeight: maxPosterHeight,
                        )
                      : _buildRichCard(
                          context: context,
                          cardWidth: cardWidth,
                          screenHeight: screenSize.height,
                        ),
                  const SizedBox(height: 20),
                  _buildCloseButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 全图海报模式（contentMode = 2）：文案与按钮直接绘制于海报图上，整张圆角海报可点击触发跳转
  Widget _buildPosterCard({
    required double cardWidth,
    required double maxPosterHeight,
  }) {
    final iconUrl = _resolvedIconUrl;
    final idealHeight = cardWidth / _posterAspectRatio;
    final constrainedHeight = math.min(idealHeight, maxPosterHeight);
    final effectiveWidth = constrainedHeight * _posterAspectRatio;

    return GestureDetector(
      key: const ValueKey<String>('msx_resource_popup_poster_tap'),
      behavior: HitTestBehavior.opaque,
      onTap: _handleActionTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: cardWidth,
            maxHeight: maxPosterHeight,
          ),
          child: SizedBox(
            width: effectiveWidth,
            height: constrainedHeight,
            child: _buildNetworkOrCustomImage(
              url: iconUrl,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }

  /// 图文卡片模式（contentMode = 1）：展示顶部 140x140 插画、居中标题、可滚动正文及荧光绿胶囊主按钮
  Widget _buildRichCard({
    required BuildContext context,
    required double cardWidth,
    required double screenHeight,
  }) {
    final useDarkSurface = widget.isDark && widget.popup.darkMode;
    final surfaceColor =
        useDarkSurface ? const Color(0xFF141415) : const Color(0xFFFFFFFF);
    final titleColor =
        useDarkSurface ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final contentColor =
        useDarkSurface ? const Color(0xE6FFFFFF) : const Color(0xFF383838);

    final iconUrl = _resolvedIconUrl;
    final title =
        resolveLocalizedResourceText(widget.popup.titles, widget.language);
    final content =
        resolveLocalizedResourceText(widget.popup.contents, widget.language);
    final rawButtonText =
        resolveLocalizedResourceText(widget.popup.buttonTexts, widget.language);
    final fallbackViewMore = Localizations.of<Lt>(context, Lt)?.view_more ?? '';
    final buttonLabel =
        rawButtonText.isNotEmpty ? rawButtonText : fallbackViewMore;

    return Container(
      key: const ValueKey<String>('msx_resource_popup_rich_card'),
      width: cardWidth,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (iconUrl.isNotEmpty) ...<Widget>[
            SizedBox(
              width: 140,
              height: 140,
              child: _buildNetworkOrCustomImage(
                url: iconUrl,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (title.isNotEmpty) ...<Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: titleColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 26 / 18,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (content.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: screenHeight * 0.28),
              child: SingleChildScrollView(
                child: Text(
                  content,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: contentColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    height: 22 / 14,
                  ),
                ),
              ),
            ),
          if (buttonLabel.isNotEmpty ||
              widget.popup.appUrl.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            GestureDetector(
              key: const ValueKey<String>('msx_resource_popup_cta_button'),
              behavior: HitTestBehavior.opaque,
              onTap: _handleActionTap,
              child: Container(
                width: double.infinity,
                height: 44,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFBCFF2F),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  buttonLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF000000),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 弹窗底部居中圆形关闭按钮（44x44 触控热区包裹 28x28 半透明圆环关闭图标）
  Widget _buildCloseButton() {
    return GestureDetector(
      key: const ValueKey<String>('msx_resource_popup_close_button'),
      behavior: HitTestBehavior.opaque,
      onTap: _handleUserClose,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x80383838),
              border: Border.all(
                color: const Color(0x66FFFFFF),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.close_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNetworkOrCustomImage({
    required String url,
    required BoxFit fit,
  }) {
    if (url.isEmpty) {
      return const SizedBox.shrink();
    }
    final customBuilder = widget.imageProviderBuilder;
    if (customBuilder != null) {
      return Image(
        image: customBuilder(url),
        fit: fit,
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 150),
      errorWidget: (context, failedUrl, error) => const SizedBox.shrink(),
    );
  }
}
