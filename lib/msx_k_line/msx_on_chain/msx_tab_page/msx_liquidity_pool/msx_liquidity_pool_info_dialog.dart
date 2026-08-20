import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';


class MSXLiquidityPoolInfoDialog extends StatelessWidget {
  const MSXLiquidityPoolInfoDialog({
    required this.liquidity,
  });

  final MSXLiquidity liquidity;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GetBuilder<MSXOnChainKLineController>(
        id: liquidity.poolAddress! + MSXOnChainKLineController.singlePoolUpdate,
        builder: (c) {
          var ba = liquidity.baseAmount ?? '--';
          var bv = liquidity.baseValueUsd ?? '--';
          var qa = liquidity.quoteAmount ?? '--';
          var qv = liquidity.quoteValueUsd ?? '--';
          var pv = liquidity.poolValueUsd ?? '--';
          if (liquidity.poolAddress == c.ticker?.poolAddress) {
            ba = c.ticker?.baseAmount ?? liquidity.baseAmount ?? '--';
            bv = c.ticker?.baseValueUsd ?? liquidity.baseValueUsd ?? '--';
            qa = c.ticker?.quoteAmount ?? liquidity.quoteAmount ?? '--';
            qv = c.ticker?.quoteValueUsd ?? liquidity.quoteValueUsd ?? '--';
            pv = c.ticker?.poolValueUsd ?? liquidity.poolValueUsd ?? '--';
          }
          ba = ba.onChainQuantityFormat();
          bv = bv.onChainQuantityFormat();
          qa = qa.onChainQuantityFormat();
          qv = qv.onChainQuantityFormat();
          pv = pv.onChainQuantityFormat();
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: kJCScreenUtil.screenHeight * 0.6),
            child: SingleChildScrollView(
              child: Container(
                child: Column(
                  children: [
                    _buildDexInfoWidget(context: context, pv: pv),
                    _buildCoinInfoWidget(
                      context: context,
                      ba: ba,
                      bv: bv,
                      qv: qv,
                      qa: qa,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 池子概览信息
  Widget _buildDexInfoWidget({
    required BuildContext context,
    required String pv,
  }) {
    bool validUrl = liquidity.poolExplorerUrl != null && liquidity.poolExplorerUrl!.isNotEmpty;
    return Container(
      height: 88,
      alignment: Alignment.center,
      child: Row(
        children: [
          Flexible(
            flex: 1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildIconWithUrl(
                  context: context,
                  iconUrl: liquidity.dexLogo,
                  name: liquidity.dexName,
                ),
                SizedBox(width: 8),
                _buildNameAndValue(context: context, pv: pv),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxOnCopy),
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
              height: 24,
              width: 24,
            ),
          ).onTap(() {
            Clipboard.setData(ClipboardData(text: liquidity.poolAddress ?? ''));
            XCMToast.success(context.l10n().copy_success);
          }),
          const SizedBox(width: 20),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxOnShare),
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
              height: 24,
              width: 24,
            ),
          ).onTap(() {
            if (validUrl) {
              launchUrl(
                Uri.parse(liquidity.poolExplorerUrl!),
                mode: LaunchMode.externalApplication,
              );
            }
          }),
        ],
      ),
    );
  }

  /// dex图标
  Widget _buildIconWithUrl({
    required BuildContext context,
    required String? iconUrl,
    required String? name,
  }) {
    return Container(
      height: 28,
      width: 28,
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.all(
          Radius.circular(14),
        ),
      ),
      child: ClipOval(
        child: Image.network(
          iconUrl ?? '',
          width: 28,
          height: 28,
          errorBuilder: (_, __, ___) => Center(
            child: Text(
              (name?.isNotEmpty ?? false)
                  ? name![0]
                  : '',
              style: context.font12().copyWith(
                height: 1,
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().buttonDisabledColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// dex名称 & Pair币对
  Widget _buildNameAndValue({
    required BuildContext context,
    required String pv,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          liquidity.dexName ?? '',
          maxLines: 1,
          style: context.cvColors().textThird.s12W400,
        ),
        Text(
          '\$$pv',
          maxLines: 1,
          style: context.cvColors().textFirst.s14W500,
        ),
      ],
    );
  }

  /// 池子主副币信息
  Widget _buildCoinInfoWidget({
    required BuildContext context,
    required String ba,
    required String bv,
    required String qa,
    required String qv,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n().on_chain_kline_token_label,
                maxLines: 1,
                textAlign: TextAlign.start,
                style: context.cvColors().textThird.s12W400,
              ),
            ),
            Expanded(
              child: Text(
                context.l10n().on_chain_kline_count,
                maxLines: 1,
                textAlign: TextAlign.end,
                style: context.cvColors().textThird.s12W400,
              ),
            ),
          ],
        ),
        _buildCoinWidget(
          context: context,
          symbol: liquidity.baseSymbol,
          iconUrl: liquidity.baseImage,
          amount: ba,
          valueInUsd: bv,
        ),
        _buildCoinWidget(
          context: context,
          symbol: liquidity.quoteSymbol,
          iconUrl: liquidity.quoteImage,
          amount: qa,
          valueInUsd: qv,
        ),
      ],
    );
  }

  /// 池子 主币/副币
  Widget _buildCoinWidget({
    required BuildContext context,
    String? iconUrl,
    String? symbol,
    required String amount,
    required String valueInUsd,
  }) {
    return Container(
      height: 50,
      alignment: Alignment.center,
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildIconWithUrl(context: context, iconUrl: iconUrl, name: symbol),
          const SizedBox(width: 8),
          Text(
            symbol ?? '',
            maxLines: 1,
            style: context.cvColors().textFirst.s14W500,
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                amount,
                maxLines: 1,
                style: context.cvColors().textFirst.s14W500,
              ),
              Text(
                '\$$valueInUsd',
                maxLines: 1,
                style: context.cvColors().textThird.s12W400,
              ),
            ],
          ),
        ],
      ),
    );
  }
}