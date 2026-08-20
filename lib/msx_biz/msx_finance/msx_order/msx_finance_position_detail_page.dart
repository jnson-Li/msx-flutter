// ignore_for_file: public_member_api_docs, sort_constructors_first, prefer_const_constructors
import 'dart:math';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_enum.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_left_right_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_order_list_modal.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:intl/intl.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_widgets/msx_table_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_shark_fin_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_auto_purchase_widget.dart';
import 'package:msx/generated/jc_assets.dart';

/// 理财宝持仓明细
class MSXFinancePositionDetailsPage extends StatefulWidget {
  const MSXFinancePositionDetailsPage({super.key, required this.id});

  final String id;

  @override
  State<MSXFinancePositionDetailsPage> createState() => MSX_FinancePositionDetailsPageState();
}

class MSX_FinancePositionDetailsPageState extends State<MSXFinancePositionDetailsPage> {
  // 产品类型
  MSXJCFinanceProductType? get _productType {
    return _positionDetail?.financeProduct() ?? MSXJCFinanceProductType.NONE;
  }

  // 是否为鲨鱼鳍
  bool get _isSharkFin {
    return _positionDetail?.financeProduct() == MSXJCFinanceProductType.SHARK_FIN;
  }

  // 计算持有产品的利息
  List<MSXCurrencyConfig> _coinConfig = [];

  // 左边按钮的标题
  String leftButtonText = "";

  // 右边按钮的标题
  String rightButtonText = "";

  // 是否有左边的按钮
  bool hasLeftButton = true;

  // 持仓详情
  MSXPositionDetailResp? _positionDetail;

  // 第一个和第二个Widget
  late Widget widget1, widget2;

  //
  final repository = MSXFinanceRepository();

  /// 计算持有产品的利息
  final _walletRepository = MSXWalletRepository();

  //
  final MSXToggleController _toggleController = MSXToggleController();

  // 参考年化
  var _annualized = "--";

  @override
  void initState() {
    super.initState();
    _initData();
  }

  void _initData() async {
    _coinConfig = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
    _initPositionData();
  }

  void _initPositionData() {
    EasyLoading.show();
    repository.getPositionDetail(widget.id).then((value) {
      final annualized = MSXApy.apyListToStringShow(value?.apyList ?? []);
      setState(() {
        _positionDetail = value;
        _annualized = annualized;
      });
      _computeProductListApy();
      final isEnable = _isSharkFin ? _positionDetail!.reInvest : _positionDetail?.autoEnable;
      _toggleController.changeValue(isEnable ?? false);
      EasyLoading.dismiss();
      // 鲨鱼鳍单独获取是否续投
      if (_isSharkFin) {
        MSXSharkFinAutoReinvest.getSharkFinReinvest(productId: value?.productId ?? "").then((value) {
          _toggleController.changeValue(value?.invested ?? false);
        });
      }
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
    });
  }

  void _computeProductListApy() async {
    if (_positionDetail?.financeProduct() == MSXJCFinanceProductType.LAUNCH_POOL) {
      final currencyPrice =
          _walletRepository.calculatePricingCurrency(_positionDetail?.currency?.toLowerCase() ?? "usdt", "1");
      final interestCurrencyPrice =
          _walletRepository.calculatePricingCurrency(_positionDetail?.interestCurrency?.toLowerCase() ?? "usdt", "1");
      String annualized =
          "${MSXApy.apyListToStringLaunchPool((interestCurrencyPrice ?? "0").reverseFormat() ?? 0, (currencyPrice ?? "0").reverseFormat() ?? 0, _positionDetail?.subscribed?.toDouble() ?? 0, _positionDetail?.poolReward?.toDouble() ?? 0, _positionDetail?.duration?.toInt() ?? 0).toDecimalString(minDigits: 2, scale: 2)}%";
      _annualized = annualized;
    }

    setState(() {});
  }

  _setViewShow(MSXJCFinanceProductType product, MSXFinanceOrder? order) {
    switch (product) {
      case MSXJCFinanceProductType.SHARK_FIN:
        leftButtonText = context.l10n().finance_redeem;
        rightButtonText = context.l10n().continue_purchase;
        hasLeftButton = false;
        widget1 = _buildSharkFin1();
        widget2 = _buildSharkFin2();
        break;
      case MSXJCFinanceProductType.DEMAND_SAVING:
        leftButtonText = context.l10n().finance_redeem;
        rightButtonText = context.l10n().continue_purchase;
        hasLeftButton = true;
        widget1 = _buildHuoQi1();
        widget2 = _buildHuoQi2();
        break;
      case MSXJCFinanceProductType.TIME_SAVING:
      case MSXJCFinanceProductType.RUSH:
      case MSXJCFinanceProductType.POS_STAKING:
        rightButtonText = context.l10n().continue_purchase;
        hasLeftButton = false;
        widget1 = _buildDingQi1(productType: product);
        widget2 = _buildHuoQi1();
        break;
      case MSXJCFinanceProductType.LAUNCH_POOL:
        leftButtonText = context.l10n().redeem_pre;
        rightButtonText = context.l10n().continue_purchase;
        hasLeftButton = _positionDetail!.statusEnum() != MSXFinancePositionStatus.START_PENDING &&
            _positionDetail!.statusEnum() != MSXFinancePositionStatus.REDEEMING &&
            _positionDetail!.enableRedemption == true;
        widget1 = _buildDingQi1(productType: product);
        widget2 = _buildHuoQi1();
        break;
      case MSXJCFinanceProductType.HASH_RATE:
      case MSXJCFinanceProductType.RATE_PERSISTENT:
      case MSXJCFinanceProductType.RATE_CYCLICAL:
        rightButtonText = context.l10n().continue_purchase;
        hasLeftButton = false;
        widget1 = _buildYunSuanli1(productType: product);
        widget2 = _buildHuoQi1(hasAnnualization: false);
        break;
      default:
    }
  }

