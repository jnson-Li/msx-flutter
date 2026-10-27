import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_third_pay_main.dart';
import 'package:msx/msx_pay/msx_p2p/msx_commons/msx_p2p_keys.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_main.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_type_page.dart';

class MSXP2pMainPage extends StatefulWidget {
  const MSXP2pMainPage({super.key, required this.index, required this.type});

  //0:购买，1:出售
  final int index;

  //p2p-trading:场外交易，thrid-party：第三方支付
  final String type;

  @override
  MSXP2pMainPageState createState() => MSXP2pMainPageState();
}

class MSXP2pMainPageState extends State<MSXP2pMainPage> with WidgetsBindingObserver {
  late int _index;

  late String _type;

  int _c2cIndex = 0;

  bool _limitThirdPartyIcon = false;

  final _p2pRepository = MSXP2pRepository();

  late MSXCloseScreenController _closeScreenController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _closeScreenController = MSXCloseScreenController();
    _index = widget.index;
    _type = widget.type;
    if (Global.channelConfigModel?.appConfig?.hideC2C == false) {
      _getP2pUserInfo();
      _thirdPartyOfShow();
    }else{
      _c2cIndex = 1;  // 隐藏C2C
      _type == MSXP2pType.thridParty.value;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (!mounted) return;
    final ctx = context;
    switch (state) {
      case AppLifecycleState.resumed:
        _readClipboard(ctx);
        break;
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.paused:
        break;
      case AppLifecycleState.detached:
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  Future<void> _readClipboard(BuildContext context) async {
    final clipboardData = await Clipboard.getData('text/plain');
    final text = clipboardData?.text;
    // check clipboard text is c2c function ,this ad share
    if (text.isNotNullOrBlank && text!.toLowerCase().startsWith("juc2c")) {
      await Clipboard.setData(const ClipboardData(text: ''));
      final m = await _p2pRepository.parseAdvertByCode(text);
      if (m != null) {
        final tipBegin = context.l10n().c2c_jump_to;
        final tipEnd = context.l10n().c2c_share_to_ad;
        final tip = "$tipBegin[${m.user?.simple?.userName ?? ''}]$tipEnd";
        showBasicDialog(
          content: tip,
          positiveText: context.l10n().confirm,
          negativeText: context.l10n().cancel,
          positiveOnPressed: () {
            context.pop();
            _doNext(context, m);
          },
          context: context,
        );
      }
    }
  }

  void _doNext(BuildContext context, MSXAdvModel model) async {
    /*购买时无需校验支付方式，收款方式等*/
    if (model.types == 0) {
      //跳转到购买页面
      MSXP2pRouters.goP2pPurchase(context, model: model);
    } else {
      //cici: handle buy or sell
      if (model.pays != null && model.pays?.isNotEmpty == true) {
        List<MSXP2pPayMethodModel>? value = null;
        try {
          value = await MSXP2pRepository().getUserPayList();
        } catch (e) {
          MSXLoading.dismiss();
        }

        if (value != null && value.isNotEmpty) {
          bool hasCommonPay = false;
          model.pays?.forEach((element) {
            for (var element2 in value!) {
              if (element2.status == 1 && element.payId == element2.payId) {
                hasCommonPay = true;
                break;
              }
            }
          });

          if (hasCommonPay) {
            //跳转到出售页面
            MSXP2pRouters.goP2pPurchase(context, model: model);
            // _onPurchase(context);
          } else {
            MSXLoading.dismiss();
            showBasicDialog(
              context: context,
              title: context.l10n().jc_reminder,
              content: context.l10n().otc_sell_add_method_remind,
              negativeText: context.l10n().cancel,
              positiveText: context.l10n().otc_go_to_add_pay_method,
              positiveOnPressed: () {
                context.popHybrid();
                MSXP2pRouters.startP2PPersonalCenter(context);
              },
            );
          }
        } else {
          MSXLoading.dismiss();
          showBasicDialog(
            context: context,
            title: context.l10n().jc_reminder,
            content: context.l10n().otc_buy_no_pay_type2,
            positiveText: context.l10n().otc_go_to_add_pay_method,
            negativeText: context.l10n().cancel,
            positiveOnPressed: () {
              Navigator.of(context).pop();
              //P2P-跳转到支付方式的页面
              MSXP2pRouters().startPersonalChoosePayoutMethods(context);
            },
          );
        }
      }
    }
  }

  /// 场外交易、第三方支付进入页面，默认先调用OTC的getP2pUserInfo，保证后台数据有值
  void _getP2pUserInfo() {
    MSXP2pRepository().getP2pUserInfo();
  }

  void _thirdPartyOfShow() {
    _p2pRepository.getP2pTradeLimit().then((value) {
      setState(() {
        _limitThirdPartyIcon = value;
        MSXP2pTemporaryVariables()
            .setLimitThirdParty(mLimitThirdParty: _limitThirdPartyIcon);
        if (_limitThirdPartyIcon) {
          _type = MSXP2pType.p2pTrading.value;
        }
      });
    });
  }

  Widget _getBodyType() {
    return _type == MSXP2pType.thridParty.value
        ? MSXThirdPayMain(index: _index)
        : MSXP2pAdvMain(
            index: _index,
            closeScreenController: _closeScreenController,
            thirdPartyTap: () {
              setState(() {
                _type = MSXP2pType.thridParty.value;
              });
            },
            indexChange: (index) {
              setState(() {
                _c2cIndex = index;
              });
            },
          );
  }

  @override
  Widget build(BuildContext context) {
    _readClipboard(context);
    return Scaffold(
        appBar: MSXJCAppBar(
          titleWidgetCenter: true,
          titleWidget:_buildTitle(),
          actions: [
            Visibility(
                visible: _type == MSXP2pType.thridParty.value,
                child: InkWell(
                    onTap: () {
                      _closeScreenController.toCloseScreen();
                      if (MSXUserInfoManager().isLogin()) {
                        MSXP2pRouters.goP2pOrderList(context, index: _type);
                      } else {
                        pushToLogin();
                      }
                    },
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxSpotHistoryIcon),colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),))),
          ],
        ),
        body: SafeArea(child: _getBody()),
        resizeToAvoidBottomInset: false);
  }

  Widget _buildTitle(){
    if(_c2cIndex>0) {
     return Container(alignment: Alignment.center,child: Text(_getTitle(),style: context.cvColors().textFirst.s18W600,),);
    }else{
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _type = MSXP2pType.thridParty.value;
              });
            },
            child: Text(
              context.l10n().quick_buy_coin,
              style: context.font18().copyWith(
                  fontWeight: MSXFontWeightXT.w600,
                  color: _type == MSXP2pType.thridParty.value
                      ? context.cvColors().textFirst
                      : context.cvColors().textThird),
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          InkWell(
            onTap: () {
              setState(() {
                _type = MSXP2pType.p2pTrading.value;
              });
            },
            child: Text(
              context.l10n().flutter_outer_trade,
              style: context.font18().copyWith(
                  fontWeight: MSXFontWeightXT.w600,
                  color: _type == MSXP2pType.p2pTrading.value
                      ? context.cvColors().textFirst
                      : context.cvColors().textThird),
            ),
          ),
        ],
      );
    }

  }

  String _getTitle() {
    if (_type == MSXP2pType.thridParty.value) {
      return context.l10n().quick_buy_coin;
    } else {
      if (_c2cIndex == C2C) {
        return context.l10n().flutter_outer_trade;
      } else if (_c2cIndex == MSG) {
        return context.l10n().c2c_message;
      } else if (_c2cIndex == ORDER) {
        return context.l10n().flutter_home_popup_order_title;
      } else if (_c2cIndex == MINE) {
        return '';
      } else {
        return context.l10n().flutter_outer_trade;
      }
    }

  }

  Widget _getBody() {
    return _getBodyType();
  }

  void showBottom() {
    showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          height: 175,
          alignment: Alignment.center,
          padding: const EdgeInsets.only(top: 36),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const SizedBox(
                    width: 50,
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _type = MSXP2pType.p2pTrading.value;
                      });
                      context.popHybrid();
                    },
                    child: Column(
                      children: [
                        SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxThirdPayP2p),
                          width: 50,
                          height: 50,
                        ),
                        const SizedBox(
                          height: 15,
                        ),
                        Text(
                          context.l10n().flutter_outer_trade,
                          style: context.h3().copyWith(
                              fontWeight: MSXFontWeightXT.medium2,
                              color: context.cvColors().textFirst),
                        )
                      ],
                    ),
                  )
                ],
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        _type = MSXP2pType.thridParty.value;
                      });
                      context.popHybrid();
                    },
                    child: Column(
                      children: [
                        SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxThirdPaySelf),
                            width: 50,
                            height: 50),
                        const SizedBox(
                          height: 17,
                        ),
                        Text(
                          context.l10n().flutter_credit_card,
                          style: context.h3().copyWith(
                              fontWeight: MSXFontWeightXT.medium2,
                              color: context.cvColors().textFirst),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 50,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
