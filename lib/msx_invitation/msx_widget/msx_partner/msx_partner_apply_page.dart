import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_apis/msx_public/msx_country_code_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_country_sheet.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_textfield_widget.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_model/msx_partner_apply_request.dart';
import 'package:msx/msx_invitation/msx_model/msx_partner_apply_validator.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 社媒渠道类型，决定渠道名文案与输入框占位文案
enum _ChannelKind { x, youtube, telegram, mobile, others }

/// BD 邀请码输入自动转大写
class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

/// 单个社媒渠道行的页面内状态：勾选态 + 输入控制器
class _ChannelRowState {
  _ChannelRowState({this.requiresChannel = false, this.isMobile = false})
      // 仅 Others 渠道需要渠道名称输入框
      : channelController = requiresChannel ? TextEditingController() : null;

  /// 是否需要用户手动填写渠道名称（仅 Others）
  final bool requiresChannel;

  /// 是否为手机号渠道（账号输入框使用电话号码占位与键盘）
  final bool isMobile;

  bool checked = false;

  final TextEditingController accountController = TextEditingController();

  final TextEditingController? channelController;

  MSXPartnerApplyChannelInput toInput() {
    return MSXPartnerApplyChannelInput(
      enabled: checked,
      channel: channelController?.text ?? '',
      account: accountController.text,
      requiresChannel: requiresChannel,
    );
  }

  void dispose() {
    accountController.dispose();
    channelController?.dispose();
  }
}

/// 成为合伙人申请页面
///
/// 替代原 H5（affiliate/application）申请页：可滑动表单，
/// 基本信息（PID/邮箱/名字自动预填）+ KYC 国家选择 + 社媒信息（推广渠道/个人信息）+ BD 邀请码。
class MSXPartnerApplyPage extends StatefulWidget {
  const MSXPartnerApplyPage({super.key});

  @override
  State<MSXPartnerApplyPage> createState() => _MSXPartnerApplyPageState();
}

class _MSXPartnerApplyPageState extends State<MSXPartnerApplyPage> {
  final TextEditingController _uidController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bdCodeController = TextEditingController();

  final MSXInvitationRepository _invitationRepository =
      MSXInvitationRepository();

  /// 提交进行中标记，防止重复提交
  bool _submitting = false;

  /// KYC 国家列表页面级缓存：首次选择时请求，后续选择直接复用，页面销毁即释放
  MSXCountryInfoModel? _countryInfoCache;

  MSXCountry? _selectedCountry;

  // 1、推广渠道：X / Youtobe / Telegram
  final List<_ChannelRowState> _promoRows = [
    _ChannelRowState(),
    _ChannelRowState(),
    _ChannelRowState(),
  ];

  // 2、个人信息（至少填写一项）：X / Youtobe / Telegram / Mobile / Others
  final List<_ChannelRowState> _personalRows = [
    _ChannelRowState(),
    _ChannelRowState(),
    _ChannelRowState(),
    _ChannelRowState(isMobile: true),
    _ChannelRowState(requiresChannel: true),
  ];

