import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';

/// 链上交易的下单按钮的封装
class MSXOnChainTradeSubmitButton extends ConsumerStatefulWidget {
  const MSXOnChainTradeSubmitButton(
      {super.key,
      required this.state,
      this.isPause,
      this.onChainDetailModel,
      required this.canOnClick,
      required this.callBack});

  //买入状态还是卖出状态
  final int state;

  //是否是暂停状态，包括升级中，暂停交易等不可点击状态
  final bool? isPause;

  //是否可点击的父组件方法回调
  final ValueGetter<bool> canOnClick;

  //下单按钮的点击回调
  final VoidCallback callBack;

  /// 币对详情
  final MSXOnChainTokenDetailModel? onChainDetailModel;

  @override
  ConsumerState<MSXOnChainTradeSubmitButton> createState() {
    return MSXOnChainTradeSubmitButtontState();
  }
}

class MSXOnChainTradeSubmitButtontState
    extends ConsumerState<MSXOnChainTradeSubmitButton>
    with WidgetsBindingObserver {
      
  /// 获取币种名
  String get currencyName {
    return widget.onChainDetailModel?.symbol ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (widget.isPause == true) {
          return;
        }
        if (MSXUserInfoManager().isLogin()) {
          if (widget.canOnClick()) {
            widget.callBack.call();
          }
        } else {
          pushToLogin();
        }
      },
      child: Container(
        width: double.infinity,
        height: MSXUIConstants.px_40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.state == 0
              ? widget.isPause == true
                  ? context.cvColors().positiveA20
                  : context.cvColors().positive
              : widget.isPause == true
                  ? context.cvColors().negativeA20
                  : context.cvColors().negative,
          borderRadius: BorderRadius.circular(MSXUIConstants.px_20),
        ),
        child: Text(
          MSXUserInfoManager().isLogin()
              ? widget.state == 0
                  ? context.l10n().buy_with_coin.format([currencyName])
                  : context.l10n().sell_with_coin.format([currencyName])
              : context.l10n().login,
          style: context.font16().copyWith(
              color: context.cvColors().white, fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    }
  }
}
