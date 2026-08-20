import 'dart:async';

import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

enum MSXThirdGetIconsType { coin, payment, fiat }
typedef ThirdPayInputCallBack = Function();
typedef ThirdPayInputCanTradeCallBack = Function(bool can);

class MSXThirdGetIconsBg extends StatefulWidget {
  final MSXThirdGetIconsType type;
  final String title;
  final MSXPayCryptosModel? crypto;
  final MSXPayMethodsModel? method;
  final MSXPayFiatModel? fiat;
  final MSXThirdPayTradeType? thirdPayTradeType;
  final String? placehold;
  final TextEditingController? contraoller;
  final ThirdPayInputCallBack? callBack;
  final ThirdPayInputCanTradeCallBack? tradeCallBack;

  const MSXThirdGetIconsBg(
      {super.key,
      required this.type,
      required this.title,
      this.crypto,
      this.method,
      this.fiat,
      this.placehold,
      this.contraoller,
      this.thirdPayTradeType,
      this.callBack,
      this.tradeCallBack,});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPaySelectBg();
  }
}

class MSX_ThirdPaySelectBg extends State<MSXThirdGetIconsBg> {

   Timer? _debounceTimer;
  late final Duration _debounceDuration;
   @override
  void initState() {
    super.initState();
    _debounceDuration=const Duration(seconds: 1);
  }

   /**
    * 搜索改变回调
    */
   void _onTextChanged(String text) {
     // 每次输入时取消之前的计时器
     _debounceTimer?.cancel();
     // 启动新的计时器
     _debounceTimer = Timer(_debounceDuration, () {
       // 用户停止输入后触发回调
       //回调
       widget.tradeCallBack!(true);
     });
   }
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: context.cvColors().textFirst.s14W400,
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
                    Expanded(child: TextField(
                      enabled: false,
                      controller: widget.contraoller,
                      style:context.cvColors().textFirst.s14W500,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          border: InputBorder.none,
                          isCollapsed: true,
                          hintText: widget.thirdPayTradeType==MSXThirdPayTradeType.buy?context.l10n().please_enter_payment_amount_first:context.l10n().please_enter_sell_amount_first,
                          hintStyle: TextStyle(
                              color: context.cvColors().textIconCommonQuaternary,
                              fontSize: 14)

                      ),
                      onChanged: (value){
                        // if (value.isNotEmpty) {
                        //   _onTextChanged(value);
                        // }
                      },
                    )),
                    InkWell(
                      onTap: (){
                        if (widget.callBack != null) {
                          widget.callBack!();
                        }
                      },
                      child: Row(
                        children: [
                          getLogWidget(),
                          const SizedBox(
                            width: 6,
                          ),
                          Text(
                            getName(),
                            style: context.cvColors().textFirst.s14W500,
                          ),
                          const SizedBox(
                            width: 6,
                          ),
                          SvgPicture.asset(context.assetNoDark(MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown),    colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst,
                              BlendMode.srcIn)),
                        ],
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
      case MSXThirdGetIconsType.coin:
        if (widget.crypto == null) {
          return true;
        }
        return false;
      case MSXThirdGetIconsType.fiat:
        if (widget.fiat == null) {
          return true;
        }
        return false;
      case MSXThirdGetIconsType.payment:
        if (widget.method == null) {
          return true;
        }
        return false;

      default:
        return false;
    }
  }

  Widget getLogWidget() {
    if (widget.type == MSXThirdGetIconsType.coin ||
        widget.type == MSXThirdGetIconsType.payment) {
      return SizedBox(
        width: widget.type == MSXThirdGetIconsType.coin ? 18 : 31,
        height: 18,
        child: MSXJCNetWorkImage(
          getUrl(),
          fit: BoxFit.contain,
          placeholderWidget: Container(
            color: context.cvColors().inputBackground,
          ),
          isCircle: widget.type == MSXThirdGetIconsType.coin ? true : false,
        ),
      );
    } else {
      return getIcons(widget.fiat);
    }
  }
   Widget getIcons(MSXPayFiatModel? model){
     if(model?.id==169){
       return SvgPicture.asset(width: 220,height: 20,MsximageAsset.assetSvgMsxThirdIcThirdPayZfb);
     }else{
       return Container(
         width: 20,
         height: 20,
         decoration: BoxDecoration(
             color: getFiatColor(),
             borderRadius: const BorderRadius.all(Radius.circular(10))),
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
      case MSXThirdGetIconsType.coin:
        return widget.crypto?.crypto ?? "";
      case MSXThirdGetIconsType.payment:
        return widget.method?.method ?? "";
      case MSXThirdGetIconsType.fiat:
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
    if (widget.type == MSXThirdGetIconsType.coin) {
      return widget.crypto?.imgUrl ?? "";
    }
    return widget.method?.iconUrl ?? "";
  }
}