  _continueBuy() {
    var path = "";
    // 跳转鲨鱼鳍申购页
    if (_positionDetail?.financeProduct() == MSXJCFinanceProductType.SHARK_FIN) {
      // path = MSXFinanceRouters.sharkFinDetail( target: _positionDetail?.target ?? "", optionSide: _positionDetail?.optionSide ?? "");
      path = MSXFinanceRouters.financeSharkFinPage;
      context.push(path);
      return;
    }
    switch (_positionDetail?.financeCategory()) {
      case MSXJCFinanceCategoryType.HASH_RATE:
        // 云算力
        path = MSXFinanceRouters.allHashRateDetail(
          productId: _positionDetail?.productId ?? "",
          productType: _positionDetail?.productType ?? "HASH_RATE",
          interestCurrency: _positionDetail?.interestCurrency ?? "",
        );
        break;
      case MSXJCFinanceCategoryType.SIMPLE_EARN:
        // 简单赚币
        // path = MSXFinanceRouters.financeOverviewPage;
        path = MSXFinanceRouters.financeOverviewPageNew;
        break;
      case MSXJCFinanceCategoryType.SAVING:
        // 理财宝
        path = MSXFinanceRouters.savingsPurchase(
            productId: _positionDetail?.productId ?? "", currency: _positionDetail?.currency ?? "");
        break;
      case MSXJCFinanceCategoryType.STAKING:
        // 质押挖矿
        if (_positionDetail?.financeProduct() == MSXJCFinanceProductType.LAUNCH_POOL) {
          // - 新币挖矿（按groupid 组合）
          path = MSXFinanceRouters.launchPoolDetail(groupId: _positionDetail?.groupId ?? "");
        } else if (_positionDetail?.financeProduct() == MSXJCFinanceProductType.POS_STAKING) {
          // - 质押挖矿（按币种维度排列）
          path = MSXFinanceRouters.posStakingDetail(
            currency: _positionDetail?.currency ?? "",
            productId: _positionDetail?.productId,
          );
        }
        break;
      default:
        break;
    }

    context.push(path);
  }

