import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';

// 只隔离网络边界，弹窗校验、成功提交及状态刷新仍走同一条生产链路。
typedef MarginTypeSubmit =
    Future<void> Function(
      MSXKlineMarketType market,
      String symbol,
      String positionType,
      bool allSymbols,
    );
final marginTypeSubmitProvider = Provider<MarginTypeSubmit>(
  (ref) => (market, symbol, type, all) async {
    await MSXFuturesRepository(type: market).updatePositionType(
      symbol: symbol,
      positionSide: 'BOTH',
      positionType: type,
      isAllSymbol: all,
    );
  },
);
final marginTypePositionsLoaderProvider =
    Provider<
      Future<List<MSXFuturesPositionModel>> Function(MSXKlineMarketType)
    >(
      (ref) =>
          (market) => MSXFuturesRepository(type: market).allPositionList(),
    );

/// 保证金模式弹窗
void showMarginTypeDialog(
  BuildContext context, {
  required MSXFuturesMarginTypeDialog dialog,
}) {
  MSXUserBehaviorTracker().trackPageView('保证金模式弹框', isDialog: true);
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return dialog;
      });
}

class MSXFuturesMarginTypeDialog extends ConsumerStatefulWidget {
  const MSXFuturesMarginTypeDialog({
    super.key,
    required this.coinType,
    required this.symbolM,
    required this.isCross,
  });
  final MSXKlineMarketType coinType;
  final MSXFuturesSymbolModel symbolM; // 交易对的配置
  final bool isCross;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesMarginTypeDialogState();
}

class MSX_FuturesMarginTypeDialogState extends ConsumerState<MSXFuturesMarginTypeDialog> {
  // 是否选中全仓
  bool _isSelectedCross = true;
  // 是否选中对所有交易对生效
  bool _isAllSymbol = false;
  bool _isSubmitting = false;

  // 是否可以切换仓位类型
  bool _hasBlockingActivity() {
    return MSXFuturesDataCenter.hasMarginTypeBlockingActivity(
      coinType: widget.coinType,
      symbol: widget.symbolM.symbol,
    );
  }

