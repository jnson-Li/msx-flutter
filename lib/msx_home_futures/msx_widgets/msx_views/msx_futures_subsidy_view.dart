import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_trade_banner_widget.dart';

///算力补贴+新的banner页
class MSXFuturesSubisidyView extends StatefulWidget {
  const MSXFuturesSubisidyView(
      {super.key, this.isShowFutureSubsidy = false, this.bannerList, required this.trailingClose,
        required this.onBannerClick});

  /// 是否展示算力补贴页面
  final bool isShowFutureSubsidy;
  final List<MSXHomeBannerModel>? bannerList;
  final VoidCallback trailingClose;
  final BannerClickCallback onBannerClick; // banner点击

  @override
  State<MSXFuturesSubisidyView> createState() =>
      MSXFuturesSubisidyViewState();
}

class MSXFuturesSubisidyViewState extends State<MSXFuturesSubisidyView> {
  /// 是否展示
  bool isShowView = false;
  bool bannerClose = false;

  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    /// 判断是否弹出提示框
    // _localDataStore.getBool(kFuturesShowPowerSubsidy).then((value) {
    //   bool result = value ?? false;
    //   if (!result && widget.isShowFutureSubsidy) {
    //     isShowView = true;
    //   } else {
    //     isShowView = false;
    //   }
    // });

    if (widget.isShowFutureSubsidy) {
      bool result = false;
      try {
        result = MSXMMKVUtil.getBool(kFuturesShowPowerSubsidy) ?? false;
      } catch (e) {
        debugPrint(
          'MSXFuturesSubisidyView getBool($kFuturesShowPowerSubsidy) failed: ${e.runtimeType}',
        );
        result = false;
      }
      isShowView = !result;
    } else {
      isShowView = false;
    }

    final hasBanner = widget.bannerList?.isNotEmpty ?? false;
    if (!isShowView && !hasBanner) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isShowView)
          Container(
            key: const ValueKey<String>('msx_futures_subsidy_banner'),
            margin: const EdgeInsetsDirectional.only(
                start: 16, end: 16, top: 0, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(4),
            ),
            child: InkWell(
              onTap: () {
                /// 算力补贴
                String powerSubsidyUrl = MSXAppInfoManager()
                    .getBaseH5(MSXCommonlH5Url.powerSubsidyUrl);
                pushToWebView(url: powerSubsidyUrl);
              },
              child: Row(
                children: [
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFuturesSubsidyIcon,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                  const SizedBox(
                    width: 6,
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 230),
                    child: Text(
                      '${context.l10n().futures_power_subsidy_invite}${context.l10n().future_subsidy_program}',
                      style: context.cvColors().textFirst.s12W400,
                      strutStyle: const StrutStyle(
                        forceStrutHeight: true,
                      ),
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () {
                      try {
                        MSXMMKVUtil.setBool(kFuturesShowPowerSubsidy, true);
                      } catch (e) {
                        debugPrint(
                          'MSXFuturesSubisidyView setBool($kFuturesShowPowerSubsidy) failed: ${e.runtimeType}',
                        );
                      }
                      setState(() {
                        isShowView = false;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: SvgPicture.asset(
                          context
                              .assetNoDark(MsximageAsset.assetSvgMsxIconsClose),
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst, BlendMode.srcIn)),
                    ),
                  )
                ],
              ),
            ),
          ),
        if (hasBanner)
          MSXTradeBannerWidget(
            items: widget.bannerList ?? [],
            trailingClose: widget.trailingClose,
            onBannerClick: widget.onBannerClick,
          ),
      ],
    );
  }
}
