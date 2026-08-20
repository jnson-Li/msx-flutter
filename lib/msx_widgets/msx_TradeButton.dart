import 'package:flutter/material.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXTradeButtons extends StatefulWidget {
  const MSXTradeButtons(
      {Key? key,
      this.onLongChecked,
      this.onShortChecked,
      required this.longTitle,
      required this.shortTitle,
      required this.parentWidth})
      : super(key: key);

  final VoidCallback? onLongChecked;
  final VoidCallback? onShortChecked;
  final String longTitle;
  final String shortTitle;
  final double parentWidth;

  final paddingCenter = 2.0;

  @override
  State<MSXTradeButtons> createState() => MSX_TradeButtonsState();
}

class MSX_TradeButtonsState extends State<MSXTradeButtons> {
  var _longSelected = true;

  void _selectLong() {
    setState(() {
      _longSelected = true;
    });
    widget.onLongChecked?.call();
  }

  void _selectShort() {
    setState(() {
      _longSelected = false;
    });
    widget.onShortChecked?.call();
  }

  @override
  Widget build(BuildContext context) {
    final selectedTextStyle = TextStyle(
        color: MSXAppTheme.of(context).colors.white,
        fontSize: 14,
        fontWeight: MSXFontWeightXT.medium);
    final unSelectedTextStyle = TextStyle(
        color: MSXAppTheme.of(context).colors.textDisable,
        fontSize: 14,
        fontWeight: MSXFontWeightXT.medium);

    return Stack(children: [
      Align(
        alignment: Alignment.centerLeft,
        child: GestureDetector(
          onTap: _selectLong,
          child: Container(
            height: 30,
            width: widget.parentWidth / 2 + widget.paddingCenter,
            decoration: BoxDecoration(
                image: DecorationImage(
                    fit: BoxFit.fill,
                    image: AssetImage(_longSelected
                        ? MsximageAsset.assetPngMsxIconsCheckedTradeLong
                        : MsximageAsset.assetPngMsxIconsUncheckedTradeLong))),
            child: Center(
                child: Text(
              widget.longTitle,
              style: _longSelected ? selectedTextStyle : unSelectedTextStyle,
            )),
          ),
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: GestureDetector(
          onTap: _selectShort,
          child: Container(
            height: 30,
            width: widget.parentWidth / 2 + widget.paddingCenter,
            decoration: BoxDecoration(
                image: DecorationImage(
                    fit: BoxFit.fill,
                    image: AssetImage(!_longSelected
                        ? MsximageAsset.assetPngMsxIconsCheckedTradeShort
                        : MsximageAsset.assetPngMsxIconsUncheckedTradeShort))),
            child: Center(
                child: Text(
              widget.shortTitle,
              style: !_longSelected ? selectedTextStyle : unSelectedTextStyle,
            )),
          ),
        ),
      ),
    ]);
  }
}

// class MSXTradeButton extends StatelessWidget {
//   const MSXTradeButton({Key? key}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return ClipPath(
//         clipper: MSX_ButtonClipper(radius: 10),
//         child: SizedBox(
//           width: 200,
//           height: 100,
//           child: Container(
//             color: Colors.red,
//           ),
//         ));
//   }
// }

// enum MSXTradeButtonDirection {
//   LEFT,
//   RIGHT,
// }
//
// class MSX_ButtonClipper extends CustomClipper<Path> {
//   // 圆角弧度
//   final double radius;
//   // 梯形角度坡度
//   final double angleWidth;
//   // 梯形方向 左 和 右
//   final MSXTradeButtonDirection direction;
//   MSX_ButtonClipper({
//     required this.radius,
//     this.direction = MSXTradeButtonDirection.RIGHT,
//     this.angleWidth = 50.0
//   });
//
//   @override
//   getClip(Size size) {
//     Path path = Path();
//     switch (direction) {
//       case MSXTradeButtonDirection.LEFT:
//         break;
//
//       default:
//         double angleWidth1 = angleWidth;
//
//         path
//           ..lineTo(0.0, size.height - radius)
//           ..quadraticBezierTo(
//             0.0,
//             size.height,
//             radius,
//             size.height,
//           )
//           ..lineTo(size.width - radius - angleWidth1, size.height)
//           ..quadraticBezierTo(
//             size.width - angleWidth1,
//             size.height,
//             size.width - angleWidth1 + radius,
//             size.height - radius * atan(30.0),
//           )
//           ..lineTo(size.width, 0)
//           ..close();
//     }
//
//     // path.arcToPoint(Offset(size.width - 10, 10), radius: Radius.circular(10));
//     // path.lineTo(size.width - 30, size.height-10);
//     // path.lineTo(0, size.height);
//     return path;
//   }
//
//   @override
//   bool shouldReclip(covariant CustomClipper oldClipper) {
//     return true;
//   }
// }
