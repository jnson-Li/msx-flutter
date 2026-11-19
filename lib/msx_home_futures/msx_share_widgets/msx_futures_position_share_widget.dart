import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

/// 合约持仓 / 委托 / 跟单收益海报卡片组件
Widget futuresPositionShareWidget({
  required BuildContext context,
  required bool leverage,
  required MSXFuturesShareType type,

  /// 页面展示数据
  required MSXJCFuturesShareModel bean,

  /// 分享的时间
  required String shareTime,

  /// 历史委托显示的开仓价格
  required String priceText,

  /// 背景图片（保留兼容）
  String bg = '',
  bool showUserInfo = false,
  bool showPNL = true,
  bool showRoi = false,

  /// 分享的用户信息（保留兼容）
  MSXUserInfoModel? shareUserInfo,
}) {
  final isLong = bean.positionSide.toUpperCase() == 'LONG';
  final sideText =
      isLong ? context.l10n().futures_tag_l : context.l10n().futures_tag_s;
  final sideColor =
      isLong ? context.cvColors().positive : context.cvColors().negative;
  final futureType = bean.futureType.isNotEmpty
      ? bean.futureType
      : context.l10n().futures_perpetual;
  final leverageText = bean.leverage > 0 ? '${bean.leverage}x' : '';
  final symbolText = bean.title.trim().isNotEmpty
      ? bean.title.trim()
      : (bean.symbol.trim().isNotEmpty ? bean.symbol.trim() : '--');

  final quoteCoin = bean.buySymble.isNotEmpty ? bean.buySymble : 'USDT';

  // 盈亏与收益率可同时展示：同时勾选时盈亏为大字主值、收益率在其下方；
  // 只勾选一项时该项为大字主值。调用方保证至少勾选一项，均未勾选时按盈亏兜底。
  final pnlColor = bean.floatRealised >= Decimal.zero
      ? context.cvColors().positive
      : context.cvColors().negative;
  final roiColor = bean.rawRoi >= Decimal.zero
      ? context.cvColors().positive
      : context.cvColors().negative;
  final pnlText = bean.value.isNotEmpty ? bean.value : '--';
  final roiText = bean.futuresRoiValue.isNotEmpty ? bean.futuresRoiValue : '--';
  final mainIsRoi = showRoi && !showPNL;
  final showSubRoi = showRoi && showPNL;
  // 盈亏 / 收益率标题随分享类型区分（与改版前一致）：
  // - leader：近 N 天收益率（days 为 all 时为总收益率），收益额为「总收益」；
  // - multiple：总收益率；history：收益额为「总收益」；其余沿用「盈亏 / 收益率」。
  final l10n = context.l10n();
  final String roiLabel;
  if (type == MSXFuturesShareType.leader) {
    roiLabel = bean.days?.value == 'all'
        ? l10n.futures_total_yield
        : l10n.copytrade_profit_rate_days.format([bean.days?.value ?? '30']);
  } else if (type == MSXFuturesShareType.multiple) {
    roiLabel = l10n.total_roi;
  } else {
    roiLabel = l10n.futures_roi;
  }
  final pnlLabel = (type == MSXFuturesShareType.leader ||
          type == MSXFuturesShareType.history)
      ? l10n.futures_total_revenue
      : l10n.futures_profit_loss;
  final valueLabel = showSubRoi
      ? '$pnlLabel/$roiLabel ($quoteCoin)'
      : (mainIsRoi ? roiLabel : '$pnlLabel ($quoteCoin)');

  final qrData = bean.qrAddress.isNotEmpty
      ? bean.qrAddress
      : (bean.inviteCodeImage.isNotEmpty
          ? bean.inviteCodeImage
          : MSXInvitationUtils.getInvitationUrl(bean.inviteCode));

  const labelStyle = TextStyle(
    color: Color(0xFF87909F),
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );
  const priceStyle = TextStyle(
    color: Colors.white,
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );
  // 价格区按分享类型区分（与改版前一致）：
  // - position：持仓均价 = bean.openPrice，第二项为最新价 / 标记价（titleLabelName + newPriceText）；
  // - history：开仓价 = priceText（历史委托的开仓价），第二项为平均平仓价，
  //   历史数据中 bean.openPrice 承载的是平仓均价，不能当作开仓价；
  // - multiple：仅展示平仓持仓数 positions_num；leader：不展示价格区。
  final priceRows = <_PriceRow>[];
  switch (type) {
    case MSXFuturesShareType.position:
      priceRows.add(_PriceRow(
        label: '${l10n.openPrice} ($quoteCoin)',
        value: bean.openPrice.isNotEmpty
            ? bean.openPrice
            : (priceText.isNotEmpty ? priceText : '--'),
      ));
      final latestLabel = bean.titleLabelName.isNotEmpty
          ? bean.titleLabelName
          : l10n.jc_last_price;
      priceRows.add(_PriceRow(
        label: '$latestLabel ($quoteCoin)',
        value: bean.newPriceText.isNotEmpty ? bean.newPriceText : '--',
      ));
      break;
    case MSXFuturesShareType.history:
      priceRows.add(_PriceRow(
        label: '${l10n.jc_entry_price} ($quoteCoin)',
        value: priceText.isNotEmpty ? priceText : '--',
      ));
      priceRows.add(_PriceRow(
        label: '${l10n.futures_closing_average_price} ($quoteCoin)',
        value: bean.openPrice.isNotEmpty ? bean.openPrice : '--',
      ));
      break;
    case MSXFuturesShareType.multiple:
      priceRows.add(_PriceRow(
        label: l10n.positions_num,
        value: bean.positions.toString(),
      ));
      break;
    case MSXFuturesShareType.leader:
      break;
  }

  return Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(_kPosterRadius),
      color: Colors.white,
      border: Border.all(color: const Color(0xFFEDEFF2)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 上半部分：黑色海报区。K 线插图贴右下角铺底，数据列叠在其上，
        // 主值较长时允许与插图左侧轻微重叠，与设计稿一致。
        ColoredBox(
          color: Colors.black,
          child: Stack(
            children: [
              Positioned(
                right: 8,
                bottom: 0,
                child: Image.asset(
                  context.asset(MsximageAsset.assetPngMsxShareKlineIcon),
                  width: 190,
                  height: 232,
                  fit: BoxFit.contain,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. MSX 白色 Logo
                    SvgPicture.asset(
                      ImagesLogoAsset.assetSvgMsxUserAppLogoNameDark,
                      height: 22,
                    ),
                    const SizedBox(height: 28),
                    // 2. 标的名称 + 属性标签（永续 | 多 | 20x），标签以细竖线分隔；
                    // leader 展示跟单标题，multiple 为多仓位汇总，没有单一币对，不展示该行
                    if (type == MSXFuturesShareType.leader)
                      Text(
                        l10n.home_futures_copy_trade,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      )
                    else if (type != MSXFuturesShareType.multiple)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 长币对名省略，保证属性标签完整展示
                          Flexible(
                            child: Text(
                              symbolText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(futureType, style: labelStyle),
                          _tagDivider(),
                          Text(
                            sideText,
                            style: labelStyle.copyWith(
                              color: sideColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (leverageText.isNotEmpty) ...[
                            _tagDivider(),
                            Text(leverageText, style: labelStyle),
                          ],
                        ],
                      ),
                    // multiple 没有标的行，Logo 后的间距已足够，不再叠加
                    if (type != MSXFuturesShareType.multiple)
                      const SizedBox(height: 28),
                    // 3. 盈亏 (USDT) / 收益率 / 盈亏/收益率 (USDT) 标签
                    Text(valueLabel, style: labelStyle),
                    const SizedBox(height: 4),
                    // 大字主值
                    Text(
                      mainIsRoi ? roiText : pnlText,
                      style: TextStyle(
                        color: mainIsRoi ? roiColor : pnlColor,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    // 同时勾选时，收益率作为副值展示在盈亏下方
                    if (showSubRoi) ...[
                      const SizedBox(height: 2),
                      Text(
                        roiText,
                        style: TextStyle(
                          color: roiColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    // 4. 价格区：按分享类型展示开仓/最新价、开仓/平均平仓价或持仓数
                    for (final row in priceRows) ...[
                      const SizedBox(height: 20),
                      Text(row.label, style: labelStyle),
                      const SizedBox(height: 4),
                      Text(row.value, style: priceStyle),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // 下半部分：白底邀请码及二维码（复用 MSXSharePosterBottomWidget）
        MSXSharePosterBottomWidget(
          inviteCode: bean.inviteCode,
          qrData: qrData,
          // 第二行使用组件默认的扫码提示文案，不做高亮
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(_kPosterRadius),
            bottomRight: Radius.circular(_kPosterRadius),
          ),
        ),
      ],
    ),
  );
}

/// 海报卡片圆角
const double _kPosterRadius = 12;

/// 标的属性标签之间的细竖线分隔
Widget _tagDivider() {
  return Container(
    width: 1,
    height: 10,
    margin: const EdgeInsets.symmetric(horizontal: 6),
    color: const Color(0xFF4A4F57),
  );
}

/// 价格区的一行：标题 + 数值
class _PriceRow {
  final String label;
  final String value;

  const _PriceRow({required this.label, required this.value});
}
