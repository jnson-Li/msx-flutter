import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
///进度提示卡片：请完成以下安全验证 1/2
class MsxSecurityAuthenticationProgressCardView extends StatelessWidget {
  final int checkedItem;
  final int totalCheck;

  const MsxSecurityAuthenticationProgressCardView(
      {super.key, required this.checkedItem, required this.totalCheck});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        // mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(
            context.l10n().first_verify,
            style: context.cvColors().textFirst.s14W400,
          ),),
          Text(
            "$checkedItem",
            style: context.cvColors().textFirst.s16W700,
          ),
          Text(
            "/$totalCheck",
            style: context.cvColors().textSecond.s16W700,
          ),
        ],
      ),
    );
  }
}
