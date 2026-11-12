import 'dart:async';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';

/// XCard B2C 开卡实名申请审核结果页（对齐设计稿 `审核中 · APP.png`、`审核未通过 · APP.png`、`审核通过 · APP.png` 与 Web `result.jsx`）
///
/// 审核未通过状态使用设计规范指定的 72x72 `error.svg`（[MSXXCardOpenCardStrings.rejectedSvg]），
/// 并在 `reviewing` 状态下以 5 秒间隔轮询 `POST /api/xcard/card/v2/b2c-auth-status`，到达终态或组件销毁时立即释放定时器。
class MSXXCardOpenCardResultPage extends StatefulWidget {
  static const String routePath = '/xcard/open-card/result';
  static const String simpleBindRoutePath = '/xcard/simple-bind';

  /// 绑卡与开卡流程中的中间路由集合，返回首页时需一并出栈以对齐 Web `navigate('/xcard', { replace: true })`
  static const Set<String> _intermediateBindRoutePaths = <String>{
    '/xcard/open-card/result',
    '/xcard/open-card',
    '/xcard/simple-bind',
    '/xcard/bind-card',
    '/xcard/apply-card',
  };

  /// 刷新常驻 `MSXXcardController` 卡列表并清空绑卡/开卡中间路由栈，直接回到 XCard 首页
  static void popXCardBindFlowToHome(
    BuildContext context, {
    bool resetToFirstCard = true,
  }) {
    MSXXcardController.notifyBindFlowUpdated(
      resetToFirstCard: resetToFirstCard,
    );

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
        while (router.canPop()) {
          final matches = router.routerDelegate.currentConfiguration.matches;
          if (matches.isEmpty) break;
          final lastRoute = matches.last.route;
          final topPath =
              lastRoute is GoRoute ? lastRoute.path : matches.last.subloc;
          if (!_intermediateBindRoutePaths.contains(topPath)) {
            break;
          }
          router.pop();
        }
      } else {
        // 无可出栈历史（如深链或替换根栈直达结果页）时，切至 XCard 底部 Tab 并导航回首页
        eventBus.fire(const MSXXcardTabSelectEvent(), sticky: true);
        router.go('/');
      }
      return;
    }

    final nav = Navigator.maybeOf(context);
    if (nav != null && nav.canPop()) {
      nav.pop();
      nav.popUntil((route) {
        final routeName = route.settings.name;
        return route.isFirst ||
            routeName == null ||
            !_intermediateBindRoutePaths.contains(routeName);
      });
    }
  }

  final String? initialCardNumber;
  final String? initialCardId;
  final String initialStatus;
  final String initialReason;
  final MSXXCardRepository? repository;
  final Duration pollInterval;
  final void Function(String cardNumber)? onResubmit;
  final VoidCallback? onBackHome;

  const MSXXCardOpenCardResultPage({
    super.key,
    this.initialCardNumber,
    this.initialCardId,
    this.initialStatus = 'reviewing',
    this.initialReason = '',
    this.repository,
    this.pollInterval = const Duration(seconds: 5),
    this.onResubmit,
    this.onBackHome,
  });

  @override
  State<MSXXCardOpenCardResultPage> createState() =>
      _MSXXCardOpenCardResultPageState();
}

