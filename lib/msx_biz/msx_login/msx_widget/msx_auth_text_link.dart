import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 登录域下划线文字共用样式；邮箱说明也复用它，避免链接与正文基线不一致。
TextStyle msxAuthUnderlineStyle(BuildContext context) =>
    context.cvColors().textFirst.s14W400.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: context.cvColors().textFirst,
        );

class MSXAuthTextLink extends StatelessWidget {
  const MSXAuthTextLink(this.text,
      {super.key, this.onTap, this.underlined = true, this.color});
  final String text;
  final VoidCallback? onTap;
  final bool underlined;
  final Color? color;
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 40),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            alignment: Alignment.centerLeft),
        child: Text(text,
            style: msxAuthUnderlineStyle(context).copyWith(
                color: color ?? context.cvColors().textFirst,
                decoration: underlined
                    ? TextDecoration.underline
                    : TextDecoration.none)),
      );
}

/// 邮箱是普通文本而非正则表达式，星号脱敏及加号地址都能安全显示下划线。
class MSXAuthEmailNotice extends StatelessWidget {
  const MSXAuthEmailNotice({super.key, required this.account});
  final String account;
  @override
  Widget build(BuildContext context) {
    final parts = context.l10n().auth_email_sent.split(r'%1$s');
    return Text.rich(
        TextSpan(children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0)
              TextSpan(text: account, style: msxAuthUnderlineStyle(context)),
            TextSpan(text: parts[i]),
          ],
        ]),
        style: context.cvColors().textThird.s14W400.copyWith(height: 1.4));
  }
}
