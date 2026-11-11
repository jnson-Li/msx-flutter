import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

typedef MSXRegisterPreviewCallback = void Function(
  BuildContext context,
  MSXRegisterProfile profile,
  String inviteCode,
);

/// 推广工具 · 我的注册页：档案名称、展示语言、每种语言的个人介绍与福利描述。
class MSXConsoleRegisterPageView extends StatelessWidget {
  const MSXConsoleRegisterPageView({
    super.key,
    required this.onPreview,
    this.create,
  });

  /// 「预览注册页」：打开预览页面并传入当前草稿和默认邀请码
  final MSXRegisterPreviewCallback onPreview;
  final MSXConsoleRegisterPageController Function()? create;

  static const nameKey = Key('partner_console_register_name');
  static const previewKey = Key('partner_console_register_preview');
  static const submitKey = Key('partner_console_register_submit');

  static Key languageKey(MSXRegisterLanguage language) =>
      Key('partner_console_register_language_${language.name}');

  static Key profileCardKey(MSXRegisterLanguage language) =>
      Key('partner_console_register_profile_${language.name}');

  static Key editIntroKey(MSXRegisterLanguage language) =>
      Key('partner_console_register_intro_${language.name}');

  static Key addWelfareKey(MSXRegisterLanguage language) =>
      Key('partner_console_register_add_welfare_${language.name}');

  @override
  Widget build(BuildContext context) {
    return MSXConsoleControllerScope<MSXConsoleRegisterPageController>(
      create: create ?? MSXConsoleRegisterPageController.new,
      // 草稿和提交状态必须在 Obx 内读取，传给子组件后编辑才会触发重建
      builder: (context, controller) => Obx(() {
        final status = controller.status.value;
        if (status != MSXConsoleLoadStatus.content) {
          return MSXConsoleStateView(status: status, onRetry: controller.load);
        }
        return _RegisterPageBody(
          controller: controller,
          profile: controller.profile.value,
          submitting: controller.submitting.value,
          onPreview: onPreview,
        );
      }),
    );
  }
}

