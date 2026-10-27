import 'dart:async';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_controller/msx_spot_on_chain_trade_controller.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_trade_setting_model.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_widget/msx_trade_fee_setting/msx_on_chain_slippage_setting_dialog.dart';

/// 交易页面显示当前滑点和Gas费组件
class MSXOnChainTradeFeeWidget extends StatefulWidget {
  const MSXOnChainTradeFeeWidget({
    super.key,
    required this.controller,
  });

  final MSXOnChainTradeController controller;

  @override
  State<MSXOnChainTradeFeeWidget> createState() => MSX_OnChainTradeFeeWidgetState();
}

class MSX_OnChainTradeFeeWidgetState extends State<MSXOnChainTradeFeeWidget> {
  /// 登录态监听
  StreamSubscription<MSXUserLoginStatusEvent>? _userLoginStatusEventSubscription;

  /// 保存上一次链原生代币
  /// Gas费单位耦合了 tokenDetail 接口，该值用于处理同一条链时不受 tokenDetail 置空影响
  /// 不同一条链，切换时已在 controller 中 changeSymbol 时处理
  String preChainCoinSymbol = "";

  @override
  void initState() {
    super.initState();

    // 用户登录状态改变
    _userLoginStatusEventSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin && widget.controller.tradeSettingModel == null) {
        // widget.controller.getOnChainTradeSettings().then((_) {
        //   if (mounted) {
        //     setState(() {
        //     });
        //   }
        // });
      } else {
        if (mounted) {
          setState(() {
            widget.controller.tradeSettingModel = null;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    super.dispose();

    _userLoginStatusEventSubscription?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    if (!MSXUserInfoManager().isLogin()) {
      return const SizedBox();
    }

    return GetBuilder<MSXOnChainTradeController>(
      id: MSXOnChainTradeController.onChainTradeGasFeeUpdate,
      builder: (logic) {
        if (widget.controller.tradeSettingModel == null) {
          return const SizedBox();
        }
        return InkWell(
          onTap: () async {
            if (!MSXUserInfoManager().isLogin()) {
              pushToLogin();
              return;
            }
            MSXOnChainTracker.trackButtonClick(
              'OnChain交易设置入口点击',
              screenName: '交易页面',
            );
            // if (widget.controller.tradeSettingModel == null) {
            //   await widget.controller.getOnChainTradeSettings();
            // }
            showOnChainSlippageSettingDialog(
              context,
              tradeSettingModel: widget.controller.tradeSettingModel,
              chainCoinSymbol: widget.controller.tokenDetail.value?.chainCoinSymbol,
              confirmClick: (int? level, String? slippage) async {
                MSXOnChainTracker.trackButtonClick(
                  'OnChain交易设置弹窗确认按钮点击',
                  screenName: '交易设置底部弹窗',
                );
                // await widget.controller.setOnChainTradeSettings(
                //   slippage: slippage,
                //   level: level,
                // );
                widget.controller.calcOrderEvent.add(null);
              },
            );
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.cvColors().bgInput,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _createSlippageWidget(
                  context: context,
                  tradeSettingModel: widget.controller.tradeSettingModel!,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _createGasWidget(
                    context: context,
                    tradeSettingModel: widget.controller.tradeSettingModel!,
                  ),
                ),
                const SizedBox(width: 12),
                _crateAccessArrow(context: context),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 当前滑点
  Widget _createSlippageWidget({
    required BuildContext context,
    required MSXOnChainTradeSettingModel tradeSettingModel,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          context.l10n().on_chain_trade_slippage,
          style: context.cvColors().textThird.s12W400,
        ),
        const SizedBox(width: 4),
        Container(
          height: 18,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(
              color: context.cvColors().textFirst,
              width: 1,
            ),
            borderRadius: const BorderRadius.all(
              Radius.circular(4),
            ),
          ),
          child: Text(
            tradeSettingModel.slippageChangeRate,
            style: context.cvColors().textFirst.s10W400,
          ),
        ),
      ],
    );
  }

  /// 当前Gas费
  Widget _createGasWidget({
    required BuildContext context,
    required MSXOnChainTradeSettingModel tradeSettingModel,
  }) {
    int currentIndex = (tradeSettingModel.priorityLevel ?? 0) - 1;
    MSXOnChainGasFeesModel? currentGasFeesModel;
    int totalLevel = tradeSettingModel.gasFeesList?.length ?? 0;
    if (currentIndex >= 0 && currentIndex < totalLevel) {
      currentGasFeesModel = tradeSettingModel.gasFeesList?[currentIndex];
    }

    if (currentGasFeesModel == null) {
      return const SizedBox();
    }

    String currentLevelStr = getPriorityLevelStr(
      context: context,
      priorityLevel: currentGasFeesModel.level,
    );
    double currentFee = currentGasFeesModel.gasFee ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            context.l10n().on_chain_trade_gas_value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textThird.s12W400,
          ),
        ),
        const SizedBox(width: 4),
        Container(
          height: 18,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(
              color: context.cvColors().textFirst,
              width: 1,
            ),
            borderRadius: const BorderRadius.all(
              Radius.circular(4),
            ),
          ),
          child: Obx(() {
            String symbol = widget.controller.tokenDetail.value?.chainCoinSymbol ?? '';
            if (symbol.isNotEmpty) {
              preChainCoinSymbol = symbol;
            } else {
              symbol = preChainCoinSymbol;
            }
            return Text(
                "$currentLevelStr $currentFee $symbol",
                style: context.cvColors().textFirst.s10W400,
              );
            }
          ),
        )
      ],
    );
  }

  /// 根据等级获取Gas费对应的交易速度描述文案
  String getPriorityLevelStr({
    required BuildContext context,
    int? priorityLevel,
  }) {
    switch (priorityLevel) {
      case 1:
        return context.l10n().on_chain_trade_speed_normal;
      case 2:
        return context.l10n().on_chain_trade_speed_fast;
      case 3:
        return context.l10n().on_chain_trade_speed_very_fast;
      default:
        return context.l10n().on_chain_trade_speed_normal;
    }
  }

  /// 设置页面进入下一级提示图标
  Widget _crateAccessArrow({
    required BuildContext context,
  }) {
    return SvgPicture.asset(
      context.assetNoDark(MsximageAsset.assetSvgMsxOnAccessArrow),
      width: 16,
      height: 16,
      colorFilter: ColorFilter.mode(
        context.cvColors().textFirst,
        BlendMode.srcATop,
      ),
    );
  }
}
