import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_theme/msx_typography.dart';

///限价单，市价单选择弹窗
void showBTCsnCouponValueSelectDialog(BuildContext context,
    {double? top, //距离顶部距离
    double? width,
    String? orderLayout,
    List<String>? list,
    required ValueChanged<String> onChanged}) {
  var isLeft = orderLayout == 'left';
  Widget contentWidget;
  if (isLeft) {
    contentWidget = Stack(
      children: [
        Positioned(
          width: width,
          height: 148,
          top: top,
          left: 16,
          child: MSXSelectBTCsnCouponValueDialog(
            list: list,
            onChanged: (value) {
              onChanged.call(value);
            },
          ),
        )
      ],
    );
  } else {
    contentWidget = Stack(
      children: [
        Positioned(
          width: width,
          top: top,
          right: 12,
          height: 148,
          child: MSXSelectBTCsnCouponValueDialog(
            list: list,
            onChanged: (value) {
              onChanged.call(value);
            },
          ),
        )
      ],
    );
  }
  showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      useSafeArea: false,
      builder: (context) {
        return contentWidget;
      });
}

class MSXSelectBTCsnCouponValueDialog extends StatelessWidget {
  const MSXSelectBTCsnCouponValueDialog(
      {super.key, required this.onChanged, this.list});

  final ValueChanged<String> onChanged;

  final List<String>? list;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          boxShadow: [
            BoxShadow(
              color: context.cvColors().blackWhiteA8,
              blurRadius: 2, //阴影模糊程度
              spreadRadius: 2, //阴影扩散程度
            )
          ],
          borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(3), bottomRight: Radius.circular(3))),
      child: ListView.builder(
          padding: EdgeInsets.zero,
          itemBuilder: _itemBuilder,
          shrinkWrap: true,
          itemCount: list?.length ?? 0),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    String? title = list?[index];
    return InkWell(
      onTap: () {
        title?.let((self) => onChanged.call(self));
        Navigator.of(context).pop();
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 10, left: 10, right: 10),
        child: Text(
          title ?? '',
          style: context
              .h8()
              .copyWith(color: context.cvColors().textFirst),
        ),
      ),
    );
  }
}
