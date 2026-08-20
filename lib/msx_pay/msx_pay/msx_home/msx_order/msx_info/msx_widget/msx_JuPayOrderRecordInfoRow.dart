import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXPayOrderRecordInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final double leftWidth;
  final double rightWidth;
  final Widget? trailing;

  const MSXPayOrderRecordInfoRow({
    Key? key,
    required this.label,
    required this.value,
    required this.leftWidth,
    required this.rightWidth,
    this.trailing,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: leftWidth,
          child: Text(
            label,
            style: context.cvColors().textSecond.s14W400,
            softWrap: true,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: trailing != null ? rightWidth - 16 : rightWidth,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s14W500,
            softWrap: true,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}
