import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

// ignore: must_be_immutable
class MSXJCFuturesEmptyGuide extends ConsumerStatefulWidget {
  final MSXJCFuturesPageType pageType;
  final MSXKlineMarketType coinType;
  final EdgeInsets padding;
  final String? text;

  const MSXJCFuturesEmptyGuide({
    super.key,
    required this.pageType,
    required this.coinType,
    required this.padding,
    this.text,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesEmptyGuideState();
  }
}

class MSX_JCFuturesEmptyGuideState extends ConsumerState<MSXJCFuturesEmptyGuide> {
  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: widget.coinType));
  }

  void _addListen() {
    ref.listen(futuresStateProvider(type: widget.coinType).select((v) => v.balanceM),
        (previous, next) {
      setState(() {});
    });
    ref.listen(futuresStateProvider(type: widget.coinType).select((v) => v.tickerM),
        (previous, next) {
      setState(() {});
    });
    ref.listen(futuresStateProvider(type: widget.coinType).select((v) => v.markPriceM),
        (previous, next) {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    _addListen();
    if (MSXUserInfoManager().isLogin()) {
      return Padding(
        padding: widget.padding,
        child: widget.coinType.isDemoFutures() ? _buildEmpty(context) : _buildGuild(context),
      );
    }
    return Padding(
      padding: widget.padding,
      child: _buildEmpty(context),
    );
  }

  Widget _buildGuild(BuildContext context) {
    final symbolM = _futuresState.symbolM;
    final userBalance = MSXUserInfoManager().isLogin()
        ? _futuresState.getRealAvailableBalance(scale: symbolM.coinPrecision)
        : "0";
    // 余额尚不可计算时保持空状态，避免把未知余额当作没钱而展示充值引导。
    if (userBalance == '--') return _buildEmpty(context);
    bool userHavebalance = (double.tryParse(userBalance) ?? 0) > 0;

    final isLeader = isLeaderFromleaderApplyState();
    if (isLeader) {
      return userHavebalance ? _buildEmpty(context) : _buildEmptyGuide(context);
    } else {
      if (widget.coinType.isFutureU) {
        //U本位
        if (widget.pageType == MSXJCFuturesPageType.orders) {
          return userHavebalance ? _buildEmpty(context) : _buildEmptyGuide(context);
        }
        return (userHavebalance ? _buildCopyGuide(context) : _buildEmptyGuide(context));
      } else {
        // 币本位
        return userHavebalance ? _buildEmpty(context) : _buildEmptyGuide(context);
      }
    }
  }

  Widget _buildEmpty(BuildContext context) {
    return MSXEmptyDataWidget(
        top: 0,
        prompt: widget.text ?? context.l10n().no_data,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult));
  }

  //

  Widget _buildCopyGuide(BuildContext context) {
    return MSXEmptyDataWidget(
        top: 0,
        prompt: context.l10n().no_data,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult));
  }

  Widget _buildEmptyGuide(BuildContext context) {
    return MSXEmptyDataWidget(
        top: 0,
        prompt: context.l10n().no_data,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult));
  }
}
