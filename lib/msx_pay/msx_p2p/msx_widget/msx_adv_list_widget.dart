import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_check_fa_manager.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_p2p_auth_phone_alert.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXAdvListWidget extends StatelessWidget {
  const MSXAdvListWidget(
      {super.key,
      this.model,
      this.showLevelIcon = false,
      this.onItemTap,
      this.p2pConfig,
      required this.side,
      required this.ifEntrust,
      this.spotConfig,
      this.marginTop = 20});

  final MSXAdvModel? model; //数据类

  final bool showLevelIcon; //是否展示商家标识

  //item的点击事件 to商家主页page
  final ValueChanged<String?>? onItemTap;

  final MSXP2pMarketConfigModel? p2pConfig; //当前市场的p2p市场配置

  final MSXP2pSide side;
  final double marginTop;

  /// 商家中心需要数据
  final bool ifEntrust;
  final List<MSXCurrencyConfig>? spotConfig;

  @override
  Widget build(BuildContext context) {
    return _getBody(context);
  }

  String _getValueFormat(
      {String? value, int scale = 8, MSXRoundingMode mode = MSXRoundingMode.floor}) {
    return value?.toDecimalString(scale: scale, mode: mode) ?? '';
  }

  Widget _getBody(BuildContext context) {
    String? nickName = model?.user?.simple?.nickName;
    //商家中心显示币种logo和币种名称
    String? spotCurrency = "";
    String? spotCurrencyLogo = "";
    int coinDecimal = 8; //当前市场币种精度
    int moneyDecimal = 8; //当前市场金额精度
    if (ifEntrust) {
      spotCurrency = model?.market?.split("_")[0].toUpperCase();
      var p2pConfig = MSXP2pMarketConfigRepository()
          .getP2pMarketConfig(market: model?.market ?? "");
      coinDecimal = p2pConfig?.coinDecimal ?? 8;
      moneyDecimal = p2pConfig?.moneyDecimal ?? 8;
      // 币种logo
      var bean = spotConfig?.firstWhereOrNull((element) =>
          element.currency?.toLowerCase() == spotCurrency?.toLowerCase());
      spotCurrencyLogo = bean != null ? bean.logo : "";
    } else {
      coinDecimal = p2pConfig?.coinDecimal ?? 8;
      moneyDecimal = p2pConfig?.moneyDecimal ?? 8;
    }

    String minMaxAmountTx =
        '${_getValueFormat(value: model?.minAmount, scale: moneyDecimal)} ~ ${_getValueFormat(value: model?.maxAmount, scale: moneyDecimal)} ${model?.fiat}';
    String amountTx =
        '${_getValueFormat(value: model?.amount, scale: coinDecimal)} ${ifEntrust ? spotCurrency : p2pConfig?.symbol?.toUpperCase() ?? ''}';

    List<Widget> payList = [];
    model?.pays?.let((self) {
      payList = self.map((e) => _getPayIcon(iconUrl: e.icon)).toList();
    });

    return Container(
      padding: EdgeInsets.fromLTRB(
          MSXUIConstants.px_20, marginTop, MSXUIConstants.px_20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    ifEntrust
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: MSXJCNetWorkImage(
                              spotCurrencyLogo ?? "",
                              isCircle: true,
                              fit: BoxFit.fill,
                              placeholderWidget:
                              SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                            ),
                          )
                        : InkWell(
                            onTap: () {
                              onItemTap?.call(model?.userId);
                            },
                            child: Container(
                              height: 16,
                              width: 16,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.cvColors().textFirst,
                              ),
                              child: Center(
                                child: Text(
                                  nickName?.substring(0, 1) ?? '',
                                  style: context.font12().copyWith(
                                      color: context.cvColors().textInverseMain),
                                ),
                              ),
                            ),
                          ),
                    const SizedBox(
                      width: MSXUIConstants.px_6,
                    ),
                    Flexible(
                      child: InkWell(
                        onTap: () {
                          if (!ifEntrust) {
                            onItemTap?.call(model?.userId);
                          }
                        },
                        child: Text(
                          ifEntrust ? spotCurrency ?? "" : nickName ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.font14().copyWith(
                              height: 1,
                              color: context.cvColors().textFirst),
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 4,
                    ),
                    Visibility(
                        visible: showLevelIcon,
                        child: SvgPicture.asset(
                            context.asset(
                                MsximageAsset.assetSvgMsxP2pOtcMerchantAuthentication,
                                noDark: true),
                            width: MSXUIConstants.px_14,
                            height: MSXUIConstants.px_14))
                  ],
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    context.l10n().num_uno.format(
                        [model?.user?.merchant?.tradeCount?.toString() ?? '']),
                    style: context.font12().copyWith(
                        color: context.cvColors().textSecond),
                    strutStyle: const StrutStyle(forceStrutHeight: true),
                  ),
                  const SizedBox(
                    width: 6,
                  ),
                  Container(
                    width: 1,
                    height: 10,
                    color: context.cvColors().divideFirstLine,
                  ),
                  const SizedBox(
                    width: 6,
                  ),
                  Text(
                    '${model?.user?.merchant?.tradeRate}%',
                    style: context.font12().copyWith(
                        color: context.cvColors().textSecond),
                    strutStyle: const StrutStyle(forceStrutHeight: true),
                  )
                ],
              )
            ],
          ),
          const SizedBox(
            height: MSXUIConstants.px_16,
          ),
          Row(
            children: [
              Text(
                '${model?.symbol ?? ''}',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              ),
              Text(
                ' ${model?.price}',
                style: context.font21().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(
            height: MSXUIConstants.px_10,
          ),
          InkWell(
            onTap: () {
              _doBuyOrSell(context);
            },
            child: Row(
              children: [
                Expanded(
                    child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          context.l10n().jc_amounts,
                          style: context.font12().copyWith(
                              color:
                                  context.cvColors().textSecond),
                        ),
                        const SizedBox(
                          width: MSXUIConstants.px_6,
                        ),
                        Flexible(
                          child: Text(
                            amountTx,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.font12().copyWith(
                                color:
                                    context.cvColors().textFirst),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(
                      height: MSXUIConstants.px_6,
                    ),
                    Row(
                      children: [
                        Text(
                          context.l10n().otc_limit_price,
                          style: context.font12().copyWith(
                              color:
                                  context.cvColors().textSecond),
                        ),
                        const SizedBox(
                          width: 11,
                        ),
                        Flexible(
                          child: Text(minMaxAmountTx,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.font12().copyWith(
                                  color: context
                                      .cvColors()
                                      .textFirst)),
                        )
                      ],
                    )
                  ],
                )),
                // Text(
                //   '${model?.symbol ?? ''} ${model?.price}',
                //   style: context.h9().copyWith(
                //       color: side == MSXP2pSide.buy
                //           ? context.cvColors().positive
                //           : context.cvColors().negative),
                // )
              ],
            ),
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            // mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: payList,
                ),
              ),
              const SizedBox(
                width: 16,
              ),
              InkWell(
                onTap: () {
                  _doBuyOrSell(context);
                },
                child: Container(
                  height: MSXUIConstants.px_32,
                  padding:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 24),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: model?.isEnabledOrder == true
                          ? side == MSXP2pSide.buy
                              ? context.cvColors().positive
                              : context.cvColors().negative
                          : context.cvColors().bgIconBg,
                      borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    model?.isEnabledOrder == true
                        ? side == MSXP2pSide.buy
                            ? context.l10n().asset_seed_buy
                            : context.l10n().asset_seed_sell
                        : context.l10n().requirements_p2p,
                    style: context.font14().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: model?.isEnabledOrder == true
                            ? context.cvColors().textFirstWhiteBlack
                            : context.cvColors().textSecond),
                  ),
                ),
              )
            ],
          ),
          const SizedBox(
            height: 16,
          ),
        ],
      ),
    );
  }

  alertLimti(BuildContext context, MSXRiskLimitModel? limit) {
    if (limit == null || limit.safeBusinessType == null) {
      _doOrder(context);
      return;
    }
    MSXLoading.dismiss();
    int safeBusinessType = limit.safeBusinessType?.toInt() ?? 0;
    String safeBusinessTypeString = '';

    switch (safeBusinessType) {
      case 1:
        safeBusinessTypeString = context.l10n().user_login_pwd;
        break;
      case 3:
        safeBusinessTypeString = context.l10n().wallet_withdraw_phone_number;
        break;
      case 4:
        safeBusinessTypeString = context.l10n().google_code;
        break;
      case 5:
        safeBusinessTypeString = context.l10n().wallet_withdraw_email;
        break;
      default:
    }
    String time = limit.unLockTime?.toString() ?? '';
    String timeString = time.toTimeString(formate: 'yyyy-MM-dd HH:mm');

    String unlockHour = limit.hour?.toString() ?? '';

    showBasicDialog(
        context: context,
        title: context.l10n().suspend_p2p_sell,
        content: context
            .l10n()
            .suspend_p2p_sell_desc
            .format([safeBusinessTypeString, unlockHour, timeString]),
        positiveText: context.l10n().confirm);
  }

  void _doOrder(BuildContext context) {
    MSXLoading.show();
    MSXSecurityCheckFaManager()
        .checkSecurity(context, forcePass: side == MSXP2pSide.buy, () {
      MSXUserInfoManager().getUserInfoFromApi().then((value) {
        MSXLoading.dismiss();
        if (!(value?.isCreatLoginPwd ?? false)) {
          showBasicDialog(
              context: context,
              title: context.l10n().tips,
              content: context.l10n().creat_password_tips,
              negativeText: context.l10n().cancel,
              positiveText: context.l10n().go_create,
              positiveOnPressed: () {
                context.popHybrid();
                MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
              });
          return false;
        }

        if ((value?.authLevel ?? 0) > 0 &&
            value?.mobile.isNotNullOrEmpty == true) {
          if (side == MSXP2pSide.buy) {
            MSXP2pRepository().getP2pUserInfo().then((value) {
              if (value?.simple?.isBusiness() == true) {
                MSXLoading.dismiss();
                showBasicDialog(
                    context: context,
                    content: context.l10n().no_shop_buy,
                    positiveText: context.l10n().i_know);
              } else {
                _doNext(context);
              }
            }).onError((error, stackTrace) {
              MSXLoading.dismiss();
            });
          } else {
            /// 点击的是出售按钮，也要默认调用getP2pUserInfo()，保证后台数据有值
            MSXP2pRepository().getP2pUserInfo();
            _doNext(context);
          }
        } else {
          p2pAuthPhoneAlert(context);
        }
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  void _doNext(BuildContext context) {
    /*购买时无需校验支付方式，收款方式等*/
    if (side == MSXP2pSide.buy) {
      //跳转到购买页面
      _onPurchase(context);
    } else {
      //cici: handle buy or sell
      if (model?.pays != null && model?.pays?.isNotEmpty == true) {
        //获取支付方式
        MSXP2pRepository().getUserPayList().then((value) {
          if (value != null && value.isNotEmpty) {
            bool hasCommonPay = false;
            model?.pays?.forEach((element) {
              for (var element2 in value) {
                if (element2.status == 1 && element.payId == element2.payId) {
                  hasCommonPay = true;
                  break;
                }
              }
            });

            if (hasCommonPay) {
              //跳转到出售页面
              _onPurchase(context);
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
        }).onError((error, stackTrace) {
          MSXLoading.dismiss();
        });
      }
    }
  }

  void _doBuyOrSell(BuildContext context) {
    //购买出售的按钮点击事件
    if (MSXUserInfoManager().isLogin()) {
      if (model?.isEnabledOrder == true) {
        if (side == MSXP2pSide.sell) {
          MSXLoading.show();
          MSXWithdrawRepository().riskLimit(2).then((value) {
            alertLimti(context, value);
          });
        } else {
          _doOrder(context);
        }
      } else {
        _limitDialog(context, advertLimitInfo: model?.advertLimitInfo);
      }
    } else {
      pushToLogin();
    }
  }

  void _onPurchase(BuildContext context) {
    final m = model;
    if (m != null) {
      MSXLoading.dismiss();
      MSXP2pRouters.goP2pPurchase(context, model: m);
    }
  }

  void _limitDialog(BuildContext context, {MSXAdvertLimitInfo? advertLimitInfo}) {
    String? limitValue = advertLimitInfo?.limitValue ?? '';
    String content = '';
    switch (advertLimitInfo?.limitType) {
      case 0:
        content =
            context.l10n().less_then_min_complete_num.format([limitValue]);
        break;
      case 1:
        content =
            context.l10n().more_then_max_complete_num.format([limitValue]);
        break;
      case 2:
        content =
            context.l10n().more_then_max_place_order_num.format([limitValue]);
        break;
      case 3:
        content = context
            .l10n()
            .less_then_thirty_complete_rate
            .format(['$limitValue%']);
        break;
      case 4:
        content = context.l10n().not_match_country_limit;
        break;
      case 5:
        content = context.l10n().less_then_reg_num.format([limitValue]);
        break;
      case 6:
        content = context.l10n().less_then_sum_position.format([limitValue]);
        break;
      default:
        content = '';
        break;
    }
    showBasicDialog(
      context: context,
      content: content,
      positiveText: context.l10n().i_know,
    );
  }

  Widget _getPayIcon({String? iconUrl}) {
    if (iconUrl.isNotNullOrEmpty == true) {
      return SizedBox(
          width: MSXUIConstants.px_16,
          height: MSXUIConstants.px_16,
          child: MSXJCNetWorkImage(iconUrl!));
    } else {
      return Container();
    }
  }
}
