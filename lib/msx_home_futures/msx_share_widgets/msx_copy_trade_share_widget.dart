import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';

import '../../main.dart';

/// 跟单相关的分享
Widget copyTradeShareWidget({
  required BuildContext context,
  required bool leverage,
  required MSXFuturesShareType type,

  ///页面展示数据
  required MSXJCFuturesShareModel bean,

  ///历史委托显示的开仓价格
  required String priceText,

  /// 背景图片
  required String bg,
  required bool showLeverage,
  required bool showPNL,
  required bool showPrice,
  required bool showRoi,

  /// 分享的用户信息, 为空则用自己的信息
  /// 用到头像、昵称、vip等级
  MSXUserInfoModel? shareUserInfo,
}) {
  return Container(
      width: 327,
      height: 442,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(16.0)),
        color: Colors.transparent,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: Image.asset(bg, fit: BoxFit.contain),
            ),
          ),
          type == MSXFuturesShareType.leader
              ? _buildLeaderContent(
                  context: context,
                  type: type,
                  bean: bean,
                  showRoi: showRoi,
                  shareUserInfo: shareUserInfo)
              : _buildPositionContent(
                  context: context,
                  type: type,
                  bean: bean,
                  showLeverage: showLeverage,
                  showPrice: showPrice,
                  showPNL: showPNL,
                  priceText: priceText,
                  shareUserInfo: shareUserInfo)
        ],
      ));
}

/// 带单员内容
Widget _buildLeaderContent({
  required BuildContext context,
  required MSXFuturesShareType type,
  required MSXJCFuturesShareModel bean,
  required bool showRoi,
  MSXUserInfoModel? shareUserInfo,
}) {
  /// 未实现盈亏值的颜色
  Color pnlValueColor = bean.floatRealised < Decimal.zero
      ? context.cvColors().negative
      : context.cvColors().positive;
  var userInfo = shareUserInfo ?? MSXUserInfoManager().getUserInfo();
  final roiTitle = context
      .l10n()
      .copytrade_profit_rate_days
      .format([bean.days?.value ?? '30']);
  return Column(
    mainAxisAlignment: MainAxisAlignment.start,
    children: [
      SizedBox(
        height: 340,
        child: RepaintBoundary(
            child: Container(
          width: double.infinity,
          padding: const EdgeInsets.only(left: 24, right: 24, top: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n().home_futures_copy_trade,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                roiTitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.50),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                bean.futuresRoiValue,
                style: TextStyle(
                  color: pnlValueColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  height: 1.14,
                ),
              ),
              const SizedBox(height: 20),
              showRoi
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${context.l10n().futures_total_revenue}(USDT)',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.50),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        Text(
                          bean.value,
                          style: TextStyle(
                            color: pnlValueColor,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            height: 1.14,
                          ),
                        ),
                      ],
                    )
                  : Container(),
            ],
          ),
        )),
      ),
      const Spacer(),
      _buildBottomSection(true, userInfo, bean, context),
    ],
  );
}

