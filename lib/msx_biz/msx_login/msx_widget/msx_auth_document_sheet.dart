import 'dart:math' as math;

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
        // 设计稿弹层高度 659px（含底部 34px Home 区，由 SafeArea 提供），
        // 内容区为 625px；小屏设备限制在屏幕高度 90% 以内。
        height: math.min(625.0, MediaQuery.sizeOf(context).height * .9),
        child: Padding(
          // 设计稿：标题顶部距弹层顶边 12px，左右边距 16px，底部按钮距底 16px。
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // 头部行顶部对齐：标题顶边即为 12px 上边距，不再受关闭按钮 48px 点击区居中影响。
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          style: context.cvColors().textFirst.s18W500),
                      // 设计稿：标题与更新时间间距 2px，更新时间 12px，行高 1.3。
                      const SizedBox(height: 2),
                      Text(
                        updated,
                        style: context
                            .cvColors()
                            .textThird
                            .s12W400
                            .copyWith(height: 1.3),
                      ),
                    ],
                  ),
                ),
                // 关闭按钮：视觉图标 16px 靠右、距头部顶部 8px（设计稿），
                // 点击区保持 44x44 的最小触控尺寸，并保留 IconButton 的按钮语义与读屏标签。
                IconButton(
                  key: const ValueKey('auth-document-close'),
                  onPressed: () => Navigator.pop(context),
                  tooltip: strings.close,
                  iconSize: 16,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.only(top: 8),
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            // 设计稿：标题块底部到正文顶部 24px（头部底部 8px + 正文顶部 16px）。
            // 关闭按钮 44px 点击区使头部行比标题块高约 2px，这里扣除，保证视觉间距仍为 24px。
            const SizedBox(height: 22),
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
            // 设计稿：正文底部 8px + 按钮组上内边距 16px = 24px，按钮高度 40px。
            const SizedBox(height: 24),
            msxAuthButton(context, strings.jc_sure,
                height: 40,
                key: const ValueKey('auth-document-confirm'),
                onTap: () => Navigator.pop(context)),
          ]),
        ),
      ),
    );
  }
}
