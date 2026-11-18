import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../../msx_common/msx_textfield_widget.dart';

class MSXDefaultVerificationMessagePage extends StatefulWidget {
  const MSXDefaultVerificationMessagePage(
      {super.key,
      required this.verifyCode,
      this.country,
      this.kycLevel,
      this.kycType,
      this.faResultId});

  /// 视频认证数字
  final String verifyCode;

  /// 选取的国家
  final MSXCountry? country;

  /// KYC 等级
  final String? kycLevel;

  /// KYC 类型
  final String? kycType;

  /// 2FA 安全验证结果凭据（前置验证通过后传入）
  final String? faResultId;

  /// 姓名非法字符过滤正则（包含数字、键盘常见特殊字符以及各类 Emoji 表情与图形符号）
  static final nameIllegalRegExp = RegExp(
    r'[0-9@#$%^&*()+=\\<>|~`?!\[\]{}:;,"_/\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2300}-\u{23FF}\u{2B50}\u{FE00}-\u{FE0F}\u{200D}\u{20E3}]',
    unicode: true,
  );

  /// 校验真实姓名是否合法
  ///
  /// 业务校验规则：
  /// 1. 不可为空且不能仅包含空格；
  /// 2. 不能包含数字或非法特殊字符（如 @、#、$、%、^、&、*、=、<、>、/ 等）；
  /// 3. 不能包含 Emoji 表情及各类符号；
  /// 4. 支持全球各国语言文字（中文、英文、日韩泰等），支持合法姓名分隔符（中音点·、连字符-、撇号'、空格）。
  static bool isValidRealName(String? name) {
    if (name == null) return false;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    // 包含数字、非法特殊符号或 Emoji 表情拦截
    if (nameIllegalRegExp.hasMatch(trimmed)) {
      return false;
    }
    return true;
  }

  /// 校验身份证件号是否合法
  ///
  /// 业务校验规则：
  /// 1. 不可为空且不能仅包含空格；
  /// 2. 各国证件号码（身份证、护照、驾照等）通常由英文字母（a-z, A-Z）、数字（0-9）及连字符（-）组成；
  /// 3. 拦截汉字、特殊符号、空格及纯连字符等非法内容；
  /// 4. 长度通常在 4-30 位之间。
  static bool isValidCardId(String? cardId) {
    if (cardId == null) return false;
    final trimmed = cardId.trim();
    if (trimmed.length < 4 || trimmed.length > 30) return false;
    // 必须只由字母、数字和连字符组成
    if (!RegExp(r'^[a-zA-Z0-9-]+$').hasMatch(trimmed)) {
      return false;
    }
    // 不能纯由连字符组成，必须包含至少一个字母或数字
    if (!RegExp(r'[a-zA-Z0-9]').hasMatch(trimmed)) {
      return false;
    }
    return true;
  }

  @override
  State<MSXDefaultVerificationMessagePage> createState() =>
      MSX_DefaultVerificationMessagePageState();
}