  @override
  void initState() {
    super.initState();
    _isSelectedCross = widget.isCross;
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Future<void> _fetchUpdate() async {
    final symbol = widget.symbolM.symbol;
    final pType = _isSelectedCross ? "CROSSED" : "ISOLATED";
    if (_isSubmitting || !widget.symbolM.supportsPositionType(pType)) return;
    final allSymbols = _isAllSymbol;
    final identity = ref.read(leverageAccountProvider);
    final account = identity();
    if (account == null) return;
    final submit = ref.read(marginTypeSubmitProvider);
    final positions = ref.read(marginTypePositionsLoaderProvider);
    final notifier = ref.read(
      futuresStateProvider(type: widget.coinType).notifier,
    );
    final mode = ref.read(leverModelProvider(widget.coinType).notifier);
    setState(() => _isSubmitting = true);

    EasyLoading.show();
    MSXUserBehaviorTracker().trackButtonClick(
      '切换保证金弹框确认按钮点击',
      screenName: '合约保证金模式切换弹框',
      extraData: {
        'symbol': symbol,
        'positionSide': 'BOTH',
        'positionType': pType,
        'isAllSymbol': _isAllSymbol,
      },
    );

    MSXEventsTrackUtil.track(
      futuresMarginModeSwitchClick,
      properties: {
        'from_mode': widget.isCross ? "CROSSED" : "ISOLATED",
        'to_mode': pType,
        'symbol': symbol,
        'contract_type': widget.coinType.eventTrackType,
      },
    );

    try {
      await submit(widget.coinType, symbol, pType, allSymbols);
      if (!mounted || identity() != account) return;
      // 仅在接口成功后同步空仓回退配置；查询返回 null 时也能展示刚保存的类型。
      // 持仓与账户模式刷新完成再关闭，查询失败不回滚已成功保存的选择。
      notifier.applyMarginTypeChange(
        symbol: symbol,
        positionType: pType,
        allSymbols: allSymbols,
      );
      try {
        await Future.wait([
          notifier.refreshPositions(() => positions(widget.coinType)),
          mode.getLeverageMode(),
        ]);
      } catch (error) {
        logger.w(
          'Margin type refresh failed: market=${widget.coinType.name}, error=${error.runtimeType}',
        );
        if (mounted && identity() == account) {
          XCMToast.warning(context.l10n().connection_failed_try_again);
        }
      }
      if (mounted && identity() == account) context.pop();
    } catch (error) {
      logger.w(
        'Margin type change failed: market=${widget.coinType.name}, error=${error.runtimeType}',
      );
      if (mounted && identity() == account) {
        XCMToast.error(context.l10n().set_fail);
      }
    } finally {
      EasyLoading.dismiss();
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _body() {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MSXCommonDialogHeaderWidget(
              titleOnLeft: true,
              title: context.l10n().futures_margin_type,
              isShowCloseBtn: false,
            ),
            const SizedBox(
              height: 16,
            ),
            _listWidget(),
            const SizedBox(height: 10),
            _rowOfCheckButton(),
            _confirmButton(),
          ],
        ),
      ),
    );
  }

  Widget _confirmButton() {
    return InkWell(
      onTap: _isSubmitting ? null : () {
        if (!_canSelectPositionType(_isSelectedCross)) return;
        if (_hasBlockingActivity()) {
          XCMToast.warning(context.l10n().futures_cannot_modify_ptype);
          return;
        }
        _fetchUpdate();
      },
      child: Container(
        height: 48,
        margin: const EdgeInsets.only(top: 0, bottom: 0),
        decoration: BoxDecoration(
            color: context.cvColors().bgInversePrimary, borderRadius: BorderRadius.circular(24)),
        child: Center(
          child: Text(
            context.l10n().confirm,
            style: context.font16().copyWith(
                color: context.cvColors().textInverseMain, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  Widget _rowOfCheckButton() {
    return
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: InkWell(
              onTap: () {
                if (_isSubmitting) return;
                setState(() {
                  _isAllSymbol = !_isAllSymbol;
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      context.asset(
                        _isAllSymbol
                            ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                            : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
                        noDark: true,
                      ),
                      width: 12,
                      height: 12,
                      colorFilter: ColorFilter.mode(
                        _isAllSymbol
                            ? context.cvColors().textFirst
                            : context.cvColors().borderStrong,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        context.l10n().futures_margin_type_adjust_all,
                        style: context.cvColors().textSecond.s12W400,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: InkWell(
              onTap: () {
                showCommonTipsBottomSheetDialog(context,
                    title: context.l10n().hint,
                    content: context.l10n().futures_margin_type_info_desc,
                    useInverseButtonStyle: true);
              },
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsFuturesIconInfo, noDark: true),
                width: 14,
                colorFilter: ColorFilter.mode(context.cvColors().textThird, BlendMode.srcATop),
              ),
            ),
          ),
        ],
      );
  }

  Widget _listWidget() {
    return Column(
      children: [
        _rowOfTypeWidget(
          title: context.l10n().full_warehouse,
          subTitle: context.l10n().futures_cross_type_desc,
          isCross: true,
        ),
        const SizedBox(
          height: 16,
        ),
        _rowOfTypeWidget(
          title: context.l10n().futures_isolated,
          subTitle: context.l10n().futures_isolated_type_desc,
          isCross: false,
        ),
      ],
    );
  }

  Widget _rowOfTypeWidget({
    required String title,
    required String subTitle,
    required bool isCross,
  }) {
    final supported = widget.symbolM.supportsPositionType(isCross ? 'CROSSED' : 'ISOLATED');
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: _isSelectedCross == isCross
            ? Border.fromBorderSide(BorderSide(color: context.cvColors().textFirst, width: 1))
            : Border.fromBorderSide(BorderSide(color: context.cvColors().borderStrong, width: 1)),
      ),
      child: InkWell(
        onTap: _isSubmitting ? null : () {
          if (!_canSelectPositionType(isCross)) return;
          if (_hasBlockingActivity()) {
            XCMToast.warning(context.l10n().futures_cannot_modify_ptype);
            return;
          }
          setState(() {
            _isSelectedCross = isCross;
          });
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: supported ? context.cvColors().textFirst.s16W500 : context.cvColors().textThird.s16W500,
            ),
            const SizedBox(height: 8),
            Text(subTitle,
                style: context.cvColors().textFirst.s12W400.copyWith(
                      color: _isSelectedCross == isCross
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird,
                    )),
          ],
        ),
      ),
    );
  }

  // 灰色表示不可选，但保留点击反馈；配置不可用与明确不支持分别提示。
  bool _canSelectPositionType(bool isCross) {
    if (widget.symbolM.supportsPositionType(isCross ? 'CROSSED' : 'ISOLATED')) {
      return true;
    }
    XCMToast.warning(widget.symbolM.hasSupportedPositionTypes
        ? context.l10n().futures_margin_type_unsupported
        : context.l10n().futures_margin_type_config_unavailable);
    return false;
  }
}
