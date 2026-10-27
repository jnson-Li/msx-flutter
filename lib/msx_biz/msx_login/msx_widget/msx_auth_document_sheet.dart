import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';

/// 正文与更新时间同步自 RN 登录页的 TermService / PrivacyProtection 本地化数据。
/// 直接渲染本地资源，协议阅读不依赖登录态、网络或原生 WebView。
class MSXAuthDocumentSheet extends StatelessWidget {
  const MSXAuthDocumentSheet({super.key, this.privacy = false});
  final bool privacy;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n();
    final title = (privacy
            ? strings.auth_privacy_link
            : strings.auth_terms_link)
        .replaceAll(RegExp(r'[《》]'), '');
    final updated =
        privacy ? strings.auth_privacy_updated : strings.auth_terms_updated;
    final body = privacy ? strings.auth_privacy_body : strings.auth_terms_body;
    final headings =
        (privacy ? strings.auth_privacy_headings : strings.auth_terms_headings)
            .split('\n')
            .toSet();
    // 弹框头部：标题与更新时间组合在同一容器内，与右侧关闭按钮垂直居中对齐；下方正文独立滚动，字号14px，行高18px。
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .9,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          style: context.cvColors().textFirst.s18W500),
                      const SizedBox(height: 4),
                      Text(
                        updated,
                        style: context
                            .cvColors()
                            .textThird
                            .s14W400
                            .copyWith(height: 18 / 14),
                      ),
                    ],
                  ),
                ),
                IconButton(
                    key: const ValueKey('auth-document-close'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20)),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
                child: SingleChildScrollView(
                    key: const ValueKey('auth-document-body'),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final paragraph in body.split('\n\n'))
                            Padding(
                                padding: EdgeInsets.only(
                                    top: headings.contains(paragraph) ? 20 : 0,
                                    bottom: 12),
                                child: Text(paragraph,
                                    style: headings.contains(paragraph)
                                        ? context
                                            .cvColors()
                                            .textFirst
                                            .s14W600
                                            .copyWith(height: 18 / 14)
                                        : context
                                            .cvColors()
                                            .textFirst
                                            .s14W400
                                            .copyWith(height: 18 / 14))),
                        ]))),
            const SizedBox(height: 16),
            msxAuthButton(context, strings.jc_sure,
                key: const ValueKey('auth-document-confirm'),
                onTap: () => Navigator.pop(context)),
          ]),
        ),
      ),
    );
  }
}