class MSX_DefaultVerificationMessagePageState
    extends State<MSXDefaultVerificationMessagePage> {
  final _countryController = TextEditingController();
  final _cardController = TextEditingController();
  final _nameController = TextEditingController();
  final _cardIdController = TextEditingController();

  MSXCountry? _country;
  MSXAuthCardType? _cardType;

  @override
  void initState() {
    super.initState();
    _country = widget.country;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _countryController.text = _country?.name ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = _country != null &&
        _cardType != null &&
        _nameController.text.isNotEmpty &&
        _cardIdController.text.isNotEmpty;
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().copytrade_real_name),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _inputWidget(
                context,
                enable: false,
                controller: _countryController,
                title: context.l10n().country_area,
                hintText: context.l10n().country_area,
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              _inputWidget(
                context,
                enable: false,
                controller: _cardController,
                title: context.l10n().primary_card_name,
                hintText: context.l10n().primary_card_name,
                isShowArrow: true,
                onClick: _onCardType,
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              // 姓名输入框：配置 inputFormatters 过滤数字、非法特殊符号与各类 Emoji 表情
              _inputWidget(
                context,
                controller: _nameController,
                title: context.l10n().wallet_fiat_name,
                hintText: context.l10n().wallet_fiat_name,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(
                      MSXDefaultVerificationMessagePage.nameIllegalRegExp),
                ],
                onChanged: (text) {
                  setState(() {});
                },
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              // 证件号码输入框：配置 inputFormatters 限制输入字符（仅英文字母、数字和连字符，最大长度 30）
              _inputWidget(
                context,
                controller: _cardIdController,
                title: context.l10n().primary_card_number,
                hintText: context.l10n().primary_card_number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]')),
                  LengthLimitingTextInputFormatter(30),
                ],
                onChanged: (text) {
                  setState(() {});
                },
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              Container(
                  width: double.infinity,
                  height: 0.5,
                  color: context.cvColors().divideFirstLine),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  context.l10n().primary_auth_tips,
                  style: context.h4(),
                ),
              ),
              const SizedBox(height: 40),
              // 底部下一步按钮：可用态遵循明暗反色主按钮（浅色黑底白字、深色白底黑字），禁用态使用输入框灰底与禁用文字色
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: MSXRoundedButton(context.l10n().copytrade_next_step,
                    height: 48,
                    borderRadius: 24,
                    onPressed: isAvailable ? _onNext : null,
                    backgroundColor: isAvailable
                        ? context.cvColors().bgInversePrimary
                        : context.cvColors().bgInput,
                    textColor: isAvailable
                        ? context.cvColors().textInverseMain
                        : context.cvColors().textDisable),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 通用单行表单输入项：展示标题标签、输入框（支持格式化过滤与禁用态）及右侧跳转箭头
  _inputWidget(
    BuildContext context, {
    bool enable = true,
    required TextEditingController controller,
    required String title,
    required String hintText,
    bool isShowArrow = false,
    void Function()? onClick,
    ValueChanged<String>? onChanged,
    EdgeInsets? padding,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      padding: padding,
      child: InkWell(
        onTap: onClick,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(title, style: context.h3()),
              ),
              Expanded(
                child: MSXTextFieldWidget(
                  enabled: enable,
                  controller: controller,
                  backgroundColor: Colors.transparent,
                  hintText: hintText,
                  onChanged: onChanged,
                  inputFormatters: inputFormatters,
                ),
              ),
              Visibility(
                visible: isShowArrow,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                  width: 8,
                  height: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textIconCommonQuaternary,
                      BlendMode.srcATop),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 切换证件类型
  void _onCardType() {
    const cardTypes = MSXAuthCardType.values;
    showActionChooseBottomSheet2(
      context,
      actions: cardTypes.map((e) => e.title(context)).toList(),
      itemClicked: (value) {
        _cardType = cardTypes[value];
        _cardController.text = _cardType?.title(context) ?? '';
        setState(() {});
      },
    );
  }

  /// 下一步：前置校验表单完整度与姓名、证件号格式，校验通过后进入证件照上传页面
  void _onNext() {
    FocusManager.instance.primaryFocus?.unfocus();

    // 1. 真实姓名合法性前置拦截校验（即时反馈，直接使用当前本地多语言文案）
    final realName = _nameController.text.trim();
    if (!MSXDefaultVerificationMessagePage.isValidRealName(realName)) {
      XCMToast.error(context.l10n().UC_SERVICE_USER_IMPL_037);
      return;
    }

    // 2. 证件号码合法性前置拦截校验（即时反馈，直接使用当前本地多语言文案）
    final cardId = _cardIdController.text.trim();
    if (!MSXDefaultVerificationMessagePage.isValidCardId(cardId)) {
      XCMToast.error(context.l10n().VALID_CERTIFICATE_NUM_ERR);
      return;
    }

    final cardType = _cardType?.value;
    final countryId = _country?.id;
    final countryCode = _country?.code;
    if (cardType == null || countryId == null || countryCode == null) return;

    MSXIdentityVerificationRouters.goDefaultVerificationPhotoPage(
      context,
      verifyCode: widget.verifyCode,
      realName: realName,
      cardType: cardType,
      countryId: countryId,
      countryCode: countryCode,
      cardId: cardId,
      kycType: widget.kycType,
      kycLevel: widget.kycLevel,
      faResultId: widget.faResultId,
    );
  }
}
