import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/msx_liquidity_pool/msx_liquidity_pool_info_dialog.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';

/// 流动性池UI
class MSXLiquidityPoolWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    MSXOnChainKLineController controller = Get.find<MSXOnChainKLineController>();

    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Obx(() {
          MSXOnChainTokenDetailModel? detail = controller.tokenDetail.value;
          return Column(
            children: detail?.tokenLiquidities?.where((e) {
              bool isBMKValue = double.tryParse(e.poolValueUsd ?? '0') == null;
              bool isNotNull = e.poolValueUsd != null;
              bool isNotZero = !isBMKValue && isNotNull && double.parse(e.poolValueUsd!) > 0.01;
              return isBMKValue || isNotZero;
            }).map((e) {
              return _buildPoolItem(
                context: context,
                liquidity: e,
              );
            }).toList() ?? [],
          );
        }),
      ),
    );
  }

  /// 池子行布局
  Widget _buildPoolItem({
    required BuildContext context,
    required MSXLiquidity liquidity,
  }) {
    if (liquidity.poolAddress.isNullOrEmpty) {
      return const SizedBox.shrink();
    }
    return GetBuilder<MSXOnChainKLineController>(
      id: liquidity.poolAddress! + MSXOnChainKLineController.singlePoolUpdate,
      builder: (c) {
        var pv = liquidity.poolValueUsd ?? '--';
        if (liquidity.poolAddress == c.ticker?.poolAddress) {
          pv = c.ticker?.poolValueUsd ?? liquidity.poolValueUsd ?? '--';
        }
        pv = pv.onChainQuantityFormat();
        return Container(
          height: 56,
          alignment: Alignment.centerLeft,
          margin: EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Flexible(
                flex: 1,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildIcon(context: context, liquidity: liquidity),
                    SizedBox(width: 8),
                    _buildNameAndPair(context: context, liquidity: liquidity),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: Text(
                  '\$$pv',
                  style: context.cvColors().textFirst.s14W500,
                  textAlign: TextAlign.end,
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxOnAccessArrow),
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textThird,
                    BlendMode.srcIn,
                  ),
                  height: 16,
                  width: 16,
                ),
              ),
            ],
          ),
        ).onTap(() {
          MSXOnChainTracker.trackButtonClick(
            'OnChain流动性池子点击',
            screenName: 'K线页面',
            extraData: {
              'dexName': liquidity.dexName,
              'poolAddress': liquidity.poolAddress
            },
          );
          showJCModalBottomSheet2(
            context,
            title: context.l10n().on_chain_liquidity_pool_info_title,
            titleOnLeft: true,
            isShowCloseBtn: false,
            contentWidget: MSXLiquidityPoolInfoDialog(liquidity: liquidity),
          );
          MSXOnChainTracker.trackPageView('OnChain流动性池子详情弹窗', isDialog: true);
        });
      },
    );
  }

  /// dex图标
  Widget _buildIcon({
    required BuildContext context,
    required MSXLiquidity liquidity,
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
        child: _image1(context: context, liquidity: liquidity),
      ),
    );
  }

  /// dex名称 & Pair币对
  Widget _buildNameAndPair({
    required BuildContext context,
    required MSXLiquidity liquidity,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          liquidity.dexName ?? '',
          style: context.cvColors().textFirst.s12W500,
        ),
        Text(
          '${liquidity.baseSymbol} | ${liquidity.quoteSymbol}',
          maxLines: 1,
          style: context.cvColors().textThird.s12W400,
        ),
      ],
    );
  }
}


Widget _image1({
  required BuildContext context,
  required MSXLiquidity liquidity,
}) {
  return Image.network(
    liquidity.dexLogo ?? '',
    width: 28,
    height: 28,
    errorBuilder: (_, __, ___) => Center(
      child: Text(
        (liquidity.dexName?.isNotEmpty ?? false)
            ? liquidity.dexName![0]
            : '',
        style: context.font12().copyWith(
              height: 1,
              fontWeight: MSXFontWeightXT.regular,
              color: context.cvColors().buttonDisabledColor,
            ),
      ),
    ),
  );
}



Widget _image2({
  required BuildContext context,
  required MSXLiquidity liquidity,
}) {
  return Image.network(
    'https://chocolate-select-snake-472.mypinata.cloud/ipfs/bafkreidm2korxffdq4x6duca4fwqdxmxwharilk6ypd4mhzfpqgym67cwe',
    width: 28,
    height: 28,
    errorBuilder: (_, __, ___) {
      return SvgPicture.network(
        'https://chocolate-select-snake-472.mypinata.cloud/ipfs/bafkreidm2korxffdq4x6duca4fwqdxmxwharilk6ypd4mhzfpqgym67cwe',
        width: 28,
        height: 28,
        errorBuilder: (_, __, ___) {
          return Center(
            child: Text(
              (liquidity.dexName?.isNotEmpty ?? false)
                  ? liquidity.dexName![0]
                  : '',
              style: context.font12().copyWith(
                height: 1,
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().buttonDisabledColor,
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _image3({
  required BuildContext context,
  required MSXLiquidity liquidity,
}) {
  return MSXColorFixedSvg(
    url: 'https://chocolate-select-snake-472.mypinata.cloud/ipfs/bafkreidm2korxffdq4x6duca4fwqdxmxwharilk6ypd4mhzfpqgym67cwe',
  );
}


class MSXColorFixedSvg extends StatelessWidget {
  final String url;
  final Map<String, Color> colorMapping;

  const MSXColorFixedSvg({
    super.key,
    required this.url,
    this.colorMapping = const {},
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _loadAndFixSvg(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return SvgPicture.string(
            snapshot.data!,
            width: 28,
            height: 28,
          );
        } else if (snapshot.hasError) {
          return const Icon(Icons.error);
        } else {
          return const CircularProgressIndicator();
        }
      },
    );
  }

  Future<String> _loadAndFixSvg() async {
    final dio = Dio();
    final response = await dio.get(
      url,
      options: Options(responseType: ResponseType.plain),
    );

    String svgContent = response.data.toString();

    // 应用颜色映射
    colorMapping.forEach((colorValue, newColor) {
      svgContent = svgContent.replaceAll(
        'fill="$colorValue"',
        'fill="${_colorToHex(newColor)}"',
      );
    });

    return svgContent;
  }

  String _colorToHex(Color color) {
    return '#${color.value.toRadixString(16).padLeft(8, '0').toUpperCase().substring(2)}';
  }
}