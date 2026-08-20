import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_personal_center_model.dart';

typedef C2cSelectIndexCallBack = Function(dynamic model);

Future showMarketCrpyto(
    BuildContext context,
    MSXP2pMarketConfigModel selectModel,
    List<MSXP2pMarketConfigModel> fiats,
    bool isShowIcon,
    C2cSelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXC2cCryptoListSearch(
            selectModel: selectModel,
            list: fiats,
            title: context.l10n().choose_coin,
            isShowHint: true,
            isShowIcon: isShowIcon,
            callBack: callBack);
      });
}

Future showPayMethods(BuildContext context, MSXAllPaymentMethodModel selectModel,
    List<MSXAllPaymentMethodModel> fiats, C2cSelectIndexCallBack callBack) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXC2cCryptoListSearch(
            selectModel: selectModel,
            list: fiats,
            title: context.l10n().payment_method,
            isShowHint: false,
            isShowIcon: true,
            callBack: callBack);
      });
}

// ignore: must_be_immutable
class MSXC2cCryptoListSearch extends StatefulWidget {
  dynamic selectModel;
  List<dynamic> list;

  C2cSelectIndexCallBack callBack;
  String title;
  bool isShowHint;
  bool isShowIcon;

  MSXC2cCryptoListSearch(
      {super.key,
      required this.selectModel,
      required this.list,
      required this.title,
      required this.callBack,
      required this.isShowHint,
      required this.isShowIcon});

  @override
  State<StatefulWidget> createState() {
    return MSX_C2cCryptoListSearch();
  }
}

class MSX_C2cCryptoListSearch extends State<MSXC2cCryptoListSearch> {
  List<dynamic>? searchFiats;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.6,
      child: Padding(
        padding: const EdgeInsets.only(left: 20.0, right: 20.0),
        child: Column(
          children: [
            SizedBox(
              height: 16.0,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
              ),
            ),
            SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  widget.title,
                  style: context.font18().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
            Visibility(
              visible: widget.isShowHint,
              child: SizedBox(
                height: 32,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    context.l10n().c2c_support_pay_methods,
                    style: context.font14().copyWith(
                          color: context.cvColors().textDisable,
                          fontWeight: MSXFontWeightXT.w500,
                        ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                children: getFiatList(),
              ),
            )
          ],
        ),
      ),
    );
  }

  List<Widget> getFiatList() {
    if (searchFiats == null) {
      List<Widget> list =
          widget.list.map((e) => getWidget(widget.selectModel, e)).toList();

      return list;
    } else {
      List<Widget> list =
          searchFiats!.map((e) => getWidget(widget.selectModel, e)).toList();
      return list;
    }
  }

  Widget getWidget(dynamic select, dynamic model) {
    return InkWell(
      onTap: () {
        if (model != null) {
          widget.callBack(model);
        }
        context.pop();
      },
      child: SizedBox(
        height: 48.0,
        child: Row(
          children: [
            Visibility(
              visible: widget.isShowIcon ?? true,
              child: getContent(model),
            ),
            const SizedBox(
              width: 8,
            ),
            getText(model),
            getSelectArrow(model)
          ],
        ),
      ),
    );
  }

  Widget getSelectArrow(dynamic model) {
    var select = false;

    if ((model is MSXP2pMarketConfigModel) &&
        (widget.selectModel is MSXP2pMarketConfigModel)) {
      select = model.symbol == widget.selectModel.symbol;
    } else if ((model is MSXAllPaymentMethodModel) &&
        (widget.selectModel is MSXAllPaymentMethodModel)) {
      select = model.id == widget.selectModel.id;
    }

    if (select) {
      return Expanded(
          child: Align(
        alignment: Alignment.centerRight,
        child: SvgPicture.asset(MsximageAsset.assetSvgMsxThirdFiatSearchBoxSelect),
      ));
    } else {
      return const SizedBox(
        width: 0,
        height: 0,
      );
    }
  }

  Widget getText(dynamic model) {
    String text = '';

    if (model is MSXP2pMarketConfigModel) {
      text = model.symbol?.toUpperCase() ?? '';
    } else if (model is MSXAllPaymentMethodModel) {
      text = model.payName ?? '';
    }
    return Text(
      text,
      style: context.h2().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.medium),
    );
  }

  Widget getContent(dynamic model) {
    if (model is MSXP2pMarketConfigModel) {
      return Container(
        width: 24,
        height: 24,
        child: MSXJCNetWorkImage(
          MSXAppInfoManager().getCryptoIcon(model.symbol ?? ''),
          placeholderWidget: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
                color: context.cvColors().cryptoBg,
                borderRadius: const BorderRadius.all(Radius.circular(12))),
            child: Center(
                child: Text(
              model.symbol?.substring(0, 1) ?? '',
              style: context.font14().copyWith(),
            )),
          ),
        ),
      );
    } else {
      String? imageUrl;
      if (model is MSXAllPaymentMethodModel) {
        imageUrl = model.icon;
      } else {
        imageUrl = model.imgUrl;
      }
      return SizedBox(
        width: 24,
        height: 24,
        child: MSXJCNetWorkImage(
          imageUrl ?? '',
          placeholderWidget: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: const BorderRadius.all(Radius.circular(12))),
          ),
        ),
      );
    }
  }
}
