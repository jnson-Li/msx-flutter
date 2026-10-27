import 'package:auto_size_text/auto_size_text.dart';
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

/// 合约持仓cell的分享
Widget futuresPositionShareWidget({
  required BuildContext context,
  required bool leverage,
  required MSXFuturesShareType type,

  ///页面展示数据
  required MSXJCFuturesShareModel bean,

  ///分享的时间
  required String shareTime,

  ///历史委托显示的开仓价格
  required String priceText,

  /// 背景图片
  required String bg,
  required bool showUserInfo,
  required bool showPNL,

  /// 分享的用户信息, 为空则用自己的信息
  /// 用到头像、昵称、vip等级
  MSXUserInfoModel? shareUserInfo,
}) {
  return Container(
      width: kJCScreenUtil.screenWidth - 24,
      height: 450,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(16.0)),
        gradient: RadialGradient(
          center: Alignment(0.9, 0.7), // 渐变的中心点位置
          radius: 1.5, // 渐变的半径
          colors: [
            Color(0xFF000000), // 起始颜色 #000 (黑色)
            Color(0xFF202020), // 结束颜色 #202020 (灰色)
          ],
          stops: [0.0, 1.0], // 渐变的起始和结束位置
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            // 将图片定位到右边
            bottom: 0,
            // 将图片定位到底部
            left: 70,
            top: 110,
            child: RepaintBoundary(
              child: Image.asset(
                bg,
                width: kJCScreenUtil.screenWidth - 50,
                fit: BoxFit.contain,
              ),
            ),
          ),
          _buildContent(
              context: context,
              type: type,
              bean: bean,
              shareTime: shareTime,
              priceText: priceText,
              showUserInfo: showUserInfo,
              showPNL: showPNL,
              shareUserInfo: shareUserInfo)
        ],
      ));
}

