import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_time_countdown_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

/// 现货行情即将上线item
class MSXSpotQuotaUpcomingPopupItem extends StatelessWidget {
  final MSXSpotQuotaListModel bean;
  final int index;
  final MSXSpotQuotaListController controller;
  final String? convertCoinUnit;
  final VoidCallback onTap;
  final Function() onSelectOptional;

  const MSXSpotQuotaUpcomingPopupItem({
    super.key,
    required this.bean,
    required this.index,
    required this.controller,
    required this.convertCoinUnit,
    required this.onTap,
    required this.onSelectOptional,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSelectOptional,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: bean.isOptional == true ||
                          controller.tabBean.id ==
                              MSXQuotaItemIdEnum.optional.value
                      ? SvgPicture.asset(
                          MsximageAsset.assetSvgMsxQuotaFavStarFill,
                          width: 16,
                          height: 16,
                        )
                      : SvgPicture.asset(
                          MsximageAsset.assetSvgMsxQuotaFavStar,
                          width: 16,
                          height: 16,
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textDisable,
                            BlendMode.srcATop,
                          ),
                        ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildCurrencyName(context),
                        const Spacer(),
                        // 即将上线倒计时
                        MSXSpotTimeCountdownWidget.fromMilliseconds(
                          targetTimeMs: bean.nextStateTime?.toInt() ?? 0,
                          onComplete: () {
                            Future.delayed(const Duration(milliseconds: 500), () {
                              controller.refreshData(isRefreshMarketConfig: true);
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: MSXUIConstants.px_4),
                    Row(
                      children: [
                        const Spacer(),
                        // Upcoming
                        Text(
                          context.l10n().market_spot_upcoming,
                          style: context.cvColors().textThird.s12W400,
                        )
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyName(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: kJCScreenUtil.screenWidth - 220,
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
                text: bean.baseCurrencyDisplayName ?? '',
                style: context.cvColors().textFirst.s15W500),
            TextSpan(
                text: ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
                style: context.cvColors().textSecond.s12W400),
          ],
        ),
      ),
    );
  }
}
