import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 注册页预览：模拟受邀人打开注册链接时看到的页面，表单不可操作。
///
/// 上方为注册表单示意（邮箱、可收起的邀请码），下方为合伙人档案（个人介绍与福利描述），
/// 存在多种语言时可切换查看。
class MSXConsoleRegisterPreviewPage extends StatefulWidget {
  const MSXConsoleRegisterPreviewPage({
    super.key,
    required this.profile,
    this.inviteCode = '',
  });

  final MSXRegisterProfile profile;
  final String inviteCode;

  static const inviteToggleKey = Key('partner_console_preview_invite_toggle');
  static const inviteFieldKey = Key('partner_console_preview_invite_field');

  static Key languageKey(MSXRegisterLanguage language) =>
      Key('partner_console_preview_language_${language.name}');

  @override
  State<MSXConsoleRegisterPreviewPage> createState() =>
      _MSXConsoleRegisterPreviewPageState();
}

class _MSXConsoleRegisterPreviewPageState
    extends State<MSXConsoleRegisterPreviewPage> {
  bool _inviteExpanded = true;
  late MSXRegisterLanguage? _language =
      widget.profile.languages.isEmpty ? null : widget.profile.languages.first;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(title: l10n.partner_console_preview_title),
      body: ListView(
        padding: const EdgeInsets.all(MSXUIConstants.spacing16),
        children: [
          Text(
            l10n.partner_console_preview_mode_hint,
            style: colors.textThird.s12W400.copyWith(height: 1.3),
          ),
          const SizedBox(height: MSXUIConstants.spacing16),
          Text(
            l10n.partner_console_preview_create_account,
            style: colors.textFirst.s24W600.copyWith(height: 1.3),
          ),
          const SizedBox(height: MSXUIConstants.spacing24),
          _label(context, l10n.partner_console_preview_email),
          _fakeInput(context, l10n.partner_console_preview_email_hint),
          const SizedBox(height: MSXUIConstants.spacing16),
          // 邀请码：可收起展开，展开时预填当前邀请码
          GestureDetector(
            key: MSXConsoleRegisterPreviewPage.inviteToggleKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _inviteExpanded = !_inviteExpanded),
            child: Row(
              children: [
                _label(context, l10n.partner_console_preview_invite_optional),
                const SizedBox(width: MSXUIConstants.spacing4),
                SvgPicture.asset(
                  _inviteExpanded
                      ? 'assets/images/icon/arrow_up_s_line.svg'
                      : 'assets/images/icon/arrow_down_s_line.svg',
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                  theme: SvgTheme(currentColor: colors.textFirst),
                ),
              ],
            ),
          ),
          if (_inviteExpanded)
            KeyedSubtree(
              key: MSXConsoleRegisterPreviewPage.inviteFieldKey,
              child: _fakeInput(context, widget.inviteCode, filled: true),
            ),
          const SizedBox(height: MSXUIConstants.spacing24),
          MSXGeneralButton(
            label: l10n.partner_console_preview_next,
            size: MSXGeneralButtonSize.s48,
            expanded: true,
            enabled: false,
          ),
          const SizedBox(height: MSXUIConstants.spacing24),
          if (widget.profile.languages.length > 1) _languageSwitcher(context),
          if (_language != null) _profileCard(context, _language!),
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing8),
      child: Text(
        text,
        style: context.cvColors().textFirst.s14W400.copyWith(height: 1.3),
      ),
    );
  }

  Widget _fakeInput(BuildContext context, String text, {bool filled = false}) {
    final colors = context.cvColors();
    return Container(
      height: MSXUIConstants.px_48,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing12),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
      ),
      child: Text(
        text,
        style: (filled ? colors.textFirst : colors.textThird)
            .s14W400
            .copyWith(height: 1.3),
      ),
    );
  }

  Widget _languageSwitcher(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing12),
      child: Wrap(
        spacing: MSXUIConstants.spacing8,
        runSpacing: MSXUIConstants.spacing8,
        children: [
          for (final language in widget.profile.languages)
            MSXConsoleSmallButton(
              key: MSXConsoleRegisterPreviewPage.languageKey(language),
              label: language.nativeName,
              onTap: () => setState(() => _language = language),
            ),
        ],
      ),
    );
  }

  Widget _profileCard(BuildContext context, MSXRegisterLanguage language) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final data = widget.profile.profileOf(language);
    final textStyle = colors.textFirst.s14W400.copyWith(height: 1.3);
    return MSXConsoleSectionCard(
      margin: EdgeInsets.zero,
      title: widget.profile.name.isEmpty
          ? l10n.partner_console_my_profile(language.nativeName)
          : widget.profile.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.intro.isEmpty
                ? l10n.partner_console_personal_intro_hint
                : data.intro,
            style: data.intro.isEmpty
                ? colors.textThird.s12W400.copyWith(height: 1.3)
                : textStyle,
          ),
          if (data.welfare.isNotEmpty) ...[
            const SizedBox(height: MSXUIConstants.spacing16),
            Text(
              l10n.partner_console_welfare_desc,
              style: colors.textFirst.s14W500.copyWith(height: 1.3),
            ),
            for (var i = 0; i < data.welfare.length; i++) ...[
              const SizedBox(height: MSXUIConstants.spacing8),
              Text('${i + 1}. ${data.welfare[i]}', style: textStyle),
            ],
          ],
        ],
      ),
    );
  }
}
