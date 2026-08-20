import 'package:flutter/foundation.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_shark_fin_repository.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSharkFinAutoPurchaseWidget extends ConsumerStatefulWidget {
  const MSXSharkFinAutoPurchaseWidget({
    super.key,
    required this.productId,
    required this.coinText,
    this.desc,
    this.isDisable,
    this.isOnCallback,
  });
  final String productId;
  final String coinText;
  final String? desc;
  final bool? isDisable;
  final Function(bool)? isOnCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceAutoPurchaseWidgetState();
}

class MSX_FinanceAutoPurchaseWidgetState extends ConsumerState<MSXSharkFinAutoPurchaseWidget> {
  bool _isOn = false;
  MSXSharkFinReinvestHttp? _reinvestHttp;
  String? _lastPid;

  @override
  Widget build(BuildContext context) {
    // 刷新数据
    if (_lastPid != widget.productId) {
      _lastPid = widget.productId;
      _initData();
    }
    return _body();
  }

  void _initData() async {
    final res = await MSXSharkFinAutoReinvest.getSharkFinReinvest(productId: widget.productId);
    _reinvestHttp = res;
    setState(() {
      _isOn = res?.invested ?? false;
    });
  }

  Widget _body() {
    return Container(
      margin: const EdgeInsets.only(top: 24, bottom: 0),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                context.l10n().finance_autoContinue,
                style:
                    context.h3().copyWith(fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
              ),
              const Spacer(),
              Switch.adaptive(
                value: _isOn,
                activeColor: context.cvColors().main,
                onChanged: (value) {
                  if (widget.isDisable == true) {
                    return;
                  }
                  if (_reinvestHttp?.allowed != true) {
                    showBasicDialog(
                      context: context,
                      title: context.l10n().finance_autoContinue,
                      content: context.l10n().finance_sharkAutoAlert2,
                      positiveText: context.l10n().i_know,
                    );
                    return;
                  }
                  // 申购页面关闭自动续投不弹窗
                  if (value == false) {
                    setState(() {
                      _isOn = value;
                    });
                    if (widget.isOnCallback != null) {
                      widget.isOnCallback!(value);
                    }
                    return;
                  }
                  final content = value ? (widget.desc ?? "--") : context.l10n().finance_close_reinvest_des;
                  MSXSharkFinAutoReinvest.showToggleAlert(
                    context,
                    isOn: value,
                    content: content,
                    onClicked: (p0) {
                      // 点击确定
                      if (p0 == true) {
                        setState(() {
                          _isOn = value;
                        });
                        if (widget.isOnCallback != null) {
                          widget.isOnCallback!(value);
                        }
                      }
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  );
                },
              )
            ],
          ),
          const SizedBox(height: 2),
          Text(
            widget.desc ?? "--",
            style: context.h4().copyWith(fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }
}

class MSXSharkFinAutoReinvest {
  /// 弹窗开启/关闭自动申购
  static void showToggleAlert(
    BuildContext context, {
    required bool isOn,
    required String content,
    required Function(bool) onClicked,
  }) {
    final title = isOn ? context.l10n().finance_open_reinvest : context.l10n().finance_close_reinvest;
    showBasicDialog(
      context: context,
      barrierDismissible: false,
      title: title,
      content: content,
      customContent: isOn == false
          ? null
          : Column(
              children: [
                Text(
                  content,
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.regular),
                ),
                _tipsWidget(context),
              ],
            ),
      negativeText: isOn ? context.l10n().cancel : context.l10n().finance_later_on_again,
      positiveText: isOn ? context.l10n().jc_sure : context.l10n().finance_still_close,
      negativeOnPressed: () {
        onClicked(false);
      },
      positiveOnPressed: () {
        onClicked(true);
      },
    );
  }

  /// 自动续投说明
  static Widget _tipsWidget(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.only(left: 6, right: 6, top: 8, bottom: 8),
      decoration: BoxDecoration(
        color: context.cvColors().mainA10,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxIconsMainAlert,
            height: 16,
            width: 16,
          ),
          const SizedBox(width: 4),
          Expanded(
              child: Text(context.l10n().finance_auto_reinvest_not_modify_tips,
                  style: context.h4().copyWith(
                        color: context.cvColors().main,
                        fontWeight: FontWeight.w400,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ))),
        ],
      ),
    );
  }

  static void showErrowDialog(BuildContext context, {
    required bool reInvest,
    required String positionId,
    required String productId,
  }) {
    MSXFinanceSharkFinRepository()
          .postReinvest(
            reInvest: reInvest,
            positionId: positionId,
            productId: productId,
            apiErrorHandler: (error) => true,
          )
          .then((value) {})
          .onError((error, stackTrace) {
            if (error is! MSXJCBizError) {
              return;
            }
            if (error.mc == "SHARK_REINVEST_001" || error.mc == "SHARK_REINVEST_002") {
              final content = error.mc == "SHARK_REINVEST_001" ? context.l10n().shark_reinvest_error1 : context.l10n().shark_reinvest_error2;
              showBasicDialog(
                context: context,
                title: context.l10n().finance_autoContinue,
                content: content,
                positiveText: context.l10n().i_know,
              );
            } else {
              // 走native提示
              var value = MSXLocalizationUtils.getString(context, error.mc);
              String msg = value;
              if (kDebugMode) {
                msg = "$value ${error.requestOptions.path}";
              }
              XCMToast.error(msg);
            }
      });
  }

  // 获取自动续投状态
  static Future<MSXSharkFinReinvestHttp?> getSharkFinReinvest({ required String productId, }) async {
    final result = await MSXFinanceSharkFinRepository().getReinvest(productId: productId);
    final invested = result["invested"] as bool?;
    final allowed = result["allowed"] as bool?;
    final amount = result["amount"] as num?;
    return Future.value(MSXSharkFinReinvestHttp(invested, allowed, amount));
  }
}

class MSXSharkFinReinvestHttp {
  bool? invested;
  bool? allowed;
  num? amount;
  MSXSharkFinReinvestHttp(
    this.invested,
    this.allowed,
    this.amount,
  );
}
