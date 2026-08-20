import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_currency_model.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_trade_model.dart';
import 'package:msx/main.dart';

Future showEventTradingPreferencesSettingDialog(
    {required BuildContext context,
    required List<MSXEventCurrencyModel> currencyList,
    required MSXEventTradeRealtimeModel? realtimeConfig}) {
  MSXEventsTrackUtil.track('show_event', properties: {
    MSXCommonEvent.pageId.name: 'trade_events_contract',
    MSXCommonEvent.objId.name: 'event_contract_preference_setup'
  });
  return showCustomBottomSheet(
    context,
    title: '',
    isShowCancel: false,
    isShowConfirm: false,
    customWidgets: [
      MSXEventTradingPreferencesSetting(
        currencyList: currencyList,
        realtimeConfig: realtimeConfig,
      ),
    ],
  );
}

/// 事件合约偏好设置
class MSXEventTradingPreferencesSetting extends StatelessWidget {
  final List<MSXEventCurrencyModel> currencyList;
  final MSXEventTradeRealtimeModel? realtimeConfig;

  const MSXEventTradingPreferencesSetting(
      {super.key, required this.currencyList, required this.realtimeConfig});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.cvColors().bgFirst,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部限额卡片
          _buildLimitCard(context),
          const SizedBox(height: 12),
          // 交易对表格
          _buildCurrencyTable(context),
          const SizedBox(height: 16),
          Transform.translate(
            offset: const Offset(-16, 0),
            child: MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          ),
          _buildActionButtons(context),
        ],
      ),
    );
  }

  /// 限额卡片
  Widget _buildLimitCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          _buildLimitRow(
            context,
            context.l10n().event_trading_current_order_limit,
            realtimeConfig?.dailyMaxCountThreshold?.toString() ?? '--',
          ),
          const SizedBox(height: 8),
          _buildLimitRow(
            context,
            context.l10n().event_trading_daily_max_loss,
            realtimeConfig?.dailyMaxLossThreshold?.toDecimalString(scale: 2) ?? '--',
          ),
        ],
      ),
    );
  }

  Widget _buildLimitRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.cvColors().textThird.s14W400,
        ),
        Text(
          value,
          style: context.cvColors().textFirst.s14W500,
        ),
      ],
    );
  }

  /// 交易对表格
  Widget _buildCurrencyTable(BuildContext context) {
    return Column(
      children: [
        // 表头
        _buildTableHeader(context),
        // 数据行
        ...currencyList.map((currency) => _buildTableRow(context, currency)),
      ],
    );
  }

  Widget _buildTableHeader(BuildContext context) {
    return Container(
      height: 36,
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.l10n().event_trading_symbol,
              style: context.cvColors().textThird.s12W400,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              context.l10n().event_trading_min_order_amount,
              style: context.cvColors().textThird.s12W400,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n().event_trading_max_order_amount,
              style: context.cvColors().textThird.s12W400,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(BuildContext context, MSXEventCurrencyModel currency) {
    // 从第一个 period 的第一个 direction 获取 min/max amount
    final firstDirection =
        currency.periodList.isNotEmpty && currency.periodList.first.directionList.isNotEmpty
            ? currency.periodList.first.directionList.first
            : null;
    final minAmount = firstDirection?.minStakeAmount ?? '--';
    final maxAmount = firstDirection?.maxStakeAmount ?? '--';

    return Container(
      height: 40,
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            child: Text(
              currency.displayName,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              minAmount,
              style: context.cvColors().textFirst.s14W500,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              maxAmount,
              style: context.cvColors().textFirst.s14W500,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  /// 菜单按钮
  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 16, left: 12, right: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildActionButton(
            context,
            icon: MsximageAsset.assetSvgMsxFuturesRecharge,
            label: context.l10n().wallet_recharge,
            onTap: () {
              MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name, properties: {
                MSXCommonEvent.pageId.name: 'trade_events_contract',
                MSXCommonEvent.objId.name: 'event_contract_preference_setup',
                MSXCommonEvent.objText.name: 'deposit'
              });
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
              pushDepositDialog(context);
            },
          ),
          const SizedBox(width: 45),
          if (Global.channelConfigModel?.appConfig?.showTransfer == true) ...[
            _buildActionButton(
              context,
              icon: MsximageAsset.assetSvgMsxFuturesTransfer,
              label: context.l10n().wallet_transfer,
              onTap: () {
                MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name, properties: {
                  MSXCommonEvent.pageId.name: 'trade_events_contract',
                  MSXCommonEvent.objId.name: 'event_contract_preference_setup',
                  MSXCommonEvent.objText.name: 'transfer'
                });
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                pushToTransfer(from: 'SPOT', to: 'FUTURES_U', currency: 'usdt');
              },
            ),
            const SizedBox(width: 45),
          ],
          _buildActionButton(
            context,
            icon: MsximageAsset.assetSvgMsxFuturesFuturesinfo,
            label: context.l10n().recharge_fast_question,
            onTap: () {
              MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name, properties: {
                MSXCommonEvent.pageId.name: 'trade_events_contract',
                MSXCommonEvent.objId.name: 'event_contract_preference_setup',
                MSXCommonEvent.objText.name: 'Q&A'
              });
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
              pushToHelpCenter();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: SizedBox(
              width: 24,
              height: 24,
              child: SvgPicture.asset(
                context.assetNoDark(icon),
                colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: context.cvColors().textSecond.s12W400,
          ),
        ],
      ),
    );
  }
}
