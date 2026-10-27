import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_text_link.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';

/// 验证帮助只解释当前验证方式，不替用户重置或绕过任何服务端安全项。
Future<void> showMSXAuthHelp(BuildContext context,
        {required bool authenticator,
        String account = '',
        VoidCallback? onReset}) =>
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (sheet) => SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text(context.l10n().auth_code_help,
                                style: context.cvColors().textFirst.s18W500)),
                        IconButton(
                            onPressed: () => Navigator.pop(sheet),
                            icon: const Icon(Icons.close, size: 20))
                      ]),
                      const SizedBox(height: 16),
                      Text(context.l10n().auth_help_steps,
                          style: context
                              .cvColors()
                              .textFirst
                              .s14W400
                              .copyWith(height: 1.8)),
                      if (onReset != null)
                        Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(context.l10n().auth_help_reset_prompt,
                                      style:
                                          context.cvColors().textFirst.s14W400),
                                  MSXAuthTextLink(
                                      context.l10n().auth_reset_security,
                                      key: const ValueKey('auth-help-reset'),
                                      onTap: () {
                                    Navigator.pop(sheet);
                                    onReset();
                                  }),
                                ])),
                      const SizedBox(height: 24),
                      msxAuthButton(context, context.l10n().jc_i_know,
                          onTap: () => Navigator.pop(sheet)),
                    ]))));