/// 仓位内容
Widget _buildPositionContent({
  required BuildContext context,
  required MSXFuturesShareType type,
  required MSXJCFuturesShareModel bean,

  ///历史委托显示的开仓价格
  required String priceText,
  required bool showLeverage,
  required bool showPNL,
  required bool showPrice,
  MSXUserInfoModel? shareUserInfo,
}) {
  /// 未实现盈亏值的颜色
  Color pnlValueColor = bean.floatRealised < Decimal.zero
      ? context.cvColors().negative
      : context.cvColors().positive;
  Color positionSideColor = bean.positionSide == 'LONG'
      ? context.cvColors().positive
      : context.cvColors().negative;
  var userInfo = shareUserInfo ?? MSXUserInfoManager().getUserInfo();
  final leverageStr = showLeverage ? '${bean.leverage}X' : '';
  return Column(
    mainAxisAlignment: MainAxisAlignment.start,
    children: [
      SizedBox(
        height: 340,
        child: RepaintBoundary(
            child: Container(
          width: double.infinity,
          padding: const EdgeInsets.only(left: 24, right: 24, top: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 第一行标题
              Text(
                context.l10n().home_futures_copy_trade,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),
              // 第二行 币对，类型
              Text(
                '${bean.title} ${bean.futureType}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.50),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              // 第三行多空/杠杆类型 倍数
              Text(
                '${bean.positionSideLabel}/${bean.positionTypeLabel} $leverageStr',
                style: TextStyle(
                  color: positionSideColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  height: 1.14,
                ),
              ),
              const SizedBox(height: 20),
              // 第四行收益率
              Text(
                bean.futuresRoiValue,
                style: TextStyle(
                  color: pnlValueColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  height: 1.14,
                ),
              ),
              // 第五行收益额
              showPNL
                  ? Text(
                      '${bean.value} USDT',
                      style: TextStyle(
                        color: pnlValueColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    )
                  : Container(),
              const SizedBox(height: 20),
              // 第六行 开仓价 平仓价
              showPrice
                  ? Row(
                      children: [
                        _buildPriceIncomeSection(
                            type == MSXFuturesShareType.position
                                ? context.l10n().futures_entry_price // 持仓均价
                                : context.l10n().jc_entry_price, // 开仓均价
                            context
                                .cvColors()
                                .white
                                .withValues(alpha: 0.8)
                                .s14W400,
                            type == MSXFuturesShareType.position
                                ? bean.openPrice
                                : priceText,
                            context.cvColors().white.s16W400),
                        const SizedBox(width: 20),
                        if (type == MSXFuturesShareType.position)
                          _buildPriceIncomeSection(
                              bean.titleLabelName,
                              context
                                  .cvColors()
                                  .white
                                  .withValues(alpha: 0.8)
                                  .s14W400,
                              bean.newPriceText,
                              context.cvColors().white.s16W400),
                        if (type == MSXFuturesShareType.history)
                          _buildPriceIncomeSection(
                              context
                                  .l10n()
                                  .futures_closing_average_price, // 平仓均价
                              context
                                  .cvColors()
                                  .white
                                  .withValues(alpha: 0.8)
                                  .s14W400,
                              bean.openPrice,
                              context.cvColors().white.s16W400),
                      ],
                    )
                  : Container(),
            ],
          ),
        )),
      ),
      const Spacer(),
      _buildBottomSection(true, userInfo, bean, context),
    ],
  );
}

/// 构建底部用户相关及二维码等信息
Widget _buildBottomSection(bool showUserInfo, MSXUserInfoModel? userInfo,
    MSXJCFuturesShareModel bean, BuildContext context) {
  return Row(
    children: [
      showUserInfo
          ? SizedBox(
              width: MSXUIConstants.px_44,
              height: MSXUIConstants.px_44,
              child: Stack(
                children: [
                  userInfo?.headImgUrl?.isNullOrBlank ?? true
                      ? SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxHomeUser,
                              noDark: true),
                        )
                      : MSXUserHeadWidget(
                          imageUrl: userInfo?.headImgUrl,
                          size: MSXUIConstants.px_44,
                        ),
                  if (userInfo?.userVipLevel != null)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        constraints:
                            const BoxConstraints(minWidth: 15, minHeight: 15),
                        padding: const EdgeInsets.all(2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.cvColors().bgShareBlack),
                        child: Text("LV.${userInfo?.userVipLevel ?? 0}",
                            style: context
                                .cvColors()
                                .white
                                .s06W700
                                .copyWith(height: 1)),
                      ),
                    )
                ],
              ))
          : Image.asset(
              width: MSXUIConstants.px_44,
              height: MSXUIConstants.px_44,
              context.assetNoDark(ImagesLogoAsset.assetPngMsxUserAppLogo),
            ),
      const SizedBox(width: 12),
      Expanded(
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          showUserInfo
              ? Text(
                  userInfo?.nickName ?? userInfo?.userName ?? "MSX",
                  style: context.cvColors().white.s14W600,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: Global.channelConfigModel?.appName ?? "",
                        style: context.cvColors().white.s14W500,
                      ),
                    ],
                  ),
                ),
          const SizedBox(height: 2),
          Text(
            // 扫码分享提示
            context.l10n().share_scan_tips,
            style: context.cvColors().textInvovationScanDesText.s12W400,
          ),
        ],
      )),
      const SizedBox(width: 8),
      Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(3)),
        ),
        child: QrImageView(
          padding: EdgeInsets.zero,
          data: bean.qrAddress,
          backgroundColor: Colors.white,
        ),
      )
    ],
  ).marginOnly(left: 26, right: 19, bottom: 17);
}

/// 收益率/收益/价格
Widget _buildPriceIncomeSection(
    String kText, TextStyle kStyle, String vText, TextStyle vStyle) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        kText,
        style: kStyle,
      ),
      Text(
        vText,
        style: vStyle,
      )
    ],
  );
}
