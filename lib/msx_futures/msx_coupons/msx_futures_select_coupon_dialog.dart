import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_coupons/msx_futures_coupon_desc_dialog.dart';
import 'package:msx/msx_futures/msx_coupons/msx_futures_coupon_order_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_dash_line.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 选择体验金券的弹窗
void showSelectCouponDialog(BuildContext context, {required MSXKlineMarketType coinType}) {
  showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      useSafeArea: false,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXFuturesSelectCouponDialog(coinType: coinType);
      });
}

class MSXFuturesSelectCouponDialog extends ConsumerStatefulWidget {
  const MSXFuturesSelectCouponDialog({super.key, required this.coinType});
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesSelectCouponDialogState();
}

class MSX_FuturesSelectCouponDialogState
    extends ConsumerState<MSXFuturesSelectCouponDialog> {
  int _selectIndex = 0;
  List<MSXFuturesCouponModel> _showList = [];

  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  void _onTapConfirm() {
    /// 判断是否弹出提示框
    // LocalDataStore().getBool(kJCFuturesCouponsNoPrompt).then((value) {
    //   bool result = value ?? false;
    //   if (!result) {
    //     _showCouponDescDialog();
    //   } else {
    //     _toCouponOrderDialog();
    //   }
    // });

    final value = MSXMMKVUtil.getBool(kJCFuturesCouponsNoPrompt);
    bool result = value ?? false;
    if (!result) {
      _showCouponDescDialog();
    } else {
      _toCouponOrderDialog();
    }
  }

  void _showCouponDescDialog() {
    showBasicDialog(
      context: context,
      title: context.l10n().bonuses,
      positiveText: context.l10n().ok,
      positiveOnPressed: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        _toCouponOrderDialog();
      },
      customContent: MSXFuturesCouponDescDialog(
        title: context.l10n().bonuses,
        content: context.l10n().bonuses_coupon_confirm_tips,
        checkBtnTitle: context.l10n().futures_no_more_prompts,
      ),
    );
  }

  void _toCouponOrderDialog() {
    Navigator.of(context).pop();
    final model = _showList.elementAtOrDefault(
        _selectIndex, MSXFuturesCouponModel.fromJson({}));
    showCouponOrderConfirmDialog(context, coinType: _coinType, couponM: model);
  }

  @override
  void initState() {
    super.initState();
    _showList = ref.read(futuresStateProvider(type: _coinType)).validCouponList;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MSXCommonDialogHeaderWidget(
            title: context.l10n().choose_bonuses,
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(0, 10, 0, 20),
            constraints:
                BoxConstraints(maxHeight: kJCScreenUtil.screenHeight * 0.65),
            child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                itemCount: _showList.length,
                itemBuilder: _itemBuilder),
          ),
          MSXCommonButton(
            context.l10n().confirm,
            btnStyle: MSXCommonButtonStyle.black,
            height: 48,
            borderRadius: 24,
            onTap: () => _onTapConfirm(),
          )
        ],
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final model =
        _showList.elementAtOrDefault(index, MSXFuturesCouponModel.fromJson({}));
    final lever = model.leverage;
    final symbolText = model.symbol.toUpperCase().replaceFirst("_", "");
    final countText = model.amount;
    final coinText = model.coin.toUpperCase();
    final typeText = model.type == "FUTURE_EXPERIENCE"
        ? context.l10n().futures_bonus
        : context.l10n().welfare_center_coupon_name;
    final endTime = model.endTime;
    final dateText = DateFormat('yyyy-MM-dd HH:mm:ss')
        .format(DateTime.fromMillisecondsSinceEpoch(endTime));

    return InkWell(
      onTap: () {
        setState(() {
          _selectIndex = index;
        });
      },
      child: Stack(children: [
        Container(
          padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
          margin: const EdgeInsets.only(top: 16),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: index == _selectIndex
                    ? context.cvColors().textFirst
                    : context.cvColors().bgThird,
                width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 90,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(countText,
                        style: context.font22().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(
                      height: 2,
                    ),
                    Text(coinText,
                        style: context.font12().regular().copyWith(
                              color: context.cvColors().textSecond,
                            )),
                  ],
                ),
              ),
              Container(
                height: 60,
                child: MSXDashLine(
                  direction: Axis.vertical,
                  dashLength: 2,
                  dashSpacing: 2,
                  color: context.cvColors().divideSecondLine,
                ),
              ),
              const SizedBox(
                width: 20,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(typeText,
                        style: context
                            .font15()
                            .copyWith(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text(
                        "${context.l10n().welfare_center_expire_time} $dateText",
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().textThird)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                              "${context.l10n().welfare_center_lever_limit} $lever，${context.l10n().copuons_limited_coin_pair} $symbolText",
                              style: context.font12().copyWith(
                                  color: context.cvColors().textThird)),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 2, right: 4),
                          child: InkWell(
                            onTap: () {
                              showBasicDialog(
                                  context: context,
                                  title:
                                      context.l10n().copuons_limited_coin_pair,
                                  content: model.getSymbolsStr,
                                  positiveText: context.l10n().jc_sure);
                            },
                            child: SvgPicture.asset(
                                context.asset(
                                    'assets/icons/common_arrow_right.svg',
                                    noDark: true),
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textThird,
                                    BlendMode.srcIn)),
                          ),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ],
          ),
        ),
        Visibility(
          visible: index == _selectIndex,
          child: Positioned(
              bottom: 0,
              right: 0,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.only(bottomRight: Radius.circular(12)),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxFuturesFutureBonusSelected,
                      noDark: false),
                  width: 28,
                  height: 28,
                ),
              )),
        )
      ]),
    );
  }
}