Widget _buildContent({
  required BuildContext context,
  required MSXFuturesShareType type,
  required MSXJCFuturesShareModel bean,

  ///分享的时间
  required String shareTime,

  ///历史委托显示的开仓价格
  required String priceText,
  required bool showUserInfo,
  required bool showPNL,
  MSXUserInfoModel? shareUserInfo,
}) {
  /// 未实现盈亏值的颜色
  Color pnlValueColor = bean.floatRealised < 0
      ? context.cvColors().negative
      : context.cvColors().positive;
  var userInfo = shareUserInfo ?? MSXUserInfoManager().getUserInfo();

  // 收益率标题
  String rateTitle = '';
  if (type == MSXFuturesShareType.leader) {
    // 近xx天收益率
    rateTitle = bean.days?.value == 'all'
        ? context.l10n().futures_total_yield
        : context
            .l10n()
            .copytrade_profit_rate_days
            .format([bean.days?.value ?? '30']);
  } else if (type != MSXFuturesShareType.multiple) {
    rateTitle = context.l10n().futures_roi;
  } else {
    rateTitle = context.l10n().total_roi;
  }

  // 总收益标题
  String pnlTitle = '';
  if (type == MSXFuturesShareType.leader) {
    pnlTitle = "${context.l10n().futures_total_revenue} (${bean.buySymble})";
  } else {
    pnlTitle =
        "${type != MSXFuturesShareType.history ? context.l10n().futures_pnl : context.l10n().futures_total_revenue} (${bean.buySymble})";
  }

  return Column(
    mainAxisAlignment: MainAxisAlignment.start,
    children: [
      SizedBox(
        height: 351,
        child: RepaintBoundary(
            // 为内容区域添加 RepaintBoundary
            child: Container(
          width: double.infinity,
          padding: const EdgeInsets.only(left: 24, right: 24, top: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 第一行 时间
              Row(
                children: [
                  Expanded(
                    child: Text(
                      /// 2023/05/10 16:25:18
                      shareTime,
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ),
                  Image.asset(
                    width: MSXUIConstants.px_32,
                    height: MSXUIConstants.px_32,
                    context.assetNoDark(MsximageAsset.assetPngMsxUserAppLogo),
                  ),
                ],
              ),
              if (type != MSXFuturesShareType.multiple) const SizedBox(height: 5),
              // 第二行 币对，类型，多空，杠杆倍率
              if (type != MSXFuturesShareType.multiple &&
                  type != MSXFuturesShareType.leader)
                _buildSymbolRow(bean, context.cvColors().white),
              if (type == MSXFuturesShareType.leader) _buildLeaderRow(context),
              const SizedBox(height: 25),
              // 第三行 收益率
              _buildPriceIncomeSection(
                  rateTitle,
                  context.cvColors().white.withValues(alpha: 0.5).s14W400,
                  bean.futuresRoiValue,
                  type != MSXFuturesShareType.multiple
                      ? pnlValueColor.s28W600
                      : pnlValueColor.s36W600),
              const SizedBox(height: 20),
              // 第四行 收益
              showPNL
                  ? _buildPriceIncomeSection(
                      pnlTitle,
                      context.cvColors().white.withValues(alpha: 0.5).s14W400,
                      bean.value,
                      type != MSXFuturesShareType.multiple
                          ? pnlValueColor.s28W600
                          : pnlValueColor.s36W600)
                  : const SizedBox(height: 56),
              const SizedBox(height: 25),
              // 第五行 开仓价 平仓价
              if (type == MSXFuturesShareType.leader)
                Container()
              else
                type != MSXFuturesShareType.multiple
                    ? Row(
                        children: [
                          _buildPriceIncomeSection(
                              type == MSXFuturesShareType.position
                                  ? context.l10n().futures_entry_price
                                  : context.l10n().jc_entry_price,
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
                          if (type == MSXFuturesShareType.position ||
                              type == MSXFuturesShareType.history)
                            _buildPriceIncomeSection(
                                type == MSXFuturesShareType.position
                                    ? bean.titleLabelName
                                    : context
                                        .l10n()
                                        .futures_closing_average_price,
                                context
                                    .cvColors()
                                    .white
                                    .withValues(alpha: 0.8)
                                    .s14W400,
                                type == MSXFuturesShareType.position
                                    ? bean.newPriceText
                                    : bean.openPrice,
                                context.cvColors().white.s16W400),
                        ],
                      )
                    : _buildPriceIncomeSection(
                        context.l10n().positions_num,
                        context.cvColors().white.withValues(alpha: 0.5).s14W400,
                        bean.positions.toString(),
                        context.cvColors().white.s28W600),
            ],
          ),
        )),
      ),
      const Spacer(),
      _buildBottomSection(showUserInfo, userInfo, bean, context),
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
              context.assetNoDark(MsximageAsset.assetPngMsxUserAppLogo),
            ),
      const SizedBox(width: 12),
      Expanded(
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          showUserInfo
              ? Text(
                  userInfo?.nickName ?? userInfo?.userName ??  (Global.channelConfigModel?.appName ?? ""),
                  style: context.cvColors().white.s14W600,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:  Global.channelConfigModel?.appName ?? "",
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

/// 合约跟单标题
Widget _buildLeaderRow(BuildContext context) {
  return Text(
    context.l10n().home_futures_copy_trade,
    style: context.cvColors().white.s28W600,
  );
}

/// 构建币对 永续/交割，多空，杠杆倍率 显示行
Widget _buildSymbolRow(MSXJCFuturesShareModel bean, Color color) {
  return Row(
    children: [
      // 币对
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 150),
        child: AutoSizeText(
          /// BTCUSDT
          bean.title.trim(),
          maxLines: 1,
          minFontSize: 16,
          // "1000PEPEUSDT",
          style: color.s28W600,
        ),
      ),
      // 永续/交割，多空，杠杆倍率
      Expanded(child: AutoSizeText(
        "${bean.typeSideLeverageLabel.trim()}",
        style: color.s16W500,
        maxLines: 1,
        minFontSize: 10,
      ))
    ],
  );
}
