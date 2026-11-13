import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_user_center/msx_agreement/msx_agreement_data.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 本地协议展示页
///
/// 以原生页面展示服务条款 / 隐私协议的分语言文本，内容来自
/// [agreementSectionsByLang]，取代原先跳转 Zendesk WebView 的方式。
class MSXAgreementPage extends StatelessWidget {
  const MSXAgreementPage({super.key, required this.type});

  /// 展示的协议类型
  final MSXAgreementType type;

  @override
  Widget build(BuildContext context) {
    // 页面标题复用关于我们页对应的协议文案，保证口径一致
    final title = type == MSXAgreementType.userAgreement
        ? context.l10n().about_jc_user_agreement
        : context.l10n().about_jc_privacy;
    return Scaffold(
      appBar: MSXJCAppBar(title: title),
      body: _agreementBody(context),
    );
  }

  Widget _agreementBody(BuildContext context) {
    // 按当前语言取对应协议内容，未支持语言由数据层统一回退英文
    final sections = agreementSectionsByLang(
      type,
      MSXAppInfoManager().appInfo?.lang,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < sections.length; index++)
            _sectionWidget(context, sections[index]),
        ],
      ),
    );
  }

  Widget _sectionWidget(BuildContext context, MSXAgreementSection section) {
    if (section.isMainTitle) {
      // 协议主体信息区：主标题 + 更新时间，隐私协议再展示副标题说明
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.mainTitle ?? '',
            style: context.cvColors().textFirst.s28W500,
          ),
          if (section.updateTime?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              section.updateTime!,
              style: context.cvColors().textSecond.s14W400,
            ),
          ],
          if (section.subTitle?.isNotEmpty == true) ...[
            const SizedBox(height: 24),
            Text(
              section.subTitle!,
              style: context.cvColors().textSecond.s14W400,
            ),
          ],
        ],
      );
    }

    // 章节区：章节标题 + 正文段落，段落底部留白与 RN 保持一致
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          section.title ?? '',
          style: context.cvColors().textFirst.s16W500,
        ),
        const SizedBox(height: 12),
        for (final paragraph in section.content)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
              paragraph,
              style: context.cvColors().textSecond.s14W400,
            ),
          ),
      ],
    );
  }
}
