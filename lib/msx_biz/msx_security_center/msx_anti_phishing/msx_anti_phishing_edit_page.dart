import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_edit_widgets.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_validator.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 防钓鱼码首次设置与修改页面
class MSXAntiPhishingEditPage extends StatefulWidget {
  const MSXAntiPhishingEditPage({
    super.key,
    required this.isUpdate,
    required this.faResultId,
    this.faCheckId = '',
    this.request,
    this.onRefreshUserInfo,
    this.onShowSuccessToast,
    this.onSubmitSuccess,
  });

  /// `false` = 首次设置；`true` = 修改已有防钓鱼码
  final bool isUpdate;

  /// 前置安全验证返回结果 ID
  final String faResultId;

  /// 安全检查 ID；为空时在初始化或提交前通过 getFaCheckItem 补齐
  final String faCheckId;

  /// 可注入请求替身，仅用于单元测试隔离网络
  final MSXRequest? request;

  /// 可注入用户信息刷新回调（默认刷新个人资料并通知安全等级重算）
  final Future<void> Function()? onRefreshUserInfo;

  /// 可注入成功提示回调（测试可替换 XCMToast）
  final void Function(String message)? onShowSuccessToast;

  /// 可注入提交成功后的跳转逻辑
  final void Function(BuildContext context, String savedCode)? onSubmitSuccess;

  @override
  State<MSXAntiPhishingEditPage> createState() =>
      _MSXAntiPhishingEditPageState();
}

class _MSXAntiPhishingEditPageState extends State<MSXAntiPhishingEditPage> {
  late final _repository = MSXSecurityCenterRepository(request: widget.request);
  final _controller = TextEditingController();

  String _input = '';
  String _faCheckId = '';
  bool _submitting = false;

  MSXFaBizType get _bizType => widget.isUpdate
      ? MSXFaBizType.updateAntiPhishingCode
      : MSXFaBizType.setAntiPhishingCode;

  @override
  void initState() {
    super.initState();
    _faCheckId = widget.faCheckId.trim();
    if (_faCheckId.isEmpty) {
      _prefetchCheckId();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _prefetchCheckId() async {
    try {
      final checkItem =
          await _repository.getFaCheckItem(faBizType: _bizType.value);
      final fetchedId = checkItem?.faCheckId?.trim() ?? '';
      if (mounted && _faCheckId.isEmpty && fetchedId.isNotEmpty) {
        _faCheckId = fetchedId;
      }
    } catch (error) {
      logger.e('anti-phishing checkId prefetch failed: ${error.runtimeType}');
    }
  }

  Future<void> _defaultRefreshUserInfo(String savedCode) async {
    final manager = MSXUserInfoManager();
    try {
      final refreshed = await manager.getUserInfoFromApi();
      if (refreshed == null) {
        _updateLocalAntiPhishingCode(manager, savedCode);
      }
    } catch (error) {
      logger.w('anti-phishing profile refresh failed: ${error.runtimeType}');
      _updateLocalAntiPhishingCode(manager, savedCode);
    }
    eventBus.fire(MSXUserInfoUpdateEvent());
  }

  void _updateLocalAntiPhishingCode(
    MSXUserInfoManager manager,
    String savedCode,
  ) {
    final current = manager.getUserInfo();
    if (current != null) {
      current.antiFishingCode = savedCode;
      manager.saveUserInfoCache(userInfo: current);
      manager.updateUserInfo(userInfo: current);
    }
  }

  Future<void> _onSubmit() async {
    final code = _input;
    if (!isAntiPhishingCodeValid(code) || _submitting) return;

    setState(() {
      _submitting = true;
    });
    MSXLoading.show();

    try {
      if (_faCheckId.isEmpty) {
        final checkItem =
            await _repository.getFaCheckItem(faBizType: _bizType.value);
        _faCheckId = checkItem?.faCheckId?.trim() ?? '';
      }

      if (widget.isUpdate) {
        await _repository.updateAntiFishingCode(
          antiFishingCode: code,
          faCheckId: _faCheckId,
          faResultId: widget.faResultId,
        );
      } else {
        await _repository.setAntiFishingCode(
          antiFishingCode: code,
          faCheckId: _faCheckId,
          faResultId: widget.faResultId,
        );
      }

      if (widget.onRefreshUserInfo != null) {
        await widget.onRefreshUserInfo!();
      } else {
        await _defaultRefreshUserInfo(code);
      }

      MSXLoading.dismiss();
      if (!mounted) return;

      final successMessage = widget.isUpdate
          ? context.l10n().anti_phishing_update_success
          : context.l10n().set_success;
      (widget.onShowSuccessToast ?? XCMToast.success)(successMessage);

      if (widget.onSubmitSuccess != null) {
        widget.onSubmitSuccess!(context, code);
      } else if (widget.isUpdate) {
        context.pop(true);
      } else {
        MSXSecurityCenterRouters.goAntiPhishingManagePage(
          context,
          initialCode: code,
          replace: true,
        );
      }
    } catch (error) {
      MSXLoading.dismiss();
      logger.e('anti-phishing save failed: ${error.runtimeType}');
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final lengthValid = isAntiPhishingLengthValid(_input);
    final charsetValid = isAntiPhishingCharsetValid(_input);
    final canSubmit = lengthValid && charsetValid && !_submitting;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: colors.bgFirst,
        appBar: const MSXJCAppBar(title: ' '),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Text(
                  l10n.anti_phishing_code,
                  style: colors.textFirst.s28W600,
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.anti_phishing_set_desc,
                  style: colors.textSecond.s14W400,
                ),
                const SizedBox(height: 24),
                const MSXAntiPhishingExampleBanner(),
                const SizedBox(height: 20),
                Text(
                  l10n.anti_phishing_code,
                  style: colors.textFirst.s14W500,
                ),
                const SizedBox(height: 8),
                MSXAntiPhishingInputBox(
                  controller: _controller,
                  onChanged: (value) {
                    setState(() {
                      _input = value;
                    });
                  },
                  onSubmitted: _onSubmit,
                ),
                const SizedBox(height: 14),
                MSXAntiPhishingRuleRow(
                  passed: lengthValid,
                  text: l10n.anti_phishing_rule_length,
                ),
                const SizedBox(height: 8),
                MSXAntiPhishingRuleRow(
                  passed: charsetValid,
                  text: l10n.anti_phishing_rule_alphanumeric,
                ),
                const SizedBox(height: 32),
                MSXCommonButton(
                  l10n.jc_sure,
                  height: 48,
                  borderRadius: 24,
                  btnStyle: MSXCommonButtonStyle.black,
                  enable: canSubmit,
                  onTap: _onSubmit,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