/// 语言复选项：图标沿用通用复选框资源，文案过长时省略，避免双列网格溢出。
class _LanguageCheckbox extends StatelessWidget {
  const _LanguageCheckbox({
    super.key,
    required this.label,
    required this.checked,
    required this.textStyle,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final TextStyle textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing4),
        child: Row(
          children: [
            SvgPicture.asset(
              checked
                  ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                  : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
              width: MSXUIConstants.px_16,
              height: MSXUIConstants.px_16,
              colorFilter: ColorFilter.mode(
                checked ? colors.textFirst : colors.textThird,
                BlendMode.srcATop,
              ),
            ),
            const SizedBox(width: MSXUIConstants.spacing6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 页面主体：上方可滚动的编辑区，底部固定「预览 + 提交」。
class _RegisterPageBody extends StatelessWidget {
  const _RegisterPageBody({
    required this.controller,
    required this.profile,
    required this.submitting,
    required this.onPreview,
  });

  final MSXConsoleRegisterPageController controller;
  final MSXRegisterProfile profile;
  final bool submitting;
  final MSXRegisterPreviewCallback onPreview;

  static const editIcon = 'assets/images/icon/edit_simple_line.svg';

  Future<void> _editName(BuildContext context) async {
    final l10n = context.l10n();
    final value = await showMSXConsoleTextSheet(
      context,
      title: l10n.partner_console_edit_profile_name,
      label: l10n.partner_console_profile_name,
      hint: l10n.partner_console_profile_name_hint,
      initial: controller.profile.value.name,
      maxLength: MSXPromotionRules.maxNameLength,
      allowEmpty: false,
    );
    if (value != null) {
      controller.updateName(value);
    }
  }

  Future<void> _editIntro(
    BuildContext context,
    MSXRegisterLanguage language,
  ) async {
    final l10n = context.l10n();
    final value = await showMSXConsoleTextSheet(
      context,
      title: l10n.partner_console_edit_intro_title,
      label: l10n.partner_console_personal_intro,
      hint: l10n.partner_console_personal_intro_hint,
      initial: controller.profile.value.profileOf(language).intro,
      maxLength: MSXPromotionRules.maxIntroLength,
      maxLines: 5,
    );
    if (value != null) {
      controller.updateIntro(language, value);
    }
  }

  Future<void> _addWelfare(
    BuildContext context,
    MSXRegisterLanguage language,
  ) async {
    final l10n = context.l10n();
    final current = controller.profile.value.profileOf(language);
    if (current.welfare.length >= MSXPromotionRules.maxWelfareItems) {
      XCMToast.warning(l10n.partner_console_welfare_limit);
      return;
    }
    final value = await showMSXConsoleTextSheet(
      context,
      title: l10n.partner_console_add_welfare_title,
      label: l10n.partner_console_welfare_desc,
      hint: l10n.partner_console_welfare_input_hint,
      maxLength: MSXPromotionRules.maxWelfareLength,
      maxLines: 3,
      allowEmpty: false,
    );
    if (value != null) {
      controller.addWelfare(language, value);
    }
  }

  Future<void> _submit(BuildContext context) async {
    final l10n = context.l10n();
    final result = await controller.submitForReview();
    if (result == MSXConsoleSubmitResult.success) {
      XCMToast.success(l10n.partner_console_submitted);
    } else if (result == MSXConsoleSubmitResult.failed) {
      XCMToast.error(l10n.partner_console_operation_failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              vertical: MSXUIConstants.spacing16,
            ),
            children: [
              // 档案名称：灰底整行，右侧编辑
              GestureDetector(
                key: MSXConsoleRegisterPageView.nameKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => _editName(context),
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: MSXUIConstants.spacing16,
                  ),
                  padding: const EdgeInsets.all(MSXUIConstants.spacing16),
                  decoration: BoxDecoration(
                    color: colors.bgSecond,
                    borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          profile.name.isEmpty
                              ? l10n.partner_console_profile_name
                              : profile.name,
                          style: colors.textFirst.s16W500.copyWith(height: 1.3),
                        ),
                      ),
                      _editIcon(context),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: MSXUIConstants.spacing16),
              _languageCard(context, profile),
              for (final language in profile.languages) ...[
                const SizedBox(height: MSXUIConstants.spacing16),
                _profileCard(context, language, profile.profileOf(language)),
              ],
            ],
          ),
        ),
        // 底部操作：预览注册页 / 提交注册页
        Padding(
          padding: const EdgeInsets.all(MSXUIConstants.spacing16),
          child: Row(
            children: [
              Expanded(
                child: KeyedSubtree(
                  key: MSXConsoleRegisterPageView.previewKey,
                  child: MSXGeneralButton(
                    label: l10n.partner_console_preview_register_page,
                    style: MSXGeneralButtonStyle.secondary,
                    size: MSXGeneralButtonSize.s40,
                    expanded: true,
                    onTap: () => onPreview(
                      context,
                      controller.profile.value,
                      controller.inviteCode.value,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: MSXUIConstants.spacing12),
              Expanded(
                child: KeyedSubtree(
                  key: MSXConsoleRegisterPageView.submitKey,
                  child: MSXGeneralButton(
                    label: l10n.partner_console_submit_register_page,
                    size: MSXGeneralButtonSize.s40,
                    expanded: true,
                    loading: submitting,
                    onTap: () => _submit(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _editIcon(BuildContext context) {
    return SvgPicture.asset(
      editIcon,
      width: MSXUIConstants.px_16,
      height: MSXUIConstants.px_16,
      theme: SvgTheme(currentColor: context.cvColors().textFirst),
    );
  }

  /// 语言卡片：两列复选框，至少保留一种语言。
  Widget _languageCard(BuildContext context, MSXRegisterProfile profile) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return MSXConsoleSectionCard(
      title: l10n.partner_console_language,
      subtitle: l10n.partner_console_language_desc,
      child: MSXConsoleTwoColumnGrid(
        children: [
          for (final language in MSXRegisterLanguage.values)
            _LanguageCheckbox(
              key: MSXConsoleRegisterPageView.languageKey(language),
              label: language.nativeName,
              checked: profile.languages.contains(language),
              textStyle: colors.textFirst.s14W400,
              onTap: () {
                if (!controller.toggleLanguage(language)) {
                  XCMToast.warning(l10n.partner_console_language_required);
                }
              },
            ),
        ],
      ),
    );
  }

  /// 某种语言的档案卡片：个人介绍（编辑）和福利描述（添加 / 删除，最多 5 条）。
  Widget _profileCard(
    BuildContext context,
    MSXRegisterLanguage language,
    MSXRegisterLanguageProfile data,
  ) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final hintStyle = colors.textThird.s12W400.copyWith(height: 1.3);
    return MSXConsoleSectionCard(
      key: MSXConsoleRegisterPageView.profileCardKey(language),
      title: l10n.partner_console_my_profile(language.nativeName),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.partner_console_personal_intro,
                  style: colors.textFirst.s14W500.copyWith(height: 1.3),
                ),
              ),
              GestureDetector(
                key: MSXConsoleRegisterPageView.editIntroKey(language),
                behavior: HitTestBehavior.opaque,
                onTap: () => _editIntro(context, language),
                child: _editIcon(context),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          Text(
            data.intro.isEmpty
                ? l10n.partner_console_personal_intro_hint
                : data.intro,
            style: data.intro.isEmpty
                ? hintStyle
                : colors.textFirst.s14W400.copyWith(height: 1.3),
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          const MSXCommonDividerLine(lineHeight: MSXUIConstants.px_1),
          const SizedBox(height: MSXUIConstants.spacing12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.partner_console_welfare_desc,
                  style: colors.textFirst.s14W500.copyWith(height: 1.3),
                ),
              ),
              MSXConsoleSmallButton(
                key: MSXConsoleRegisterPageView.addWelfareKey(language),
                label: l10n.partner_console_add_desc,
                onTap: () => _addWelfare(context, language),
              ),
            ],
          ),
          const SizedBox(height: MSXUIConstants.spacing12),
          if (data.welfare.isEmpty)
            Text(l10n.partner_console_welfare_hint, style: hintStyle)
          else
            for (var i = 0; i < data.welfare.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. ',
                      style: colors.textFirst.s14W400.copyWith(height: 1.3),
                    ),
                    Expanded(
                      child: Text(
                        data.welfare[i],
                        style: colors.textFirst.s14W400.copyWith(height: 1.3),
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => controller.removeWelfare(language, i),
                      child: SvgPicture.asset(
                        'assets/images/icon/close.svg',
                        width: MSXUIConstants.px_16,
                        height: MSXUIConstants.px_16,
                        theme: SvgTheme(currentColor: colors.textThird),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