class _MSXXCardOpenCardResultPageState
    extends State<MSXXCardOpenCardResultPage> {
  late final MSXXCardRepository _repository;
  late String _cardNumber;
  late String _cardId;
  late String _status;
  late String _reason;
  Timer? _pollTimer;
  bool _isPollingRequestInFlight = false;

  static final RegExp _plainCardDigitsRegExp = RegExp(r'^\d{16}$');
  static final RegExp _numericIdRegExp = RegExp(r'^\d+$');

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MSXXCardRepository();
    _cardNumber = (widget.initialCardNumber ?? '').trim();
    _cardId = (widget.initialCardId ?? '').trim();
    _status = _normalizeStatus(widget.initialStatus);
    _reason = widget.initialReason.trim();

    final args = Get.arguments;
    if (args is Map) {
      final argCard = (args['cardNumber'] ?? '').toString().trim();
      final argId = (args['cardId'] ?? args['id'] ?? '').toString().trim();
      final argStatus = (args['status'] ?? '').toString().trim();
      final argReason = (args['reason'] ?? '').toString().trim();
      if (_cardNumber.isEmpty && argCard.isNotEmpty) {
        _cardNumber = argCard;
      }
      if (_cardId.isEmpty && argId.isNotEmpty) {
        _cardId = argId;
      }
      if (argStatus.isNotEmpty) {
        _status = _normalizeStatus(argStatus);
      }
      if (argReason.isNotEmpty) {
        _reason = argReason;
      }
    }

    if (_buildAuthPayload() != null) {
      _fetchB2cAuthStatus();
      _startPollingIfNeeded();
    }
  }

  @override
  void dispose() {
    _stopPolling();
    super.dispose();
  }

  /// 组装 `b2c-auth-status` 查询入参（严格对齐 Web `result.jsx` `authPayload`）：
  /// 1. 仅当卡号为 16 位纯数字明文时传 `{'cardNumber': ...}`；
  /// 2. 否则按卡片 `id` 传 `{'id': ...}`（数字字符串转为 `int`），绝不上传含 `*` 的脱敏掩码卡号。
  Map<String, dynamic>? _buildAuthPayload() {
    final cleanCard = _cardNumber.replaceAll(' ', '');
    if (_plainCardDigitsRegExp.hasMatch(cleanCard)) {
      return <String, dynamic>{'cardNumber': cleanCard};
    }
    if (_cardId.isNotEmpty) {
      return <String, dynamic>{
        'id': _numericIdRegExp.hasMatch(_cardId)
            ? (int.tryParse(_cardId) ?? _cardId)
            : _cardId,
      };
    }
    if (cleanCard.isNotEmpty && !cleanCard.contains('*')) {
      return <String, dynamic>{
        'id': _numericIdRegExp.hasMatch(cleanCard)
            ? (int.tryParse(cleanCard) ?? cleanCard)
            : cleanCard,
      };
    }
    return null;
  }

  /// 将后端返回的状态码归一化为 reviewing / approved / rejected（兼容 passed / approved）
  String _normalizeStatus(String? rawStatus) {
    final lower = (rawStatus ?? '').trim().toLowerCase();
    if (lower == 'approved' || lower == 'passed') return 'approved';
    if (lower == 'rejected') return 'rejected';
    return 'reviewing';
  }

  /// 当处于审核中状态时启动 5 秒定时轮询
  void _startPollingIfNeeded() {
    _stopPolling();
    if (_status == 'approved' ||
        _status == 'rejected' ||
        _buildAuthPayload() == null) {
      return;
    }
    _pollTimer = Timer.periodic(widget.pollInterval, (_) {
      _fetchB2cAuthStatus();
    });
  }

  /// 停止并释放轮询定时器
  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// 查询当前卡号或卡片 ID 的 B2C 实名认证状态并更新界面
  Future<void> _fetchB2cAuthStatus() async {
    final payload = _buildAuthPayload();
    if (_isPollingRequestInFlight || payload == null || !mounted) {
      return;
    }
    _isPollingRequestInFlight = true;
    try {
      final res = await _repository.xcardCardV2B2cAuth(payload);
      if (!mounted || res is! Map) return;
      final nextRawStatus = (res['status'] ?? '').toString().trim();
      final nextReason = (res['reason'] ?? '').toString().trim();
      if (nextRawStatus.isNotEmpty && nextRawStatus != 'none') {
        final normalized = _normalizeStatus(nextRawStatus);
        setState(() {
          _status = normalized;
          _reason = nextReason;
        });
        if (normalized == 'approved' || normalized == 'rejected') {
          _stopPolling();
        }
        if (normalized == 'approved') {
          // 审核变为已通过时提前静默刷新常驻首页卡列表，便于返回首页即刻展示新卡
          MSXXcardController.notifyBindFlowUpdated(backgroundOnly: true);
        }
      }
    } catch (_) {
      // 轮询网络波动静默忽略，等待下一周期重试
    } finally {
      _isPollingRequestInFlight = false;
    }
  }

  /// 根据当前审核状态返回对应的 72x72 SVG 字符串
  String _svgForCurrentStatus() {
    switch (_status) {
      case 'approved':
        return MSXXCardOpenCardStrings.approvedSvg;
      case 'rejected':
        return MSXXCardOpenCardStrings.rejectedSvg;
      case 'reviewing':
      default:
        return MSXXCardOpenCardStrings.reviewingSvg;
    }
  }

  /// 根据当前审核状态返回标题词条 key
  String _titleKeyForStatus() {
    switch (_status) {
      case 'approved':
        return 'result_approved_title';
      case 'rejected':
        return 'result_rejected_title';
      case 'reviewing':
      default:
        return 'result_reviewing_title';
    }
  }

  /// 根据当前审核状态返回副标题词条 key
  String _descKeyForStatus() {
    switch (_status) {
      case 'approved':
        return 'result_approved_desc';
      case 'rejected':
        return 'result_rejected_desc';
      case 'reviewing':
      default:
        return 'result_reviewing_desc';
    }
  }

  /// 处理点击「重新上传材料」跳转至输入 16 位明文卡号页（严格对齐 Web `result.jsx` `actionTo: '/xcard/simple-bind'`）
  void _handleResubmit() {
    if (widget.onResubmit != null) {
      widget.onResubmit!(_cardNumber);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.pushReplacement(MSXXCardOpenCardResultPage.simpleBindRoutePath);
      return;
    }
    Get.offNamed(MSXXCardOpenCardResultPage.simpleBindRoutePath);
  }

  /// 处理点击底部返回首页或绑定银行卡按钮
  void _handleBackHome() {
    if (widget.onBackHome != null) {
      MSXXcardController.notifyBindFlowUpdated();
      widget.onBackHome!();
      return;
    }
    MSXXCardOpenCardResultPage.popXCardBindFlowToHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 审核结果页主体（对齐 Web `result.jsx` 与设计稿 `审核中 · APP.png`、`审核未通过 · APP.png`、`审核通过 · APP.png`）：
    // 顶部居中「开卡申请」导航栏 + 72x72 状态图标 + 主副标题 + 琥珀色警告原因框（未通过时） + 底部单胶囊黑底按钮
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0C111D) : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0C111D) : Colors.white,
        elevation: 0,
        leading: IconButton(
          key: const Key('xcard_result_back_icon_btn'),
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: context.cvColors().textFirst,
          ),
          onPressed: _handleBackHome,
        ),
        title: Text(
          MSXXCardOpenCardStrings.tr(context, 'page_title'),
          key: const Key('xcard_result_nav_title'),
          style: context.font18().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w600,
              ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 20),
          child: Column(
            children: [
              SvgPicture.string(
                _svgForCurrentStatus(),
                key: Key('xcard_result_status_svg_$_status'),
                width: 72,
                height: 72,
              ),
              const SizedBox(height: 16),
              Text(
                MSXXCardOpenCardStrings.tr(context, _titleKeyForStatus()),
                textAlign: TextAlign.center,
                style: context.font20().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  MSXXCardOpenCardStrings.tr(context, _descKeyForStatus()),
                  textAlign: TextAlign.center,
                  style: context.font14().copyWith(
                        color: const Color(0xFF667085),
                        height: 1.43,
                      ),
                ),
              ),
              if (_status == 'rejected' && _reason.isNotEmpty) ...[
                const SizedBox(height: 16),
                // 未通过原因提示框：琥珀色浅底 (#FFFAEB) + 左侧橙色感叹号图标 + 左对齐深色文案
                Container(
                  key: const Key('xcard_result_reject_reason_box'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2C2212)
                        : const Color(0xFFFFFAEB),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.error,
                          size: 16,
                          color: Color(0xFFF79009),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${MSXXCardOpenCardStrings.tr(context, 'reject_reason_prefix')}$_reason',
                          textAlign: TextAlign.left,
                          style: context.font12().copyWith(
                                color: isDark
                                    ? const Color(0xFFFDB022)
                                    : const Color(0xFF101828),
                                height: 1.5,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              // 底部全圆角胶囊主按钮：未通过显示「重新上传材料」，审核中与审核通过均显示「返回」并回到 XCard 首页刷新状态
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  key: Key(
                    _status == 'rejected'
                        ? 'xcard_result_resubmit_btn'
                        : 'xcard_result_back_home_btn',
                  ),
                  onPressed:
                      _status == 'rejected' ? _handleResubmit : _handleBackHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isDark ? Colors.white : const Color(0xFF101828),
                    foregroundColor:
                        isDark ? const Color(0xFF101828) : Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    MSXXCardOpenCardStrings.tr(
                      context,
                      _status == 'rejected'
                          ? 'resubmit_btn'
                          : 'back_to_card_home',
                    ),
                    style: context.font16().copyWith(
                          color:
                              isDark ? const Color(0xFF101828) : Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
