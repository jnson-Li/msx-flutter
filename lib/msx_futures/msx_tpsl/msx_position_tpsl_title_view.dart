import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_position_tpsl_sort_type_dialog.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';

import 'package:msx/msx_tracker/msx_user_tracker.dart';

class MSXPositionTpslTitleView extends ConsumerStatefulWidget {
  const MSXPositionTpslTitleView({
    super.key,
    required this.coinType,
    required this.positionM,
    required this.sortType,
    this.sortOnClick,
    required this.cancelAllBlock,
  });

  // 币种
  final MSXKlineMarketType coinType;

  final MSXFuturesPositionModel positionM;
  // 撤销全部
  final GestureTapCallback cancelAllBlock;

  /// 排序按钮点击
  final ValueChanged<MSXFuturesTpslSortType>? sortOnClick;

  final MSXFuturesTpslSortType sortType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXPositionTpslTitleViewState();
  }
}

class MSXPositionTpslTitleViewState extends ConsumerState<MSXPositionTpslTitleView> {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildContentView(),
      ],
    );
  }

  Widget _buildContentView() {
    return Container(
      // height: 40,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 6),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              showFuturesTpslSelectTypeDialog(
                context: context,
                tpslSortType: widget.sortType,
                onClick: (value) {
                  widget.sortOnClick?.call(value);
                },
              );
            },
            child: Container(
              height: 24,
              alignment: Alignment.center,
              decoration: const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(4))),
              child: Row(children: [
                Text(
                  widget.sortType.getTypeName(context),
                  style: context.cvColors().textFirst.s12W400,
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ),
                ),
                const SizedBox(
                  width: 2,
                ),
                context.walletDropDownImage()
              ],
              ),
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: () {
              widget.cancelAllBlock.call();
            },
            child: Container(
              height: 24,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
              ),
              decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: const BorderRadius.all(Radius.circular(4))),
              child: Text(context.l10n().spot_cancel_all,
                  style: context.cvColors().textFirst.s12W400,
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          InkWell(
            onTap: () {
              ref
                  .read(stopPLProvider(
                          coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.fixed)
                      .notifier)
                  .state = MSXFuturesStopPLState.init();
              ref
                  .read(stopPLProvider(
                          coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.all)
                      .notifier)
                  .state = MSXFuturesStopPLState.init();
              MSXUserBehaviorTracker().trackButtonClick('合约仓位止盈止损添加按钮点击',
                  screenName: '止盈止损弹框');
              showTpslSettingDialog(
                  context: context,
                  coinType: _coinType,
                  positionM: widget.positionM,
                  isSelectedAll: false,
                  isUpdate: false);
            },
            child: Container(
              height: 24,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
              ),
              decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: const BorderRadius.all(Radius.circular(4))),
              child: Row(
                children: [
                  SvgPicture.asset(
                    context.assetNoDark(MsximageAsset.assetSvgMsxFuturesTpslAdd),
                    width: 12,
                    height: 12,
                    colorFilter:
                        ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                  ),
                  const SizedBox(
                    width: 2,
                  ),
                  Text(context.l10n().futures_tpsl_add,
                      style: context.cvColors().textFirst.s12W400,
                      strutStyle: const StrutStyle(
                        forceStrutHeight: true,
                      ))
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
