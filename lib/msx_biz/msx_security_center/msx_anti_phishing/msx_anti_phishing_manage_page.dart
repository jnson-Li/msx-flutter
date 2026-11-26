import 'package:dartx/dartx.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_manage_card.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_validator.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 2FA 验证回调签名（测试可注入替身隔离路由与验证页）
typedef MSXAntiPhishing2FaCallback = Future<String?> Function(
  BuildContext context,
  MSXFaBizType bizType,
  MSXFaAuthItemsModel model,
);

/// 跳转防钓鱼码编辑页回调签名
typedef MSXAntiPhishingNavigateEditCallback = Future<bool?> Function(
  BuildContext context, {
  required String faCheckId,
  required String faResultId,
});

/// 防钓鱼码管理页（已设置状态）
class MSXAntiPhishingManagePage extends StatefulWidget {
  const MSXAntiPhishingManagePage({
    super.key,
    this.initialCode,
    this.request,
    this.onRequest2Fa,
    this.onNavigateToEdit,
  });

  /// 从入口传入的当前防钓鱼码，用于首帧占位渲染
  final String? initialCode;

  /// 可注入请求替身，仅用于单元测试隔离网络
  final MSXRequest? request;

  /// 可注入 2FA 流程回调
  final MSXAntiPhishing2FaCallback? onRequest2Fa;

  /// 可注入编辑页跳转回调
  final MSXAntiPhishingNavigateEditCallback? onNavigateToEdit;

  @override
  State<MSXAntiPhishingManagePage> createState() =>
      _MSXAntiPhishingManagePageState();
}

class _MSXAntiPhishingManagePageState extends State<MSXAntiPhishingManagePage>
    with LifecycleAware, LifecycleMixin {
  late final _repository = MSXSecurityCenterRepository(request: widget.request);

  String _code = '';
  bool _isCodeVisible = false;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _code = (widget.initialCode ??
            MSXUserInfoManager().getUserInfo()?.antiFishingCode ??
            '')
        .trim();
    _refreshAntiPhishingCode();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _refreshAntiPhishingCode();
    }
  }

  /// 从用户信息同步最新防钓鱼码（不记录明文日志）
  Future<void> _refreshAntiPhishingCode() async {
    try {
      final userInfo = await _repository.getUserInfo();
      if (!mounted || userInfo == null) return;
      final latest = (userInfo.antiFishingCode ?? '').trim();
      if (latest.isNotEmpty && latest != _code) {
        setState(() {
          _code = latest;
        });
      }
    } catch (error) {
      logger.e('anti-phishing profile sync failed: ${error.runtimeType}');
    }
  }

  Future<String?> _run2FaForUpdate() async {
    if (_verifying) return null;
    setState(() {
      _verifying = true;
    });
    MSXLoading.show();
    try {
      final model = await _repository.getFaCheckItem(
        faBizType: MSXFaBizType.updateAntiPhishingCode.value,
      );
      MSXLoading.dismiss();
      if (!mounted || model == null) return null;

      final requester = widget.onRequest2Fa ?? _defaultRequest2Fa;
      return await requester(
        context,
        MSXFaBizType.updateAntiPhishingCode,
        model,
      );
    } catch (error) {
      MSXLoading.dismiss();
      logger.e('anti-phishing 2FA precheck failed: ${error.runtimeType}');
      return null;
    } finally {
      if (mounted) {
        setState(() {
          _verifying = false;
        });
      }
    }
  }

  Future<String?> _defaultRequest2Fa(
    BuildContext context,
    MSXFaBizType bizType,
    MSXFaAuthItemsModel model,
  ) {
    return MSXSecurityAuthenticationRouters().flutterPushToAuth(
      context,
      faBizType: bizType,
      model: model,
      puzzleValidateString: '',
    );
  }

  /// 点击眼睛切换明文/遮罩；查看明文需先完成 2FA 验证
  Future<void> _onToggleVisibility() async {
    if (_isCodeVisible) {
      setState(() {
        _isCodeVisible = false;
      });
      return;
    }

    final faResultId = await _run2FaForUpdate();
    if (!mounted) return;
    if (faResultId != null && faResultId.isNotNullOrBlank) {
      setState(() {
        _isCodeVisible = true;
      });
    }
  }

  /// 点击更改防钓鱼码：先完成 2FA 验证，再进入编辑页
  Future<void> _onTapChange() async {
    if (_verifying) return;
    setState(() {
      _verifying = true;
    });
    MSXLoading.show();
    MSXFaAuthItemsModel? checkModel;
    String? faResultId;
    try {
      checkModel = await _repository.getFaCheckItem(
        faBizType: MSXFaBizType.updateAntiPhishingCode.value,
      );
      MSXLoading.dismiss();
      if (!mounted || checkModel == null) return;

      final requester = widget.onRequest2Fa ?? _defaultRequest2Fa;
      faResultId = await requester(
        context,
        MSXFaBizType.updateAntiPhishingCode,
        checkModel,
      );
    } catch (error) {
      MSXLoading.dismiss();
      logger.e('anti-phishing change 2FA failed: ${error.runtimeType}');
      return;
    } finally {
      if (mounted) {
        setState(() {
          _verifying = false;
        });
      }
    }

    if (!mounted || faResultId == null || !faResultId.isNotNullOrBlank) {
      return;
    }

    final navigate = widget.onNavigateToEdit ?? _defaultNavigateToEdit;
    final updated = await navigate(
      context,
      faCheckId: checkModel.faCheckId ?? '',
      faResultId: faResultId,
    );
    if (!mounted) return;
    if (updated == true) {
      setState(() {
        _isCodeVisible = false;
      });
      await _refreshAntiPhishingCode();
    }
  }

  Future<bool?> _defaultNavigateToEdit(
    BuildContext context, {
    required String faCheckId,
    required String faResultId,
  }) {
    return MSXSecurityCenterRouters.goAntiPhishingEditPage(
      context,
      isUpdate: true,
      faCheckId: faCheckId,
      faResultId: faResultId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final displayCode = _isCodeVisible ? _code : maskAntiPhishingCode(_code);

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 56),
                    Image.asset(
                      MsximageAsset.assetPngMsxSecurityAntiPhishing,
                      width: 140,
                      height: 140,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.anti_phishing_code,
                      style: colors.textFirst.s24W600,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.anti_phishing_manage_subtitle,
                      style: colors.textSecond.s14W400,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    MSXAntiPhishingManageCard(
                      displayCode: displayCode,
                      isCodeVisible: _isCodeVisible,
                      onToggleVisibility: _onToggleVisibility,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: MSXCommonButton(
                l10n.anti_phishing_change_button,
                height: 48,
                borderRadius: 24,
                btnStyle: MSXCommonButtonStyle.black,
                onTap: _onTapChange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
