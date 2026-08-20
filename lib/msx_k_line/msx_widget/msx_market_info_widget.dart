import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXMarketInfoWidget extends StatelessWidget {
  final String item1Title;
  final Widget? icon1;
  final String item1Value;
  final GestureTapCallback? onTapItem1;

  final String item2Title;
  final Widget? icon2;
  final String item2Value;
  final GestureTapCallback? onTapItem2;

  final String item3Title;
  final Widget? icon3;
  final String item3Value;
  final GestureTapCallback? onTapItem3;

  final String item4Title;
  final Widget? icon4;
  final String item4Value;
  final GestureTapCallback? onTapItem4;

  const MSXMarketInfoWidget({
    super.key,
    required this.item1Title,
    required this.item1Value,
    required this.item2Title,
    required this.item2Value,
    required this.item3Title,
    required this.item3Value,
    required this.item4Title,
    required this.item4Value,
    this.onTapItem1,
    this.onTapItem2,
    this.onTapItem3,
    this.onTapItem4,
    this.icon1,
    this.icon2,
    this.icon3,
    this.icon4,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            MSX_InfoItem(
              title: item1Title,
              icon: icon1,
              value: item1Value,
              onTap: onTapItem1,
            ),
            SizedBox(height: 18),
            MSX_InfoItem(
              title: item3Title,
              icon: icon3,
              value: item3Value,
              onTap: onTapItem3,
            ),
          ],
        ),
        SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            MSX_InfoItem(
              title: item2Title,
              icon: icon2,
              value: item2Value,
              onTap: onTapItem2,
            ),
            SizedBox(height: 18),
            MSX_InfoItem(
              title: item4Title,
              icon: icon4,
              value: item4Value,
              onTap: onTapItem4,
            ),
          ],
        ),
      ],
    );
  }
}

class MSX_InfoItem extends StatelessWidget {
  final String title;
  final String value;
  final Widget? icon;
  final GestureTapCallback? onTap;

  const MSX_InfoItem({
    required this.title,
    required this.value,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.cvColors().textThird.s10W400,
          ),
          if (icon == null)
            Text(
              value,
              maxLines: 1,
              style: context.cvColors().textFirst.s10W400,
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon!,
                SizedBox(width: 2),
                Text(
                  value,
                  maxLines: 1,
                  style: context.cvColors().textFirst.s10W400,
                )
              ],
            )
        ],
      ),
    );
  }
}
