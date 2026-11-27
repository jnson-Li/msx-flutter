import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_bottom_sheets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import '../../../msx_common/msx_textfield_widget.dart';

/// 实名认证 - 填写个人信息页面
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
  final _nameController = TextEditingController();
  final _cardIdController = TextEditingController();

  MSXCountry? _country;
  MSXAuthCardType? _cardType;

  @override
  void initState() {
    super.initState();
    _country = widget.country;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cardIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final isAvailable = _country != null &&
        _cardType != null &&
        _nameController.text.isNotEmpty &&
        _cardIdController.text.isNotEmpty;

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: const MSXJCAppBar(title: ''),
        body: Column(
          children: [
            // 表单主体区域：顶部大标题 + 真实信息提示 + 垂直排列的国家地区/证件类型/真实姓名/证件号码字段
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.identity,
                      style: colors.textFirst.s24W600.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.kyc_real_name_tip,
                      style: colors.textSecond.s14W400,
                    ),
                    const SizedBox(height: 24),
                    _buildCountryField(context),
                    const SizedBox(height: 20),
                    _buildCardTypeField(context),
                    const SizedBox(height: 20),
                    // 真实姓名输入框：保留非法字符与 Emoji 过滤规则
                    _buildFieldLabel(context, l10n.kyc_real_name_label),
                    const SizedBox(height: 8),
                    MSXTextFieldWidget(
                      height: 48,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: colors.bgInput,
                      controller: _nameController,
                      hintText: l10n.kyc_real_name_label,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(
                            MSXDefaultVerificationMessagePage.nameIllegalRegExp),
                      ],
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 20),
                    // 证件号码输入框：仅允许字母、数字和连字符，上限 30 位
                    _buildFieldLabel(context, l10n.primary_card_number),
                    const SizedBox(height: 8),
                    MSXTextFieldWidget(
                      height: 48,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: colors.bgInput,
                      controller: _cardIdController,
                      hintText: l10n.primary_card_number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]')),
                        LengthLimitingTextInputFormatter(30),
                      ],
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
            ),
            // 底部下一步主按钮：固定在底部安全区域，可用态采用明暗反色胶囊样式
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: MSXRoundedButton(
                  l10n.copytrade_next_step,
                  height: 48,
                  borderRadius: 24,
                  onPressed: isAvailable ? _onNext : null,
                  backgroundColor:
                      isAvailable ? colors.bgInversePrimary : colors.bgInput,
                  textColor:
                      isAvailable ? colors.textInverseMain : colors.textDisable,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 字段上方标题标签
  Widget _buildFieldLabel(BuildContext context, String label) {
    return Text(
      label,
      style: context.cvColors().textFirst.s14W500,
    );
  }

  /// 国家地区只读展示框：圆形国旗 + 国家名称
  Widget _buildCountryField(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(context, context.l10n().country_area),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: colors.bgInput,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              MSXCountryFlagWidget.fromCountry(
                _country,
                width: 22,
                height: 22,
                isCircle: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _country?.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: colors.textFirst.s15W400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 证件类型选择框：默认未选中显示占位文案，点击弹出底部选择弹窗
  Widget _buildCardTypeField(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final selectedType = _cardType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(context, l10n.primary_card_name),
        const SizedBox(height: 8),
        InkWell(
          onTap: _onCardType,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: colors.bgInput,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selectedType != null
                        ? selectedType.title(context)
                        : l10n.kyc_select_id_type_title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: selectedType != null
                        ? colors.textFirst.s15W400
                        : colors.textThird.s15W400,
                  ),
                ),
                SvgPicture.asset(
                  'assets/images/icon/dropdown_arrow_down.svg',
                  width: 16,
                  height: 16,
                  colorFilter:
                      ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 打开证件类型底部选择弹窗并更新选中状态
  Future<void> _onCardType() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final selected = await showKycCardTypeSheet(context, selected: _cardType);
    if (selected != null && mounted) {
      setState(() {
        _cardType = selected;
      });
    }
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