  String? get _getLogoUrl {
    String? logoUrl = '';
    final product = _positionDetail!.financeProduct()!;

    if (product == MSXJCFinanceProductType.HASH_RATE ||
        product == MSXJCFinanceProductType.RATE_PERSISTENT ||
        product == MSXJCFinanceProductType.RATE_CYCLICAL) {
      final logo = _coinConfig.firstWhereOrNull(
          (element) => element.currency?.toUpperCase() == _positionDetail!.interestCurrency?.toUpperCase());
      logoUrl = logo?.logo;
    } else if (product == MSXJCFinanceProductType.LAUNCH_POOL) {
      final logo = _coinConfig.firstWhereOrNull(
          (element) => element.currency?.toUpperCase() == _positionDetail!.interestCurrency?.toUpperCase());

      logoUrl = logo?.logo;
    } else {
      final logo = _coinConfig
          .firstWhereOrNull((element) => element.currency?.toUpperCase() == _positionDetail!.currency?.toUpperCase());

      logoUrl = logo?.logo;
    }
    return logoUrl;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().position_details,
      ),
      body: Stack(
        children: [
          _buildBody(),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            child: _bottomWidgets(),
          ),
        ],
      ),
    );
  }

  Widget _bottomWidgets() {
    if (_positionDetail == null) {
      return const SizedBox();
    }
    List<Widget> buttons = [];
    if (hasLeftButton) {
      buttons = [
        Expanded(
            child: MSXSquareJCButton(leftButtonText,
                backgroundColor: context.cvColors().bgButtonGray,
                textColor: context.cvColors().textFirst, onPressed: () {
          leftBtnClick(_getLogoUrl ?? "");
        })),
        const SizedBox(
          width: 12,
        ),
        Expanded(
            child: MSXSquareJCButton(rightButtonText, onPressed: () {
          _continueBuy();
        }))
      ];
    } else {
      buttons = [
        Expanded(
            child: MSXSquareJCButton(rightButtonText, textColor: context.cvColors().white, onPressed: () {
          _continueBuy();
        }))
      ];
    }
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Row(children: buttons),
    );
  }

  Widget _buildBody() {
    if (_positionDetail == null) {
      return const SizedBox();
    }
    final product = _positionDetail!.financeProduct()!;

    _setViewShow(_positionDetail!.financeProduct()!, null);

    var unit = "${_positionDetail!.currency?.toUpperCase()}";
    if (product == MSXJCFinanceProductType.HASH_RATE ||
        product == MSXJCFinanceProductType.RATE_PERSISTENT ||
        product == MSXJCFinanceProductType.RATE_CYCLICAL) {
      unit = context.l10n().piece;
    }

    String productName = "--";
    if (_positionDetail!.financeCategory() == MSXJCFinanceCategoryType.HASH_RATE) {
      productName = _positionDetail?.productName ?? "--";
    } else if (_isSharkFin) {
      productName = context.l10n().finance_sharkfin;
    } else {
      productName = MSXJCFinanceProductType.getShowName(
        context,
        category: _positionDetail!.financeCategory(),
        productType: _positionDetail!.financeProduct(),
        productName: _positionDetail?.productName,
      );
    }

    final currencyPrecision = _positionDetail?.currencyPrecision ?? 8;
    final amountText = _positionDetail!.amount?.toDecimalString(scale: currencyPrecision, mode: MSXRoundingMode.floor);

    return Container(
      padding: const EdgeInsets.all(12),
      margin: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 32 + 16 + 8,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            // decoration: ShapeDecoration(
            //   shape: RoundedRectangleBorder(
            //     side: BorderSide(
            //         width: 1, color: context.cvColors().bgStrokePrimaryLine,
            //     ),
            //     borderRadius: BorderRadius.circular(4),
            //   ),
            // ),
            child: Row(children: [
              SizedBox(
                width: 22,
                height: 22,
                child: MSXJCNetWorkImage(_getLogoUrl ?? "",
                    // placeholderWidget: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceIconCoin))
                ),
              ),
              const SizedBox(
                width: 6,
              ),
              Text(
                productName,
                style: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 15),
              ),
              const Expanded(child: SizedBox()),
              //数量移下去
              // Text(
              //   "$amountText $unit",
              //   style: context.h3(),
              // ),
            ]),
          ),
          // const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Container(
                  //   padding: const EdgeInsets.all(16),
                  //   // decoration: ShapeDecoration(
                  //   //   color: context.cvColors().bgInputBoxBg,
                  //   //   shape: RoundedRectangleBorder(
                  //   //       borderRadius: BorderRadius.circular(4)),
                  //   // ),
                  //   child: widget1,
                  // ),

                  //数量移下来
                  Container(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8, top: 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              context.l10n().jc_amounts,
                              style: context.h4().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
                            ),
                            const Expanded(child: SizedBox()),
                            Text(
                              "$amountText $unit",
                              style:
                                  context.h4().copyWith(color: context.cvColors().textFirst, fontSize: 14),
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 8,
                        ),
                        widget1
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),
                  Divider(
                    color: context.cvColors().divideSecondLine,
                  ),
                  Visibility(
                    visible: false, //不显示下面的东西
                    // visible: getHuoQiVisible(),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      // decoration: ShapeDecoration(
                      //   color: context.cvColors().bgInputBoxBg,
                      //   shape: RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.circular(4)),
                      // ),
                      child: widget2,
                    ),
                  ),
                  if (_isSharkFin) const SizedBox(height: 10),
                  if (_isSharkFin && _positionDetail!.statusEnum() != MSXFinancePositionStatus.REDEEMING)
                    Container(
                      padding: const EdgeInsets.all(16),
                      // decoration: ShapeDecoration(
                      //   color: context.cvColors().bgInputBoxBg,
                      //   shape: RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.circular(4)),
                      // ),
                      child: _buildSharkFin3(),
                    ),
                ],
              ),
            ),
          ),
          // const Expanded(child: SizedBox()),
        ],
      ),
    );
  }

  String revenueMode() {
    // switch (_positionDetail!.financeProduct()!) {
    //   case MSXJCFinanceProductType.DEMAND_SAVING:
    //     return context.l10n().daily_compounding;

    //   default:
    //     return context.l10n().daily_dividend_distribution;
    // }
    // 数字 0-每日派息， 1-复投，2 到期派息。
    final type = _positionDetail!.interestType;
    switch (type) {
      case 0:
        return context.l10n().daily_dividend_distribution;
      case 1:
        return context.l10n().daily_compounding;
      case 2:
        return context.l10n().finance_onetime_dividends;
      default:
        return type.toString();
    }
  }

  void revenueClick() {
    switch (_positionDetail!.financeProduct()!) {
      case MSXJCFinanceProductType.DEMAND_SAVING:
        _reminderAlert(context.l10n().finance_daily_compounding);
        break;
      case MSXJCFinanceProductType.RATE_CYCLICAL:
        _reminderAlert(context.l10n().smh_daily_dividend_distribution_tips);
        break;
      default:
        // 数字 0-每日派息， 1-复投，2 到期派息。
        var text = "";
        switch (_positionDetail!.interestType) {
          case 0:
            text = context.l10n().daily_dividend_distribution_tips;
            break;
          case 1:
            text = context.l10n().finance_daily_compounding;
            break;
          case 2:
            text = context.l10n().finance_onetime_dividends_desc;
            break;
          default:
            break;
        }
        _reminderAlert(text);
    }
  }

  // 提示弹窗
  void _reminderAlert(String? content) {
    showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: content ?? "--",
      positiveText: context.l10n().ok,
      positiveOnPressed: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
    );
  }

  Widget _buildHuoQi1({bool hasAnnualization = true}) {
    final TextStyle valueStyle = context.h4().copyWith(color: context.cvColors().textFirst, fontSize: 14);
    List<Widget> firstWidgets = [];
    if (hasAnnualization) {
      List<Widget> items = [];
      items.addAll([
        Text(
          context.l10n().reference_annualization,
          style: context.h4().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
        ),
        const Expanded(child: SizedBox()),
      ]);
      // 返佣收益
      final increaseRate = _positionDetail?.increaseRate?.decimal ?? 0.decimal;
      if (increaseRate > 0.decimal && _annualized.contains("~")) {
        items.add(Text(
          "(",
          style: valueStyle,
        ));
      }
      items.addAll([
        Text(_annualized, style: valueStyle),
      ]);
      if ((_positionDetail!.apyList ?? []).length > 1) {
        items.add(
          InkWell(
            onTap: () {
              _showLevelDialog();
            },
            child: Container(
              margin: const EdgeInsets.only(left: 3),
              child: getSvgPicture(
                context: context,
                imagePath: MsximageAsset.assetSvgMsxFinanceInfo,
                size: 14,
              ),
            ),
          ),
        );
      }
      if (increaseRate > 0.decimal) {
        if (_annualized.contains("~")) {
          items.add(
            Text(
              ")",
              style: valueStyle,
            ),
          );
        }
        items.add(
          Text(
            "+${increaseRate.scaleString(digits: 2)}%",
            style: valueStyle,
          ),
        );
      }
      firstWidgets.addAll([
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: items,
        ),
        const SizedBox(
          height: 8,
        ),
      ]);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...firstWidgets,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n().revenue_model,
              style: context.h4().copyWith(fontSize: 14, color: context.cvColors().textIconRebateHints),
            ),
            InkWell(
              onTap: () {
                revenueClick();
              },
              child: Container(
                decoration: BoxDecoration(
                    border: RDottedLineBorder(
                  dottedLength: 3,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textDisable,
                  ),
                )),
                child: Text(revenueMode(),
                    style: context.h4().copyWith(color: context.cvColors().textFirst, fontSize: 14)),
              ),
            )
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        MSXLeftRightText(
          leftText: context.l10n().flutter_wallet_yesterday_earnings,
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightText: yesterdayEarnings(),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
        ),
        const SizedBox(
          height: 8,
        ),
        MSXLeftRightText(
          leftText: context.l10n().flutter_finance_cumulative_income,
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
          rightText: cumulativeIncome(),
        ),
      ],
    );
  }

  // 昨日收益
  String yesterdayEarnings() {
    if (_productType!.isHash) {
      // 云算力
      if (_positionDetail!.isMultiInterest == true) {
        // 为多种收益币种
        final profitYesterdayMulti = _positionDetail!.profitYesterdayMulti ?? [];
        List<String>? values = [];
        for (var element in profitYesterdayMulti) {
          values.add("${element?.value.toString().toDecimalString()}${element?.interestCurrency?.toUpperCase()}");
        }
        return values.join(" + ");
      }
    }
    return "${_positionDetail!.lastInterestAmount?.toDecimalString()} ${_positionDetail!.interestCurrency?.toUpperCase()}";
  }

  // 累计收益
  String cumulativeIncome() {
    if (_productType!.isHash) {
      // 云算力
      if (_positionDetail!.isMultiInterest == true) {
        // 为多种收益币种
        final totalProfitMulti = _positionDetail!.totalProfitMulti ?? [];
        List<String>? values = [];
        for (var element in totalProfitMulti) {
          values.add("${element?.value.toString().toDecimalString()}${element?.interestCurrency?.toUpperCase()}");
        }
        return values.join(" + ");
      }
    }
    return "${_positionDetail!.accInterest?.toDecimalString()} ${_positionDetail!.interestCurrency?.toUpperCase()}";
  }

  Widget _buildHuoQi2() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [
          Text(
            context.l10n().auto_subscription,
            style: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          ),
          Expanded(child: SizedBox()),
          InkWell(
            onTap: () {
              showToggleAlert(
                  isOn: !(_positionDetail!.autoEnable ?? false),
                  onClicked: (v) {
                    if (v) {
                      repository
                          .changePositionAutoSubscribe(_positionDetail!.productId ?? "",
                              enable: !(_positionDetail!.autoEnable!))
                          .then((value) {
                        _initPositionData();
                      }).onError((error, stackTrace) {
                        _initPositionData();
                      });
                    }
                  });
            },
            child: IgnorePointer(
              child: MSXJCToggle(
                  controller: _toggleController, onChanged: (v) {}, value: _positionDetail!.autoEnable ?? false),
            ),
          )
        ]),
        const SizedBox(
          height: 8,
        ),
        Text(
          context.l10n().auto_subscription_desc,
          style: context.h4(),
        )
      ],
    );
  }

  ///如果是活期产品并且available为false，整个自动申购页隐藏
  bool getHuoQiVisible() {
    if (_positionDetail?.financeProduct() == MSXJCFinanceProductType.DEMAND_SAVING &&
        _positionDetail?.available == false) {
      return false;
    }
    return true;
  }

  Widget _buildDingQi1({required MSXJCFinanceProductType productType}) {
    num duration = _positionDetail?.duration ?? 0;
    String productDuration = context.l10n().home_day.format([(_positionDetail!.duration ?? 0).toString()]);
    String expiryTime = formatTime(_positionDetail!.dueDate ?? 0);
    if (duration <= 0) {
      // 无限期
      productDuration = context.l10n().rate_persistent;
      expiryTime = context.l10n().rate_persistent;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MSXLeftRightText(
          leftText: context.l10n().position_status,
          rightStyle: context.h4().copyWith(color: context.cvColors().main, fontSize: 13),
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightText: _positionDetail!.statusEnum()?.getName(context, productType: productType) ?? "",
        ),
        const SizedBox(
          height: 8,
        ),
        MSXLeftRightText(
            leftText: context.l10n().product_duration, // 产品期限
            leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
            rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
            rightText: productDuration),
        const SizedBox(
          height: 8,
        ),
        MSXLeftRightText(
            leftText: context.l10n().value_starting_time, // 起息时间
            leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
            rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
            rightText: formatTime(_positionDetail!.startDate ?? 0)),
        const SizedBox(
          height: 8,
        ),
        MSXLeftRightText(
          leftText: context.l10n().expiry_time, // 到期时间
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
          rightText: expiryTime,
        ),
      ],
    );
  }

  /// 弹窗开启/关闭自动申购
  void showToggleAlert({
    required bool isOn,
    required Function(bool) onClicked,
  }) {
    final title = isOn
        ? context.l10n().open_auto_subscription.format([_positionDetail!.currency?.toUpperCase() ?? ""])
        : context.l10n().close_auto_subscription.format([_positionDetail!.currency?.toUpperCase() ?? ""]);
    String content = isOn ? context.l10n().auto_subscription_desc : context.l10n().close_auto_subscription_desc;
    showBasicDialog(
      context: context,
      barrierDismissible: false,
      title: title,
      content: content,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      negativeOnPressed: () {
        context.pop();
      },
      positiveOnPressed: () {
        context.pop();
        onClicked(true);
      },
    );
  }

  Widget _buildYunSuanli1({required MSXJCFinanceProductType productType}) {
    num duration = _positionDetail?.duration ?? 0;
    String productDuration = context.l10n().home_day.format([(_positionDetail!.duration ?? 0).toString()]);
    String expiryTime = formatTime(_positionDetail!.dueDate ?? 0);
    if (duration <= 0) {
      productDuration = context.l10n().rate_persistent;
      expiryTime = context.l10n().rate_persistent;
    }
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      productDuration = context.l10n().rate_persistent;
      expiryTime = context.l10n().rate_persistent;
    }
    final staking = _positionDetail?.staking ?? 0;
    List<Widget> columnChildren = [
      MSXLeftRightText(
        leftText: context.l10n().position_status,
        rightStyle: context.h4().copyWith(color: context.cvColors().main, fontSize: 13),
        leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
        rightText: _positionDetail!.statusEnum()?.getName(context, productType: productType) ?? "",
      ),
      const SizedBox(
        height: 8,
      ),
      MSXLeftRightText(
        leftText: context.l10n().product_duration,
        leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
        rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
        rightText: productDuration,
      ),
      const SizedBox(
        height: 8,
      ),
    ];
    if (duration > 0 && staking > 0) {
      columnChildren.add(
        MSXLeftRightText(
          leftText: context.l10n().finance_staking_quantity,
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
          rightText: "${_positionDetail!.staking} ${_positionDetail!.stakingCurrency?.toUpperCase() ?? ""}",
        ),
      );
      columnChildren.add(
        const SizedBox(
          height: 8,
        ),
      );
    }
    columnChildren.addAll([
      MSXLeftRightText(
          leftText: context.l10n().manage_fee,
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
          rightText: "${_positionDetail!.managementFee}%"),
      const SizedBox(
        height: 8,
      ),
      MSXLeftRightText(
          leftText: context.l10n().value_starting_time, // 起息时间
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
          rightText: formatTime(_positionDetail!.startDate ?? 0)),
      const SizedBox(
        height: 8,
      ),
      MSXLeftRightText(
        leftText: context.l10n().expiry_time, // 到期时间
        leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
        rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
        rightText: expiryTime,
      ),
    ]);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: columnChildren,
    );
  }

  Widget _buildSharkFin1() {
    final detail = _positionDetail!;
    num duration = detail.duration ?? 0;
    // 产品名称
    final isUp = detail.optionSide == "CALL";
    final sideText = isUp ? context.l10n().finance_sharkNameCall : context.l10n().finance_sharkNamePut;
    final format = DateFormat('yyyyMMdd');
    final date = DateTime.fromMillisecondsSinceEpoch(detail.startDate?.toInt() ?? 0);
    final dateText = format.format(date);
    final productName = "${sideText}_${detail.target}_${detail.duration}D_$dateText";

    // 产品期限
    String productDuration = context.l10n().home_day.format([(_positionDetail!.duration ?? 0).toString()]);
    String expiryTime = formatTime(_positionDetail!.dueDate ?? 0);
    if (duration <= 0) {
      productDuration = context.l10n().rate_persistent;
      expiryTime = context.l10n().rate_persistent;
    }
    List<Widget> columnChildren = [
      MSXLeftRightText(
          leftText: context.l10n().position_status,
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h4().copyWith(color: context.cvColors().main, fontSize: 13),
          rightText: _positionDetail!.statusEnum()?.getName(context) ?? ""),
      const SizedBox(
        height: 8,
      ),
      MSXLeftRightText(
        leftText: context.l10n().finance_product_name,
        leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
        rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
        rightText: productName,
      ),
      const SizedBox(
        height: 8,
      ),
      MSXLeftRightText(
        leftText: context.l10n().product_duration,
        leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
        rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
        rightText: productDuration,
      ),
      const SizedBox(
        height: 8,
      ),
    ];
    columnChildren.addAll([
      MSXLeftRightText(
          leftText: context.l10n().value_starting_time, // 起息时间
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
          rightText: formatTime(_positionDetail!.startDate ?? 0)),
      const SizedBox(
        height: 8,
      ),
      MSXLeftRightText(
        leftText: context.l10n().expiry_time, // 到期时间
        leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
        rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
        rightText: expiryTime,
      ),
    ]);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: columnChildren,
    );
  }

  Widget _buildSharkFin2() {
    final detail = _positionDetail!;
    // 参考年化
    final baseApy = detail.baseApy?.decimal.scaleString(digits: 2);
    final min = detail.minApy?.decimal.scaleString(digits: 2);
    final max = detail.maxApy?.decimal.scaleString(digits: 2);
    final apyRangeText = "$baseApy%~$max%";
    final baseApyText = "${detail.baseApy?.decimal.scaleString(digits: 2)}%";
    // 价格区间
    final priceRangeText = '\$${detail.minPrice?.toDecimalString()}~\$${detail.maxPrice?.toDecimalString()}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n().reference_annualization,
              style: context.h4().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
            ),
            const Expanded(child: SizedBox()),
            Text(apyRangeText,
                style: context.h4().copyWith(color: context.cvColors().textFirst, fontSize: 14)),
            ((_positionDetail!.apyList ?? []).length > 1)
                ? InkWell(
                    onTap: () {
                      _showLevelDialog();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(left: 3),
                      child: getSvgPicture(
                        context: context,
                        imagePath: MsximageAsset.assetSvgMsxFinanceInfo,
                        size: 14,
                      ),
                    ),
                  )
                : const SizedBox(),
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n().revenue_model,
              style: context.h4().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
            ),
            InkWell(
              onTap: () {
                revenueClick();
              },
              child: Text(context.l10n().finance_daoqipaixi,
                  style: context.h4().copyWith(color: context.cvColors().textFirst, fontSize: 14)),
            )
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        MSXLeftRightText(
          leftText: context.l10n().finance_priceRange,
          leftStyle: context.h3().copyWith(color: context.cvColors().textIconRebateHints, fontSize: 14),
          rightStyle: context.h3().copyWith(color: context.cvColors().textFirst, fontSize: 14),
          rightText: priceRangeText,
        ),
        const SizedBox(
          height: 8,
        ),
        MSXJCTableWidget(
          rowHeight: 34,
          headerBgColor: context.cvColors().blackWhiteA8,
          headers: [
            // MSXJCTableHeader(title: ''),
            MSXJCTableHeader(
              title: context.l10n().finance_watchingPrice.format([detail.target ?? ""]),
              onTapInfo: () {
                // XCMToast.warning('text');
                showBasicDialog(
                  context: context,
                  title: context.l10n().hint,
                  content: context.l10n().finance_watchingPriceTip.format([detail.target ?? ""]),
                  positiveText: context.l10n().ok,
                );
              },
            ),
            MSXJCTableHeader(title: context.l10n().reference_annualization),
          ],
          rows: [
            ["\$${detail.minPrice?.toDecimalString()} ~ \$${detail.maxPrice?.toDecimalString()}", "$min%~$max%"],
            ['<= \$${detail.minPrice?.toDecimalString()} 或 >= \$${detail.maxPrice?.toDecimalString()}', baseApyText],
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        Text(
          context.l10n().finance_sharkRule1.format([detail.target ?? ""]).replaceAll('1.', ''),
          style: context.h4(),
        ),
      ],
    );
  }

  Widget _buildSharkFin3() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [
          Text(
            context.l10n().finance_autoContinue,
            style: context.h3(),
          ),
          const Expanded(child: SizedBox()),
          InkWell(
            onTap: () {
              EasyThrottle.throttle("_onTapSharkFinReinvest", const Duration(seconds: 2), () {
                _onTapSharkFinReinvest();
              });
            },
            child: IgnorePointer(
              child:
                  MSXJCToggle(controller: _toggleController, onChanged: (v) {}, value: _positionDetail!.reInvest ?? false),
            ),
          )
        ]),
        const SizedBox(
          height: 8,
        ),
        Text(
          context.l10n().finance_autoContinueDesc.format([_positionDetail!.duration.toString()]),
          style: context.h4(),
        )
      ],
    );
  }

  void _onTapSharkFinReinvest() {
    MSXSharkFinAutoReinvest.getSharkFinReinvest(productId: _positionDetail!.productId!).then((value) {
      if (value?.allowed != true) {
        MSXSharkFinAutoReinvest.showErrowDialog(
          context,
          reInvest: !(_toggleController.isOn),
          positionId: _positionDetail?.positionId ?? "",
          productId: _positionDetail?.productId ?? "",
        );
        return;
      }
      final isOn = !(_toggleController.isOn);
      final content = isOn
          ? context.l10n().finance_autoContinueDesc.format([_positionDetail?.duration?.decimal.toString() ?? "0"])
          : context.l10n().finance_close_reinvest_des;
      MSXSharkFinAutoReinvest.showToggleAlert(
        context,
        isOn: isOn,
        content: content,
        onClicked: (p0) {
          // 点击确定
          if (p0 == true) {
            EasyLoading.show();
            MSXFinanceSharkFinRepository()
                .postReinvest(
              reInvest: !(_toggleController.isOn),
              positionId: _positionDetail?.positionId ?? "",
              productId: _positionDetail?.productId ?? "",
            )
                .then((value) {
              _initPositionData();
              context.pop();
            }).onError((error, stackTrace) {
              context.pop();
            });
          } else {
            context.pop();
          }
        },
      );
    });
  }

  void leftBtnClick(String logoUrl) {
    showModalBottomSheet(
        context: context,
        barrierColor: context.cvColors().toastBackground,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (context) {
          return MSXRedeemPopUpWidget(
            currencyLogo: logoUrl,
            position: _positionDetail!,
            succeedCallBack: () {
              _initData();
            },
          );
        });
  }

  void _showLevelDialog() {
    final str = MSXApy.apyListToStringShowDesc(
        _positionDetail!.apyList ?? [], _positionDetail!.currency?.toUpperCase() ?? "", context);
    _reminderAlert(str);
  }
}

