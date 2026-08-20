import 'package:flutter/gestures.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_count_down_button_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';

import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_countdown_button_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_countdown_widget.dart';

class MSXJCFinanceBottomBtnWidget extends ConsumerStatefulWidget {
  const MSXJCFinanceBottomBtnWidget({
    super.key,
    required this.onTap,
    required this.isSelected,
    this.isEnable = false,
    this.valueChange,
    this.item,
    this.countDownFinish,
    this.hasRemainder,
    this.isLaunchPool
  });

  // 是否选择
  final bool isSelected;

  // 是否可用
  final bool isEnable;

  //
  final GestureTapCallback onTap;

  //用于修改按钮状态
  final MSXFinancialProduct? item;

  ///
  final ValueChanged<bool>? valueChange;

  final VoidCallback? countDownFinish;

  final bool? hasRemainder; //是否售罄
  final bool? isLaunchPool;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinanceBottomBtnWidgetState();
  }
}

class MSX_JCFinanceBottomBtnWidgetState extends ConsumerState<MSXJCFinanceBottomBtnWidget> {
  //
  bool _selected = false;

  bool _visCountdownButton = false;

  @override
  void initState() {
    // TODO: implement initState

    super.initState();
    _selected = widget.isSelected;
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    double bottomBarH = MSXJCScreenUtil.getBottomBarH(context);
    if (bottomBarH == 0) {
      bottomBarH = 32;
    }
    final productType = MSXJCFinanceProductType.fromValue(widget.item?.productType) ?? MSXJCFinanceProductType.NONE;
    return Container(
      color: context.cvColors().bgFirst,
      child: Column(
        children: [
          Container(
              padding: const EdgeInsets.only(left: 16, right: 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      MSXCheckboxView(
                        value: _selected,
                        title: "",
                        textStyle: context.h4().copyWith(
                              color: context.cvColors().textDisable,
                              fontWeight: FontWeight.w400,
                              height: 1,
                            ),
                        onChanged: (value) {
                          setState(() {
                            _selected = !_selected;
                            widget.valueChange!(_selected);
                          });
                        },
                      ),
                      Container(
                        margin: EdgeInsets.only(top: 12),
                        width: kJCScreenUtil.screenWidth - 16 * 2 - 16 - 5,
                        child: RichText(
                          text: TextSpan(
                            text: "${context.l10n().finance_read_agree} ",
                            style: context.font14().copyWith(
                                  color: context.cvColors().textIconRebateHints,
                                  fontWeight: FontWeight.w400,
                                  height: 1,
                                ),
                            children: <TextSpan>[
                              TextSpan(
                                  text: productType == MSXJCFinanceProductType.LAUNCH_POOL || widget.isLaunchPool == true ? context.l10n().launchpool_service_agreement : context.l10n().wealth_management_service_agreement,
                                  style: context.font14().copyWith(
                                        color: context.cvColors().main,
                                        fontWeight: FontWeight.w400,
                                        height: 1,
                                      ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      _goServiceAgreement();
                                    }),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                  Stack(
                    children: [
                      Visibility(
                        visible: needShowCountDownBtn(),
                        child: MSXFinanceSavingsCountdownButtonWidget(
                            countTime: widget.item?.workStartTime?.toInt() ?? 0,
                            onCountdownEnd: () {
                              setState(() {
                                _visCountdownButton = false;
                              });
                              widget.countDownFinish;
                            }),
                      ),
                      Visibility(
                          visible: !needShowCountDownBtn(),
                          child: _subscribeBtnWidget(
                            context: context,
                            height: 40,
                            title: widget.hasRemainder == true ? context.l10n().sold_out : context.l10n().confirm,
                            isEnable: widget.isEnable,
                            onTap: widget.onTap,
                          ))
                    ],
                  ),
                  SizedBox(
                    height: bottomBarH,
                  ),
                ],
              )),
        ],
      ),
    );
  }

  //$1JC$2
  void _goServiceAgreement() {
    String url = "";
    String lan = MSXAppInfoManager().getZendeskLang();
    final productType = MSXJCFinanceProductType.fromValue(widget.item?.productType) ?? MSXJCFinanceProductType.NONE;
    if (productType != MSXJCFinanceProductType.LAUNCH_POOL || widget.isLaunchPool == true) {
      url = "https://jcwork.zendesk.com/hc/$lan/articles/24740531948953";
    } else {
      url = "https://support.jucoin.blog/hc/$lan/articles/48558254552345";
    }
    url = MSXZendeskHelper.getZendeskPathUrlWith(MSXZendeskHelper.managerMoneyAgreement);
    pushToWebView(url: url);
  }


  bool needShowCountDownBtn() {
    if (widget.item != null &&
        widget.item!.status == MSXJCNewCoinMineType.WARMING &&
        // workStartTime<当前utc时间 不展示
        widget.item!.workStartTime > DateTime.now().toUtc().millisecondsSinceEpoch) {
      return true;
    } else {
      return false;
    }
  }

  // 申购按钮
  Widget _subscribeBtnWidget({
    required BuildContext context,
    required bool isEnable,
    String? title,
    required GestureTapCallback? onTap,
    double? height,
    double? bottom,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: height ?? 32,
        margin: EdgeInsets.only(top: 6, bottom: bottom ?? 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isEnable ? context.cvColors().textFirst : context.cvColors().textDisable,
          borderRadius: BorderRadius.circular(1006),
        ),
        child: Text(
            // "申购", 售罄 sell_out_s
            title ?? context.l10n().finance_subscribe,
            textAlign: TextAlign.center,
            style: context.font16().copyWith(
                  // color: isEnable
                  //     ? context.cvColors().white
                  //     : context.cvColors().textBlackA40,
                  color: context.cvColors().textInverseMain,
                  fontWeight: FontWeight.w500,
                  height: 1,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
      ),
    );
  }
}
