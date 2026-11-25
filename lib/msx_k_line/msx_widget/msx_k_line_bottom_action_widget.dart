import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:flutter_svg/svg.dart';

class MSXKLineBottomActionWidget extends StatelessWidget {
  const MSXKLineBottomActionWidget({
    super.key,
    required this.marketType,
    required this.symbol,
    this.isLever = false,
    this.isSpot = false,
    this.onBuy,
    this.onSell,
    this.onMargin,
    this.onSpot,
    this.onEarlyWarning,
    this.isEnableWarning = true,
    this.tradeHalted = false,
  });

  final MSXKlineMarketType marketType;
  final String symbol;

  /// 是否支持杠杆
  final bool isLever;

  /// 是否支持现货
  final bool isSpot;

  /// 是否支持预警
  final bool isEnableWarning;

  /// 标的停牌（行情 `ss=HALTED`）：交易按钮置灰、文案改为「暂停交易」且禁用点击。
  /// 由调用方根据行情判断，组件只负责展示。
  final bool tradeHalted;

  final VoidCallback? onBuy;
  final VoidCallback? onSell;
  final VoidCallback? onMargin;
  final VoidCallback? onSpot;
  final VoidCallback? onEarlyWarning;

  /// 底部按钮组尺寸，对应设计系统 Size40：按钮高 40、图标 16、圆角取最大值
  static const _actionSize = MSXGeneralButtonSize.s40;

  /// 除当前市场以外可跳转的市场入口，收敛市场类型与入参的组合判断
  bool get _isEnableLever => marketType == MSXKlineMarketType.spot && isLever;

  bool get _isEnableSpot => marketType == MSXKlineMarketType.margin && isSpot;

  /// 现货、RWA 现货及两类合约暂时下线预警入口，杠杆等其他入口保持原规则。
  bool get _showEarlyWarning =>
      isEnableWarning &&
      marketType != MSXKlineMarketType.spot &&
      marketType != MSXKlineMarketType.stock &&
      marketType != MSXKlineMarketType.rwaFutures &&
      !marketType.isFutures;

  @override
  Widget build(BuildContext context) {
    // 底部交易按钮占满可用宽度；存在侧边入口时保留 12 间距，四周留白 16。
    // 预警暂时下线的市场不生成侧边按钮及其间距，交易按钮自动铺满。
    final leadingActions = <Widget>[
      if (_showEarlyWarning)
        _iconAction(
          label: context.l10n().early_warning_tab_title,
          icon: const MSXGeneralButtonIcon(
              ImagesIconAsset.assetSvgNotificationSimple),
          onTap: onEarlyWarning,
        ),
      if (_isEnableLever)
        _iconAction(
          label: context.l10n().flutter_margin,
          icon: _marketLogo(context, MsximageAsset.assetSvgMsxKLeverLogo),
          onTap: onMargin,
        ),
      if (_isEnableSpot)
        _iconAction(
          label: context.l10n().flutter_spot,
          icon: _marketLogo(context, MsximageAsset.assetSvgMsxKSpotLogo),
          onTap: onSpot,
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        boxShadow: [
          BoxShadow(
            color: context.cvColors().blackShadow,
            offset: const Offset(0, -5),
            blurRadius: 20,
          )
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(MSXUIConstants.px_16),
            child: Row(
              children: [
                for (final action in leadingActions) ...[
                  action,
                  const SizedBox(width: MSXUIConstants.spacing12),
                ],
                Expanded(
                  // 交易按钮：停牌时使用设计系统禁用态，并且不再响应点击
                  child: MSXGeneralButton(
                    label: tradeHalted
                        ? context.l10n().pause_trade
                        : context.l10n().home_trade,
                    size: _actionSize,
                    expanded: true,
                    enabled: !tradeHalted,
                    onTap: tradeHalted ? null : onBuy,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom)
        ],
      ),
    );
  }

  /// 圆形图标按钮：设计稿无文案，改用 Semantics 保留无障碍朗读
  Widget _iconAction({
    required String label,
    required Widget icon,
    VoidCallback? onTap,
  }) {
    return Semantics(
      label: label,
      button: true,
      child: MSXGeneralButton(
        style: MSXGeneralButtonStyle.secondary,
        size: _actionSize,
        onlyIcon: true,
        icon: icon,
        onTap: onTap,
      ),
    );
  }

  /// 市场入口 logo 不使用 currentColor，需要显式染色跟随按钮前景色
  Widget _marketLogo(BuildContext context, String asset) {
    return SvgPicture.asset(
      context.asset(asset),
      width: _actionSize.iconSize,
      height: _actionSize.iconSize,
      colorFilter:
          ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
    );
  }
}