class MSXRedeemPopUpWidget extends StatefulWidget {
  const MSXRedeemPopUpWidget({
    Key? key,
    required this.position,
    required this.currencyLogo,
    required this.succeedCallBack,
  }) : super(key: key);

  final MSXPositionDetailResp position;
  final String currencyLogo;
  final VoidCallback succeedCallBack;

  @override
  State<MSXRedeemPopUpWidget> createState() => MSX_RedeemPopUpWidgetState();
}

class MSX_RedeemPopUpWidgetState extends State<MSXRedeemPopUpWidget> {
  bool checkedSelected = false;
  TextEditingController etController = TextEditingController();

  late double minAmount;

  @override
  void initState() {
    super.initState();
    minAmount = 1 / pow(10, widget.position.currencyPrecision ?? 8);
  }

  @override
  Widget build(BuildContext context) {
    String hintText =
        context.l10n().single_min.format([minAmount.decimal.toString(), widget.position.currency?.toUpperCase() ?? ""]);
    return SingleChildScrollView(
      child: Container(
        decoration: ShapeDecoration(
            color: context.cvColors().bgFirst,
            shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
              topLeft: Radius.circular(15),
              topRight: Radius.circular(15),
            ))),

        padding: EdgeInsets.only(
            top: 22, left: 16, right: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16), // !important
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                SizedBox(
                  height: 22,
                  width: 22,
                  child: MSXJCNetWorkImage(widget.currencyLogo),
                ),
                const SizedBox(
                  width: 8,
                ),
                Text(
                  "${context.l10n().finance_redeem} ${widget.position.currency?.toUpperCase()}",
                  style: context.h2(),
                ),
                const Expanded(child: SizedBox()),
                InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: Image.asset(width: 20, height: 20, context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                )
              ],
            ),
            const SizedBox(
              height: 18,
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: ShapeDecoration(
                color: context.cvColors().bgInputBoxBg,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                      child: TextField(
                          controller: etController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: context.h3(),
                          inputFormatters: [
                            MSXNumberTextInputFormatter(
                                decimalDigits: widget.position.currencyPrecision ?? 8,
                                decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                                groupSeparator: MSXAppInfoManager().groupSeparator()),
                          ],
                          decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: hintText,
                              hintStyle: context.h3().copyWith(color: context.cvColors().textIconCommonQuaternary)))),
                  Text(
                    widget.position.currency?.toUpperCase() ?? "",
                    style: context.h3(),
                  ),
                  InkWell(
                    onTap: () {
                      FocusScope.of(context).requestFocus(FocusNode());
                      etController.text = widget.position.availableAmount?.toDecimalString(
                              scale: widget.position.currencyPrecision ?? 8,
                              isNeedGroupSeparator: false,
                              mode: MSXRoundingMode.floor) ??
                          "";
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
                      child: Text(context.l10n().maximum,
                          style: context.h3().copyWith(color: context.cvColors().main, height: 1)),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            Row(
              children: [
                Text(
                  "${context.l10n().available_redeem_amount}:",
                  style: context.h4(),
                ),
                Text(
                    "${widget.position.availableAmount?.toDecimalString(scale: widget.position.currencyPrecision ?? 8, isNeedGroupSeparator: false, mode: MSXRoundingMode.floor) ?? ""} ${widget.position.currency?.toUpperCase() ?? ""}",
                    style: context.h4().copyWith(color: context.cvColors().textFirst))
              ],
            ),
            const SizedBox(
              height: 16,
            ),
            Row(
              children: [
                _buildPoint(),
                const SizedBox(width: 8),
                Text(
                  context.l10n().time_redeem,
                  style: context.h3(),
                ),
                const Expanded(child: SizedBox()),
                Text(
                  context.l10n().now,
                  style: context.h3().copyWith(color: context.cvColors().textDisable),
                )
              ],
            ),
            Container(
              width: 2,
              height: 16,
              color: context.cvColors().mainA40,
              margin: const EdgeInsets.only(top: 4, bottom: 4, left: 5),
            ),
            Row(
              children: [
                _buildPoint(),
                const SizedBox(width: 8),
                Text(
                  context.l10n().finance_got_time,
                  style: context.h3(),
                ),
                const Expanded(child: SizedBox()),
                Text(
                  widget.position.financeProduct() == MSXJCFinanceProductType.DEMAND_SAVING
                      ? context.l10n().money_got_now
                      : formatTime(
                              widget.position.getTimeDemand(DateTime.now().millisecondsSinceEpoch) + 3600 * 4 * 1000)
                          .toString(),
                  style: context.h3().copyWith(color: context.cvColors().textDisable),
                )
              ],
            ),
            const SizedBox(
              height: 16,
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              clipBehavior: Clip.antiAlias,
              decoration: ShapeDecoration(
                color: context.cvColors().bgStrokePrimaryLine,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${context.l10n().info}：', style: context.h4()),
                    TextSpan(
                        text: widget.position.financeProduct() == MSXJCFinanceProductType.DEMAND_SAVING
                            ? context.l10n().position_redeem_time_now_desc
                            : context.l10n().position_redeem_time_desc,
                        style: context.h4().copyWith(color: context.cvColors().textFirst)),
                  ],
                ),
                textAlign: TextAlign.justify,
              ),
            ),
            const SizedBox(
              height: 24,
            ),
            Row(
              children: [
                MSXCheckboxView(
                  value: checkedSelected,
                  // title: "我已阅读并同意",
                  title: context.l10n().finance_read_agree,
                  textStyle: context.h4().copyWith(
                        color: context.cvColors().textDisable,
                        fontWeight: FontWeight.w400,
                        height: 1,
                      ),
                  onChanged: (value) {
                    setState(() {
                      checkedSelected = !checkedSelected;
                    });
                  },
                ),
                const SizedBox(
                  width: 4,
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      // 交易教程
                      final lan = mapToZendeskLang(MSXAppInfoManager().appInfo?.lang ?? 'en');
                      final url = "https://jcwork.zendesk.com/hc/$lan/articles/24740531948953";
                      pushToWebView(url: url);
                    },
                    child: Text(context.l10n().wealth_management_service_agreement,
                        style: context.h4().copyWith(
                              color: context.cvColors().main,
                              fontWeight: FontWeight.w400,
                              height: 1,
                            )),
                  ),
                )
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: MSXSquareJCButton(context.l10n().cancel, backgroundColor: context.cvColors().bgButtonGray,
                        onPressed: () {
                  context.pop();
                })),
                const SizedBox(
                  width: 12,
                ),
                Expanded(
                    child: MSXSquareJCButton(context.l10n().confirm, onPressed: () {
                  _confirmClicked();
                }))
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildPoint() {
    return SizedBox(
      width: 12,
      height: 12,
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 12,
              height: 12,
              decoration: ShapeDecoration(
                color: context.cvColors().mainA40,
                shape: OvalBorder(
                  side: BorderSide(
                    width: 1,
                    strokeAlign: BorderSide.strokeAlignOutside,
                    color: context.cvColors().mainA40,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 10,
              height: 10,
              decoration: ShapeDecoration(
                color: context.cvColors().main,
                shape: OvalBorder(
                  side: BorderSide(
                    width: 1,
                    strokeAlign: BorderSide.strokeAlignOutside,
                    color: context.cvColors().mainA40,
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  final repository = MSXFinanceRepository();

  void _confirmClicked() {
    final inputAmount = etController.text.doubleSubmit();
    final inputDouble = double.tryParse(inputAmount) ?? 0;
    final maxDouble = double.tryParse(widget.position.availableAmount ?? "0") ?? 0;
    if (inputDouble < minAmount) {
      XCMToast.error(context.l10n().input_amount_less);
      return;
    }
    if (inputDouble > maxDouble) {
      XCMToast.error(context.l10n().input_amount_more_max);
      return;
    }
    if (!checkedSelected) {
      XCMToast.error(context.l10n().pls_agree_service_licence);
      return;
    }
    MSXLoading.show();
    repository
        .positionOrderRedeem(widget.position.positionId ?? "", widget.position.productId ?? "", inputDouble,
            widget.position.currency ?? "")
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().success);
      context.pop();
      widget.succeedCallBack();
      logger.d(value);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      XCMToast.error(context.l10n().failed);
      logger.e(error);
    });
  }
}
