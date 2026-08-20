import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

enum MSXThirdPaySelectBgType { coin, payment, fiat }

class MSXThirdPaySelectBg extends StatefulWidget {
  final MSXThirdPaySelectBgType type;
  final String title;
  final MSXPayCryptosModel? crypto;
  final MSXPayMethodsModel? method;
  final MSXPayFiatModel? fiat;
  final String? placehold;

  const MSXThirdPaySelectBg(
      {super.key,
      required this.type,
      required this.title,
      this.crypto,
      this.method,
      this.fiat,
      this.placehold});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPaySelectBg();
  }
}

class MSX_ThirdPaySelectBg extends State<MSXThirdPaySelectBg> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: context.h8().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: MSXFontWeightXT.regular),
        ),
        const SizedBox(
          height: 4,
        ),
        Container(
          padding: const EdgeInsets.only(left: MSXUIConstants.px_12, right: MSXUIConstants.px_12),
          height: 46,
          // color: context.cvColors().red,
          decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
            border: Border.all(
              width: 1,
              color:  context.cvColors().bgSecond,
            ),
           borderRadius: const BorderRadius.all(Radius.circular(8))),
          child: showPlacehold()
              ? Row(
                  children: [
                    Text(
                      widget.placehold ?? '',
                      style: context.h2().copyWith(
                          color: context.cvColors().textSecond),
                    )
                  ],
                )
              : Row(
                  children: [
                    getLogWidget(),
                    const SizedBox(
                      width: 8,
                    ),
                    Text(
                      getName(),
                      style: context.cvColors().textFirst.s14W500,
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child:SvgPicture.asset(context.assetNoDark(MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown),    colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcIn)),
                      ),
                    )
                  ],
                ),
        )
      ],
    );
  }

  bool showPlacehold() {
    switch (widget.type) {
      case MSXThirdPaySelectBgType.coin:
        if (widget.crypto == null) {
          return true;
        }
        return false;
      case MSXThirdPaySelectBgType.fiat:
        if (widget.fiat == null) {
          return true;
        }
        return false;
      case MSXThirdPaySelectBgType.payment:
        if (widget.method == null) {
          return true;
        }
        return false;

      default:
        return false;
    }
  }

  Widget getLogWidget() {
    if (widget.type == MSXThirdPaySelectBgType.coin ||
        widget.type == MSXThirdPaySelectBgType.payment) {
      return SizedBox(
        width: widget.type == MSXThirdPaySelectBgType.coin ? 20 : 31,
        height: 20,
        child: MSXJCNetWorkImage(
          getUrl(),
          fit: BoxFit.contain,
          placeholderWidget: Container(
            color: context.cvColors().inputBackground,
          ),
          isCircle: widget.type == MSXThirdPaySelectBgType.coin ? true : false,
        ),
      );
    } else {
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
            color: getFiatColor(),
            borderRadius: const BorderRadius.all(Radius.circular(11))),
        child: Center(
          child: Text(
            widget.fiat?.symbol ?? "",
            style: context.h5().copyWith(color: context.cvColors().textWhite),
          ),
        ),
      );
    }
  }

  String getName() {
    switch (widget.type) {
      case MSXThirdPaySelectBgType.coin:
        return widget.crypto?.crypto ?? "";
      case MSXThirdPaySelectBgType.payment:
        return widget.method?.method ?? "";
      case MSXThirdPaySelectBgType.fiat:
        return widget.fiat?.fiat ?? "";
    }
  }

  Color getFiatColor() {
    String colorCode = widget.fiat?.colorCode ?? "";

    if (colorCode.isEmpty) {
      return context.cvColors().inputBackground;
    }
    return MSXColorExt.fromHex(colorCode);
  }

  String getUrl() {
    if (widget.type == MSXThirdPaySelectBgType.coin) {
      return widget.crypto?.imgUrl ?? "";
    }
    return widget.method?.iconUrl ?? "";
  }
}
