import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_document_sheet.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 登录/注册共用协议入口，展示 RN 原文，并在销毁时释放文字点击监听。
class MSXAuthTerms extends StatefulWidget {
  const MSXAuthTerms({super.key, this.isLogin = false});
  final bool isLogin;

  @override
  State<MSXAuthTerms> createState() => _MSXAuthTermsState();
}

class _MSXAuthTermsState extends State<MSXAuthTerms> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()
    ..onTap = () => _open(false);
  late final TapGestureRecognizer _privacy = TapGestureRecognizer()
    ..onTap = () => _open(true);

  void _open(bool privacy) {
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
        builder: (_) => MSXAuthDocumentSheet(privacy: privacy));
  }

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = context.cvColors().textFirst.s12W400;
    final strings = context.l10n();
    // 保留现有各语言的同意提示句式，只替换为 RN 两份协议对应的名称。
    final notice = (widget.isLogin
            ? strings.auth_login_terms_notice
            : strings.auth_register_terms_notice)
        .replaceAll(strings.tfa_user_agreement, strings.auth_terms_link)
        .replaceAll(strings.tfa_privacy_policy, strings.auth_privacy_link);
    return EasyRichText(
      notice,
      textAlign: TextAlign.center,
      defaultStyle: context.cvColors().textThird.s12W400.copyWith(height: 1.5),
      patternList: [
        EasyRichTextPattern(
            targetString: RegExp.escape(strings.auth_terms_link),
            recognizer: _terms,
            style: style),
        EasyRichTextPattern(
            targetString: RegExp.escape(strings.auth_privacy_link),
            recognizer: _privacy,
            style: style),
      ],
    );
  }
}
