import 'package:msx/msx_common/msx_common_export.dart';

class MSXPlatformText extends StatelessWidget {
  final String platform; // juchain/eth/sol等
  final TextStyle platformStyle;
  final TextStyle defaultStyle;

  const MSXPlatformText({
    super.key,
    required this.platform,
  required this.platformStyle,
  required this.defaultStyle ,
  });

  @override
  Widget build(BuildContext context) {
    final template = context.l10n().receive_asset_on_diff_chain;
    final parts = template.split('%1\$s');

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: parts[0], style: defaultStyle),
          TextSpan(text: platform, style: platformStyle),
          if (parts.length > 1)
            TextSpan(text: parts[1], style: defaultStyle),
        ],
      ),
    );
  }
}