  @override
  void initState() {
    super.initState();
    // MSXTextFieldWidget 初始化时会以传入的 text 参数（默认空串）重置 controller 内容，
    // 预填必须在首帧构建完成后执行，否则会被组件初始值覆盖导致输入框无值
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initUserInfo();
    });
  }

  @override
  void dispose() {
    // 页面销毁时释放全部输入控制器，避免残留
    _uidController.dispose();
    _emailController.dispose();
    _nameController.dispose();
    _bdCodeController.dispose();
    for (final row in [..._promoRows, ..._personalRows]) {
      row.dispose();
    }
    super.dispose();
  }

  /// 预填登录用户信息：账户 ID、邮箱、名字取自用户信息，
  /// BD 邀请码取自返佣信息接口的邀请码；未登录时留空由用户手动填写
  void _initUserInfo() {
    final user = MSXUserInfoManager().getUserInfo();
    _uidController.text = user?.getUID() ?? '';
    _emailController.text = user?.email ?? '';
    // _nameController.text = user?.nickName ?? user?.userName ?? '';
    _loadInviteCode();
  }

  /// 拉取返佣信息接口获取当前用户邀请码，自动填入 BD 邀请码（仍可编辑）
  Future<void> _loadInviteCode() async {
    try {
      final profile = await _invitationRepository.getProfileInfo();
      final inviteCode = profile?.inviteCode;
      if (mounted && inviteCode?.isNotEmpty == true) {
        _bdCodeController.text = inviteCode!;
      }
    } catch (e) {
      // 拉取失败时 BD 邀请码留空由用户手动填写
      logger.e('load invite code for partner apply error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
          title: context.l10n().partner_jc_begain_partner_action_title),
      backgroundColor: context.cvColors().bgFirst,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          // 申请表单区域：基本信息 -> 社媒信息 -> BD 邀请码 -> 提交按钮
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFieldLabel(
                  required: true, title: context.l10n().partner_apply_id_title),
              // 账户 ID 与绑定邮箱取自登录账户信息自动填写，仅展示不可编辑
              IgnorePointer(
                child: MSXTextFieldWidget(
                  controller: _uidController,
                  height: 48,
                  hintText: context.l10n().partner_apply_id_title,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(height: 16),
              _buildFieldLabel(
                  required: true,
                  title: context.l10n().partner_apply_email_title),
              MSXTextFieldWidget(
                controller: _emailController,
                hintText: context.l10n().partner_apply_email_title,
                height: 48,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              _buildFieldLabel(
                  required: false,
                  title: context.l10n().partner_apply_kyc_country_title),
              _buildCountrySelector(),
              const SizedBox(height: 16),
              _buildFieldLabel(
                  required: true,
                  title: context.l10n().partner_apply_name_title),
              MSXTextFieldWidget(
                controller: _nameController,
                hintText: context.l10n().partner_apply_name_title,
                height: 48,
              ),
              const SizedBox(height: 28),
              _buildFieldLabel(
                  required: false,
                  title: context.l10n().partner_apply_social_media_title),
              // 社媒信息卡片一：推广渠道
              _buildChannelSection(
                sectionTitle: context.l10n().partner_apply_promo_channel_title,
                kinds: const [
                  _ChannelKind.x,
                  _ChannelKind.youtube,
                  _ChannelKind.telegram
                ],
                rows: _promoRows,
              ),
              const SizedBox(height: 16),
              // 社媒信息卡片二：个人信息（至少填写一项）
              _buildChannelSection(
                sectionTitle: context.l10n().partner_apply_personal_info_title,
                kinds: _ChannelKind.values,
                rows: _personalRows,
              ),
              const SizedBox(height: 16),
              _buildFieldLabel(
                  required: false,
                  title: context.l10n().partner_apply_bd_code_title),
              MSXTextFieldWidget(
                controller: _bdCodeController,
                height: 48,
                // BD 邀请码仅允许字母数字，输入自动转大写
                keyboardType: TextInputType.visiblePassword,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  _UpperCaseTextFormatter(),
                ],
              ),
              const SizedBox(height: 40),
              // 提交按钮
              SizedBox(
                width: double.infinity,
                child: MSXCommonButton(
                  context.l10n().partner_apply_submit,
                  btnStyle: MSXCommonButtonStyle.black,
                  height: 44,
                  borderRadius: 22,
                  onTap: _onSubmit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 字段标签：必填项显示红色星号，标题为灰色说明文字
  Widget _buildFieldLabel({required bool required, required String title}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          if (required)
            Text(
              '*',
              style: context.cvColors().textError.s13W400,
            ),
          const SizedBox(width: 2),
          Text(
            title,
            style: context.cvColors().textFirst.s14W400,
          ),
        ],
      ),
    );
  }

  /// KYC 国家选择行：复用国家选择页（JC_KYC 行为过滤），选择后回填国家名
  Widget _buildCountrySelector() {
    final hasCountry = _selectedCountry?.name?.isNotEmpty ?? false;
    return InkWell(
      onTap: _selectCountry,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                hasCountry
                    ? _selectedCountry!.name!
                    : context.l10n().partner_apply_country_hint,
                style: hasCountry
                    ? context.cvColors().textFirst.s14W400
                    : context.cvColors().textSecond.s14W400,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCountrySelectedDown),
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
              width: 20,
              height: 20,
            ),
          ],
        ),
      ),
    );
  }

  /// 弹出选择国家弹窗（JC_KYC 行为），返回所选国家
  /// 点击选择国家：首次请求国家列表数据并缓存，成功后打开选择弹窗，
  /// 失败给出提示；再次选择时命中缓存直接打开弹窗，不重复请求
  Future<void> _selectCountry() async {
    FocusScope.of(context).unfocus();
    // 命中页面内缓存直接打开弹窗
    final cached = _countryInfoCache;
    if (cached != null) {
      await _showCountrySheet(cached);
      return;
    }
    MSXLoading.show();
    MSXCountryInfoModel? countryInfo;
    try {
      countryInfo = await MSXCountryCodeRepository()
          .getCountryInfos(userBehaviorEnum: MSXUserBehavior.jcKyc);
    } catch (e) {
      // 请求失败不进入弹窗，仅提示后返回
      logger.e('load partner apply countries error: $e');
    }
    MSXLoading.dismiss();
    if (!mounted) {
      return;
    }
    // 仅在数据有效时缓存，失败或空数据下次进入时重试
    if (countryInfo?.countryList?.isNotEmpty == true) {
      _countryInfoCache = countryInfo;
    }
    if (countryInfo == null) {
      XCMToast.warning(context.l10n().http_server_error_toast);
      return;
    }
    await _showCountrySheet(countryInfo);
  }

  /// 打开选择国家弹窗并回填所选国家
  Future<void> _showCountrySheet(MSXCountryInfoModel countryInfo) async {
    final countries = countryInfo.countryList ?? [];
    if (countries.isEmpty) {
      XCMToast.warning(context.l10n().http_server_error_toast);
      return;
    }
    final country = await showPartnerApplyCountrySheet(
      context,
      countries: countries,
      recommended: countryInfo.ipCountry ?? countryInfo.defaultCountry,
      selected: _selectedCountry,
    );
    if (country != null && mounted) {
      setState(() {
        _selectedCountry = country;
      });
    }
  }

  /// 社媒信息分组卡片：标题 + 渠道勾选与账号输入列表
  Widget _buildChannelSection({
    required String sectionTitle,
    required List<_ChannelKind> kinds,
    required List<_ChannelRowState> rows,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: context.cvColors().buttonBorder,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sectionTitle,
            style: context.cvColors().textFirst.s14W400,
          ),
          // 渠道行列表：勾选后展开对应账号输入框
          for (int i = 0; i < kinds.length; i++) ...[
            const SizedBox(height: 12),
            _buildChannelRow(kinds[i], rows[i]),
          ],
        ],
      ),
    );
  }

  /// 单个渠道行：复选框 + （勾选后展开的）账号输入框
  Widget _buildChannelRow(_ChannelKind kind, _ChannelRowState row) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXCheckbox(
          value: row.checked,
          unCheckedBoxColor: context.cvColors().textSecond,
          title: _channelTitle(kind),
          textStyle: context.cvColors().textFirst.s14W400,
          onChanged: (value) {
            setState(() {
              row.checked = value ?? false;
            });
          },
        ),
        if (row.checked) ...[
          const SizedBox(height: 8),
          // Others 渠道：渠道名称与账号两个输入框并排展示
          if (row.requiresChannel)
            Row(
              children: [
                Expanded(
                  child: MSXTextFieldWidget(
                    controller: row.channelController,
                    height: 44,
                    hintText: context.l10n().partner_apply_others_channel_hint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: MSXTextFieldWidget(
                    controller: row.accountController,
                    height: 44,
                    hintText: context.l10n().partner_apply_others_account_hint,
                  ),
                ),
              ],
            )
          // 其余渠道：单个账号输入框
          else
            MSXTextFieldWidget(
              controller: row.accountController,
              height: 44,
              hintText: _accountHint(kind),
              keyboardType:
                  row.isMobile ? TextInputType.phone : TextInputType.text,
            ),
        ],
      ],
    );
  }

  /// 渠道名文案映射
  /// X / Youtobe 为品牌名，各语言一致，直接硬编码，不走多语言资源
  String _channelTitle(_ChannelKind kind) {
    switch (kind) {
      case _ChannelKind.x:
        return 'X';
      case _ChannelKind.youtube:
        return 'YouTobe';
      case _ChannelKind.telegram:
        return context.l10n().partner_apply_channel_telegram;
      case _ChannelKind.mobile:
        return context.l10n().partner_apply_channel_mobile;
      case _ChannelKind.others:
        return context.l10n().partner_apply_channel_others;
    }
  }

  /// 账号输入框占位文案映射
  String _accountHint(_ChannelKind kind) {
    switch (kind) {
      case _ChannelKind.mobile:
        return context.l10n().partner_apply_mobile_hint;
      case _ChannelKind.others:
        return context.l10n().partner_apply_others_account_hint;
      default:
        return context.l10n().partner_apply_account_hint;
    }
  }

  /// 提交：先做表单校验，通过后调用申请提交接口，成功后返回上一页
  Future<void> _onSubmit() async {
    FocusScope.of(context).unfocus();
    // 提交进行中时忽略重复点击
    if (_submitting) {
      return;
    }
    final error = MSXPartnerApplyValidator.validate(
      pid: _uidController.text,
      email: _emailController.text,
      name: _nameController.text,
      promoChannels: _promoRows.map((row) => row.toInput()).toList(),
      personalChannels: _personalRows.map((row) => row.toInput()).toList(),
    );
    if (error != null) {
      XCMToast.warning(_errorText(error));
      return;
    }
    _submitting = true;
    MSXLoading.show();
    try {
      await _invitationRepository.submitPartnerApply(_buildRequest());
      if (!mounted) return;
      XCMToast.success(context.l10n().submission_suc_wait_review_tip);
      // 提交成功后携带结果返回，触发上一页刷新申请状态
      context.pop(true);
    } catch (e) {
      // 请求层已统一提示错误，此处仅记录日志
      logger.e('submit partner apply error: $e');
    } finally {
      _submitting = false;
      MSXLoading.dismiss();
    }
  }

  /// 组装提交请求体：渠道字段为扁平结构，未勾选传空字符串
  MSXPartnerApplyRequest _buildRequest() {
    // 渠道行与渠道类型按固定顺序一一对应：推广渠道 3 项、个人信息 5 项
    String channelValue(_ChannelRowState row) {
      if (!row.checked) {
        return '';
      }
      // Others 渠道格式为「用户填写的渠道名,账户」逗号拼接
      if (row.requiresChannel) {
        return '${row.channelController?.text.trim() ?? ''},'
            '${row.accountController.text.trim()}';
      }
      return row.accountController.text.trim();
    }

    final userInfo = MSXUserInfoManager().getUserInfo();
    return MSXPartnerApplyRequest(
      userId: userInfo?.getUID() ?? '',
      email: _emailController.text.trim(),
      kycCountryId: _selectedCountry?.id,
      name: _nameController.text.trim(),
      partnerApplyType: '2',
      twitterPromotionChannels: channelValue(_promoRows[0]),
      youtubPromotionChannels: channelValue(_promoRows[1]),
      telegramPromotionChannels: channelValue(_promoRows[2]),
      twitterPersonal: channelValue(_personalRows[0]),
      youtubPersonal: channelValue(_personalRows[1]),
      telegramPersonal: channelValue(_personalRows[2]),
      mobile: channelValue(_personalRows[3]),
      othersPersonal: channelValue(_personalRows[4]),
      bdCode: _bdCodeController.text.trim(),
    );
  }

  /// 校验错误文案映射
  String _errorText(MSXPartnerApplyValidationError error) {
    switch (error) {
      case MSXPartnerApplyValidationError.pidRequired:
        return context.l10n().partner_apply_pid_required;
      case MSXPartnerApplyValidationError.emailRequired:
        return context.l10n().partner_apply_email_required;
      case MSXPartnerApplyValidationError.emailInvalid:
        return context.l10n().partner_apply_email_invalid;
      case MSXPartnerApplyValidationError.nameRequired:
        return context.l10n().partner_apply_name_required;
      case MSXPartnerApplyValidationError.channelAccountRequired:
        return context.l10n().partner_apply_channel_account_required;
      case MSXPartnerApplyValidationError.personalInfoRequired:
        return context.l10n().partner_apply_personal_info_required;
    }
  }
}
