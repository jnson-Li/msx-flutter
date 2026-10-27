import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

///单位设置的弹窗
void showUnitSettingDialog(
    {required BuildContext context,
    required MSXKlineMarketType coinType,
    MSXFuturesSymbolModel? symbolM}) {
  MSXUserBehaviorTracker().trackPageView('单位设置弹出框', isDialog: true);
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      backgroundColor: context.cvColors().bgFirst,
      builder: (context) {
        return MSX_FuturesUnitSettingsDialog(
          coinType: coinType,
          symbolM: symbolM,
        );
      });
}

class MSX__FuturesUnitSettingsDialogState
    extends ConsumerState<MSX_FuturesUnitSettingsDialog> {
  @override
  Widget build(BuildContext context) {
    final unitText = widget.coinType.amountsUnit(
        ref: ref, unitType: MSXUnitType.amount, symbolModel: widget.symbolM);
    return SafeArea(
      child: Container(
        padding:
            EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: MSXCommonDialogHeaderWidget(
                title: context.l10n().futures_unit_setting,
                isShowCloseBtn: false,
                titleOnLeft: true,
              ),
            ),
            const SizedBox(
              height: MSXUIConstants.px_20,
            ),
            _rowItemBody(
                type: MSXUnitType.amount,
                subTitle: context
                    .l10n()
                    .futures_amount_value_tips
                    .format([unitText])),
            _rowItemBody(
              type: MSXUnitType.cont,
              subTitle: MSXFuturesQuantityText.contractUnitDescription(
                context,
                widget.symbolM ??
                    ref.read(
                      futuresStateProvider(type: widget.coinType)
                          .select((value) => value.symbolM),
                    ),
              ),
            ),
            _rowItemBody(
                type: MSXUnitType.costValue,
                subTitle: context.l10n().futures_cost_value_tips_2),
            _rowItemBody(
                type: MSXUnitType.nominalValue,
                subTitle: context.l10n().futures_nominal_value_tips_2),
            //     MSXCommonDividerLine(),
            // _getCostWidget(),
          ],
        ),
      ),
    );
  }

  Widget _getCostWidget() {
    return Row(
      children: [
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIconsColoseIcon, noDark: true),
          width: MSXUIConstants.px_16,
          height: MSXUIConstants.px_16,
          colorFilter: ColorFilter.mode(
              context.cvColors().iconFillColor, BlendMode.srcIn),
        ),
        const SizedBox(
          width: 16,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'By Cost',
              style: context.cvColors().textFirst.s16W500,
            ),
            const SizedBox(
              height: 12,
            ),
            Text(
                'Place an order by cost(trading fee uncluded). Cost won’t change when you adjust the leverage',
                style:
                    context.cvColors().textThird.s12W400.copyWith(height: 1.6)),
          ],
        ),
      ],
    );
  }

  Widget _rowItemBody(
      {required MSXUnitType type, String? title, String subTitle = ""}) {
    title ??= type.getName(context);
    final unitType = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.unitType));
    final unitText = widget.coinType
        .amountsUnit(ref: ref, unitType: type, symbolModel: widget.symbolM);
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 0, 0, 12),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: unitType != type
              ? Border.fromBorderSide(BorderSide(
                  color: context.cvColors().divideSecondLine, width: 1))
              : Border.fromBorderSide(
                  BorderSide(color: context.cvColors().textFirst, width: 1)),
          color: context.cvColors().bgFirst),
      child: InkWell(
        onTap: () {
          MSXMMKVUtil.setInt(widget.coinType.appLocalKey, type.value);
          XCMToast.success(context.l10n().set_success);
          MSXUserBehaviorTracker().trackButtonClick('合约切换单位Item点击事件',
              screenName: '合约切换单位弹框',
              extraData: {
                'unitType': unitType.value,
              });

          /// 存一份在flutter的监听里
          ref
              .read(futuresStateProvider(type: widget.coinType).notifier)
              .updateUnitType(type);
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          constraints: const BoxConstraints(minHeight: 56),
          child: Center(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.cvColors().textFirst.s16W500,
                  ),
                  const Spacer(),
                  Text(
                    unitText,
                    style: context.cvColors().textFirst.s16W400,
                  ),
                ],
              ),
              if (subTitle.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 6, 6, 0),
                  child: Text(
                    subTitle,
                    style: context.cvColors().textSecond.s12W400,
                    strutStyle: const StrutStyle(height: 1),
                  ),
                ),
              ]
            ],
          )),
        ),
      ),
    );
  }
}

class MSX_FuturesUnitSettingsDialog extends ConsumerStatefulWidget {
  final MSXKlineMarketType coinType;
  final MSXFuturesSymbolModel? symbolM;
  const MSX_FuturesUnitSettingsDialog({required this.coinType, this.symbolM});
  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX__FuturesUnitSettingsDialogState();
}
