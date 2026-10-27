import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXTokenInformationWidget extends StatefulWidget {
  const MSXTokenInformationWidget({super.key});

  @override
  State<MSXTokenInformationWidget> createState() => MSX_TokenInformationWidgetState();
}

class MSX_TokenInformationWidgetState extends State<MSXTokenInformationWidget>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  late TabController _tabController;

  late MSXOnChainKLineController controller;

  @override
  void initState() {
    controller = Get.find<MSXOnChainKLineController>();
    _tabController = TabController(length: 2, vsync: this);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        MSXOnChainTokenDetailModel? detail = controller.tokenDetail.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabBar(
              dividerHeight: 0,
              tabAlignment: TabAlignment.start,
              controller: _tabController,
              padding: EdgeInsets.zero,
              isScrollable: true,
              indicatorColor: Colors.transparent,
              labelPadding: const EdgeInsets.only(right: 12),
              tabs: [
                buildTab(0, context.l10n().on_chain_kline_base_info),
                buildTab(1, context.l10n().on_chain_kline_coin_check),
              ],
              onTap: (value) {
                setState(() {});
              },
            ),
            const SizedBox(
              height: 16,
            ),
            IndexedStack(
              index: _tabController.index,
              children: [
                buildBaseInformation(detail),
                buildCheckInformation(detail),
              ],
            )
          ],
        );
      }),
    );
  }

  Widget buildBaseInformation(MSXOnChainTokenDetailModel? detail) {
    String timeString = '--';
    if (detail?.createTs != null) {
      timeString = formatTime(detail!.createTs! * 1000);
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          buildLeftRightContent(context.l10n().on_chain_kline_create_time,
              right: timeString),
          buildLeftRightContent(context.l10n().on_chain_kline_chain_title,
              right: detail?.chain ?? '--'),
          buildLeftRightContent(
            context.l10n().on_chain_kline_contract_address,
            rightWidget: Row(
              children: [
                Text(
                  detail?.contractAddress?.omitAddress() ?? '',
                  style: context.font13().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: MSXFontWeightXT.w500),
                ),
                const SizedBox(
                  width: 4,
                ),
                Visibility(
                  visible: detail?.contractAddress != null,
                  child: InkWell(
                    onTap: () {
                      Clipboard.setData(
                          ClipboardData(text: detail?.contractAddress ?? ''));
                      XCMToast.success(context.l10n().copy_success);
                    },
                    child: SvgPicture.asset(
                        width: 12,
                        height: 12,
                        // colorFilter: ColorFilter.mode(
                        //     context.cvColors().textFirst, BlendMode.srcATop),
                        context
                            .assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletCopy)),
                  ),
                )
              ],
            ),
          ),
          buildLeftRightContent(
            '',
            rightWidget: InkWell(
              onTap: () async {
                if (detail?.browserUrl?.isNotEmpty ?? false) {
                  await launchUrl(
                    Uri.parse(detail!.browserUrl!),
                    mode: LaunchMode.externalApplication,
                  );
                }
              },
              child: Row(
                children: [
                  Text(
                    context.l10n().on_chain_kline_browser,
                    style: context.font13().copyWith(
                        color: context.cvColors().textIconBrandMain,
                        fontWeight: MSXFontWeightXT.w400),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcATop),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(
            height: 16,
          ),
          buildLeftRightContent(
            context.l10n().on_chain_kline_search,
            rightWidget: InkWell(
              onTap: () async {
                await launchUrl(
                  Uri.parse(
                      'https://x.com/search?q=${controller.symbol.value}'),
                  mode: LaunchMode.externalApplication,
                );
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    context.asset(MsximageAsset.assetPngMsxIconsKlineTwitterIcon,
                        noDark: true),
                    width: 16,
                    height: 16,
                  ),
                  const SizedBox(
                    width: 4,
                  ),
                  Text(
                    context.l10n().on_chain_kline_twitter,
                    style: context.font13().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.w400),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ],
              ),
            ),
          ),
          buildLeftRightContent(
            context.l10n().on_chain_kline_community,
            right: (detail?.telegramUrl?.isNotEmpty ?? false) ||
                    (detail?.websiteUrl?.isNotEmpty ?? false) ||
                    (detail?.twitterUrl?.isNotEmpty ?? false)
                ? ''
                : '--',
            rightWidget: (detail?.telegramUrl?.isNotEmpty ?? false) ||
                    (detail?.websiteUrl?.isNotEmpty ?? false) ||
                    (detail?.twitterUrl?.isNotEmpty ?? false)
                ? Row(
                    children: [
                      if (detail?.websiteUrl?.isNotEmpty ?? false)
                        buildMediaButton(
                          MsximageAsset.assetSvgMsxOnTokenInfoOfficial,
                          detail?.websiteUrl,
                        ),
                      const SizedBox(width: 10),
                      if (detail?.twitterUrl?.isNotEmpty ?? false)
                        buildMediaButton(
                          MsximageAsset.assetSvgMsxOnTokenInfoX,
                          detail?.twitterUrl,
                        ),
                      const SizedBox(width: 10),
                      if (detail?.telegramUrl?.isNotEmpty ?? false)
                        buildMediaButton(
                          MsximageAsset.assetSvgMsxOnTokenInfoTg,
                          detail?.telegramUrl,
                        ),
                    ],
                  )
                : null,
          ),
        ],
      ),
    );
  }

  Widget buildCheckInformation(MSXOnChainTokenDetailModel? detail) {
    if (!Get.isRegistered<MSXOnChainKLineController>()) {
      return const SizedBox.shrink();
    }
    return GetBuilder<MSXOnChainKLineController>(
      id: MSXOnChainKLineController.tickerDataUpdate,
      builder: (c) {
        String notFreezeStatus = '--';
        int riskCount = 0;
        final notFreeze = c.ticker?.notFreeze ?? detail?.notFreeze;
        if (notFreeze != null) {
          notFreezeStatus = notFreeze ? context.l10n().yes : context.l10n().no;
          if (!notFreeze) {
            riskCount++;
          }
        }
        String notMintStatus = '--';
        final notMint = c.ticker?.notMint ?? detail?.notMint;
        if (notMint != null) {
          notMintStatus = notMint ? context.l10n().yes : context.l10n().no;
          if (!notMint) {
            riskCount++;
          }
        }
        String liquidityLockedStatus = '--';
        final liquidityLocked = c.ticker?.liquidityLocked ?? detail?.liquidityLocked;
        if (liquidityLocked != null) {
          liquidityLockedStatus =
          liquidityLocked ? context.l10n().yes : context.l10n().no;
          if (!liquidityLocked) {
            riskCount++;
          }
        }
        String top10Positions = '--';
        final top10P = c.ticker?.top10Positions ?? detail?.top10Positions;
        if (top10P != null) {
          top10Positions = '$top10P%';
          final top10PNumValue = top10P.toDoubleOrNull() ?? 0;
          if (top10PNumValue >= 50) {
            riskCount++;
          }
          if (top10PNumValue >= 100) {
            top10Positions = '> 99.99%';
          }
        }
        return SingleChildScrollView(
          child: Column(
            children: [
              buildLeftRightContent(
                context.l10n().on_chain_kline_check_result,
                rightWidget: buildRiskButton(riskCount),
              ),
              buildLeftRightContent(context.l10n().on_chain_kline_not_freeze,
                  notRisk: notFreeze ?? true, right: notFreezeStatus),
              buildLeftRightContent(context.l10n().on_chain_kline_not_mint,
                  notRisk: notMint ?? true, right: notMintStatus),
              buildLeftRightContent(context.l10n().on_chain_kline_liquidity_locked,
                  notRisk: liquidityLocked ?? true,
                  right: liquidityLockedStatus),
              buildLeftRightContent(context.l10n().on_chain_kline_top10_hold,
                  notRisk: (top10P?.toDoubleOrNull() ?? 0) < 50,
                  right: top10Positions),
            ],
          ),
        );
      },
    );
  }

  Widget buildLeftRightContent(
    String left, {
    String? right,
    Widget? rightWidget,
    bool notRisk = true,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 8, horizontal: notRisk ? 0 : 12),
      margin: notRisk ? null : const EdgeInsets.only(bottom: 8),
      decoration: notRisk
          ? null
          : BoxDecoration(
              color: context.cvColors().orange.withValues(alpha: 0.07),
              border: Border.all(
                color: context.cvColors().orange,
                width: 1,
              ),
              borderRadius: const BorderRadius.all(
                Radius.circular(8),
              ),
            ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            left,
            style: context.font13().copyWith(
                color: notRisk
                    ? context.cvColors().textSecond
                    : context.cvColors().orange,
                fontWeight: MSXFontWeightXT.w400),
          ),
          rightWidget ??
              Text(
                right ?? '',
                style: context.font13().copyWith(
                    color: notRisk
                        ? context.cvColors().textFirst
                        : context.cvColors().orange,
                    fontWeight: MSXFontWeightXT.w500),
              ),
        ],
      ),
    );
  }

  Widget buildMediaButton(String icon, String? url, {bool noDark = false}) {
    return InkWell(
      onTap: () {
        if (url == null) return;
        launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      },
      child: SvgPicture.asset(
        context.asset(icon, noDark: noDark),
        width: 23,
        height: 23,
      ),
    );
  }

  Widget buildRiskButton(int riskCount) {
    String content;
    String riskTag;
    Color contentColor;
    int showCount;
    if (riskCount == 0) {
      content = context.l10n().on_chain_kline_check_pass;
      riskTag = context.l10n().on_chain_kline_check_safe;
      showCount = 4;
      contentColor = context.cvColors().green;
    } else {
      content = context
          .l10n()
          .on_chain_kline_safe_problem_count
          .format(['$riskCount']);
      riskTag = context.l10n().on_chain_kline_risk;
      showCount = riskCount;
      contentColor = context.cvColors().orange;
    }

    return Row(
      children: [
        Text(
          content,
          style: context
              .font13()
              .copyWith(color: contentColor, fontWeight: MSXFontWeightXT.w500),
        ),
        const SizedBox(
          width: 4,
        ),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: contentColor, width: 0.5),
            borderRadius: const BorderRadius.all(
              Radius.circular(6),
            ),
          ),
          padding: const EdgeInsets.all(4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                riskTag,
                style: context.font9().copyWith(
                    color: contentColor,
                    height: 1.1,
                    fontWeight: MSXFontWeightXT.w500),
              ),
              const SizedBox(
                width: 4,
              ),
              Container(
                decoration: BoxDecoration(
                  color: contentColor.withValues(alpha: 0.12),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(4),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                child: Row(
                  children: [
                    Text(
                      '$showCount/4',
                      style: context.font9().copyWith(
                          color: contentColor,
                          height: 1.1,
                          fontWeight: MSXFontWeightXT.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildTab(int index, String text) {
    final isSelected = _tabController.index == index;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isSelected
              ? context.cvColors().textFirst
              : context.cvColors().buttonBorder,
          width: 1,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: isSelected
              ? context.cvColors().textFirst
              : context.cvColors().textSecond,
          fontWeight: FontWeight.w400,
          height: 1.1
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
