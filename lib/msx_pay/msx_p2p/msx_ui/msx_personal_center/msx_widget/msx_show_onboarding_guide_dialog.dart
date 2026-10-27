import 'package:carousel_slider/carousel_slider.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_onboarding_guide_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';

void showOnboardingGuide(BuildContext context, MSXP2pSide side) {
  showModalBottomSheet(
      context: context,
      isDismissible: true,
      isScrollControlled: true,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXOnboardingGuidePage(side);
      });
}

/// 新手引导弹框
class MSXOnboardingGuidePage extends ConsumerStatefulWidget {
  final MSXP2pSide sideType;

  const MSXOnboardingGuidePage(this.sideType, {Key? key}) : super(key: key);

  @override
  ConsumerState<MSXOnboardingGuidePage> createState() =>
      MSX_OnboardingGuidePageState();
}

class MSX_OnboardingGuidePageState extends ConsumerState<MSXOnboardingGuidePage> {
  List<MSXOnboardingGuideModel> listModel = [];
  final CarouselSliderController _controller = CarouselSliderController();
  int currentPage = 0;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    List<MSXOnboardingGuideModel> listData = [];
    MSXOnboardingGuideModel modelOne = MSXOnboardingGuideModel(
        assetsUrl: MsximageAsset.assetSvgMsxP2pOtcNewbieBuy0,
        content: context.l10n().otc_guide_welcome_desc);
    listData.add(modelOne);
    if (widget.sideType == MSXP2pSide.buy) {
      MSXOnboardingGuideModel modelTwo = MSXOnboardingGuideModel(
          assetsUrl: MsximageAsset.assetSvgMsxP2pOtcNewbieBuy1,
          title: context.l10n().otc_guide_sell_step_one_title,
          content: context.l10n().otc_guide_buy_step_one_desc);
      MSXOnboardingGuideModel modelThree = MSXOnboardingGuideModel(
          assetsUrl: MsximageAsset.assetSvgMsxP2pOtcNewbieBuy2,
          title: context.l10n().otc_guide_buy_step_two_title,
          content: context.l10n().otc_guide_buy_step_two_desc);
      MSXOnboardingGuideModel modelFour = MSXOnboardingGuideModel(
          assetsUrl: MsximageAsset.assetSvgMsxP2pOtcNewbieBuy3,
          title: context.l10n().otc_guide_buy_step_third_title,
          content: context.l10n().otc_guide_buy_step_third_desc);
      listData.add(modelTwo);
      listData.add(modelThree);
      listData.add(modelFour);
    } else {
      MSXOnboardingGuideModel modelTwo = MSXOnboardingGuideModel(
          assetsUrl: MsximageAsset.assetSvgMsxP2pOtcNewbieBuy1,
          title: context.l10n().otc_guide_sell_step_one_title,
          content: context.l10n().otc_guide_sell_step_one_desc);
      MSXOnboardingGuideModel modelThree = MSXOnboardingGuideModel(
          assetsUrl: MsximageAsset.assetSvgMsxP2pOtcNewbieBuy2,
          title: context.l10n().otc_guide_sell_step_two_title,
          content: context.l10n().otc_guide_sell_step_two_desc);
      MSXOnboardingGuideModel modelFour = MSXOnboardingGuideModel(
          assetsUrl: MsximageAsset.assetSvgMsxP2pOtcNewbieBuy3,
          title: context.l10n().otc_guide_sell_step_third_title,
          content: context.l10n().otc_guide_sell_step_third_desc);
      listData.add(modelTwo);
      listData.add(modelThree);
      listData.add(modelFour);
    }
    setState(() {
      listModel = listData;
    });
    Widget _indicatorTabs(int index) {
      final color = currentPage == index
          ? context.cvColors().textFirst
          : context.cvColors().divideSecondLine;
      return Expanded(
        child: Container(
          height: 4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(100),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                margin: const EdgeInsetsDirectional.only(top: 6, bottom: 20),
                width: 31,
                height: 3,
                decoration: BoxDecoration(
                  color: context.cvColors().divideSecondLine,
                  borderRadius: BorderRadius.circular(100),
                ),
              )
            ],
          ),
          Row(
            children: [
              _indicatorTabs(0),
              const SizedBox(width: MSXUIConstants.px_16),
              _indicatorTabs(1),
              const SizedBox(width: MSXUIConstants.px_16),
              _indicatorTabs(2),
              const SizedBox(width: MSXUIConstants.px_16),
              _indicatorTabs(3),
            ],
          ),
          // Row(
          //   children: [
          //     Expanded(
          //         child: Text(
          //       currentPage == 0
          //           ? context.l10n().otc_guide_welcom_title
          //           : widget.sideType == MSXP2pSide.buy
          //               ? context.l10n().otc_guide_buy_title
          //               : context.l10n().otc_guide_sell_title,
          //       style: context
          //           .h10()
          //           .copyWith(color: context.cvColors().textFirst),
          //     )),
          //     InkWell(
          //       onTap: () {
          //         Navigator.of(context).pop();
          //       },
          //       child: Image.asset(
          //           width: 20,
          //           height: 20,
          //           context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
          //     )
          //   ],
          // ),
          CarouselSlider(
            items: _carouselWidgets(context, listModel),
            carouselController: _controller,
            options: CarouselOptions(
              height: 380,
              viewportFraction: 1,
              enableInfiniteScroll: false,
              autoPlay: false,
              onPageChanged: (index, reason) {
                setState(() {
                  currentPage = index;
                });
              },
              scrollDirection: Axis.horizontal,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () {
                  if (currentPage != 0) {
                    _controller.previousPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.linear,
                    );
                  } else {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }
                  }
                },
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    currentPage == 0
                        ? context.l10n().skip
                        : context.l10n().p2p_previous_step,
                    style: context.h2().copyWith(
                        fontSize: 15, color: context.cvColors().textFirst),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: InkWell(
                  onTap: () {
                    if (currentPage != 3) {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.linear,
                      );
                    } else {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    }
                  },
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgInversePrimary,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      currentPage == 0
                          ? context.l10n().widget_view_course
                          : (currentPage == 3
                              ? context.l10n().p2p_operating_transaction
                              : context.l10n().copytrade_next_step),
                      style: context.cvColors().textInverseMain.s16W400,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 20,
          )
        ],
      ),
    );
  }
}

List<Widget> _carouselWidgets(
    BuildContext context, List<MSXOnboardingGuideModel> items) {
  return items.mapIndexed((index, element) {
    return Column(
      children: [
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          height: 176,
          // color: context.cvColors().divideSecondLine,
          child: SvgPicture.asset(
            context.asset(element.assetsUrl ?? ""),
            width: double.infinity,
            fit: BoxFit.fill,
            height: 130,
          ),
        ),
        const SizedBox(height: 20),
        if (element.title.isNotNullOrBlank)
          Align(
              alignment: Alignment.centerLeft,
              child: Text(element.title ?? "",
                   style: context.cvColors().textFirst.s16W600),),
        if (element.title.isNotNullOrBlank) const SizedBox(height: 15),
        Align(
            alignment: Alignment.topLeft,
            child: Text(element.content ?? "",
                style: context.cvColors().textSecond.s14W400)),
      ],
    );
  }).toList();
}
