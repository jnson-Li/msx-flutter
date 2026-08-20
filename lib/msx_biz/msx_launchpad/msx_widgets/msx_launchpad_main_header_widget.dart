import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_model.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadMainHeaderWidgetModel {
  /// 历史涨幅
  String? historyIncrease;

  /// 空投总数
  int? totalAirdropNum;

  /// 发行项目数
  int? totalIssueItemNum;

  /// 参与人数
  int? totalParticipantNum;

  MSXLaunchpadMainHeaderWidgetModel({
    this.historyIncrease,
    this.totalAirdropNum,
    this.totalIssueItemNum,
    this.totalParticipantNum,
  });

  MSXLaunchpadMainHeaderWidgetModel.fromStatistic(MSXIeoStaticVo data) {
    historyIncrease = data.historyIncrease;
    totalAirdropNum = data.totalAirdropNum;
    totalIssueItemNum = data.totalIssueItemNum;
    totalParticipantNum = data.totalParticipantNum;
  }
}

class MSXLaunchpadMainHeaderWidget extends StatelessWidget {
  const MSXLaunchpadMainHeaderWidget({super.key, this.model});

  final MSXLaunchpadMainHeaderWidgetModel? model;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: kJCScreenUtil.screenWidth,
      color: context.cvColors().bgStaticTertiaryBlack,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: Opacity(
              opacity: 0.5,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxLaunchpadBg, noDark: true),
                width: 183,
                height: 150,
              ),
            ),
          ),
          Column(
            children: [
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          'MSX Launchpad',
                          style: context.font26().copyWith(
                              fontWeight: MSXFontWeightXT.bold,
                              color: context
                                  .cvColors()
                                  .textIconStaticPrimaryWhite),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          context.l10n().launchpad_slogan,
                          style: context.font12().copyWith(
                              color: context
                                  .cvColors()
                                  .textIconStaticSecondaryWhite),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                child: _valueWidget(context, items: [
                  Pair(
                    model?.totalAirdropNum != null
                        ? '\$${model?.totalAirdropNum?.toDecimalString()}'
                        : null,
                    context.l10n().amount_raised,
                  ),
                  Pair(
                    model?.historyIncrease != null
                        ? '${(model?.historyIncrease?.toDouble() ?? 0).toDecimalString(scale: 0, mode: MSXRoundingMode.floor) ?? zeroFormatted}%'
                        : null,
                    context.l10n().highest_return_rate_in_history,
                  ),
                  Pair(
                    model?.totalIssueItemNum?.toDecimalString(),
                    context.l10n().number_of_items_issued,
                  ),
                  Pair(
                    model?.totalParticipantNum?.toDecimalString(),
                    context.l10n().participating_users,
                  ),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _valueWidget(BuildContext context,
      {required List<Pair<String?, String>> items}) {
    return Wrap(
      direction: Axis.horizontal,
      alignment: WrapAlignment.start,
      spacing: 10,
      runSpacing: 12,
      children: items
          .map((e) => SizedBox(
                width: (kJCScreenUtil.screenWidth - 42) / 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    e.first == null
                        ? const SizedBox(height: 20, width: 100)
                            .intoShimmer(context, themeMode: ThemeMode.dark)
                        : Text(
                            e.first ?? '',
                            textDirection: TextDirection.ltr,
                            style: context.font16().copyWith(
                                color: context
                                    .cvColors()
                                    .textIconStaticPrimaryWhite,
                                fontWeight: MSXFontWeightXT.bold),
                          ),
                    const SizedBox(height: 5),
                    e.first == null
                        ? const SizedBox(height: 17, width: 50)
                            .intoShimmer(context, themeMode: ThemeMode.dark)
                        : Text(
                            e.second,
                            style: context.h4().copyWith(
                                color: context
                                    .cvColors()
                                    .textIconStaticTertiaryWhite),
                          ),
                  ],
                ),
              ))
          .toList(),
    );
  }
}
