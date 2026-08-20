import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_time_countdown_widget.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:intl/intl.dart';

/// 现货行情即将上线item
class MSXSpotQuotaUpcomingItem extends StatefulWidget {
  final MSXSpotQuotaListModel bean;
  final int index;
  final MSXSpotQuotaListController controller;
  final String? convertCoinUnit;
  final Function(LongPressStartDetails) onLongPress;
  final VoidCallback onTap;

  const MSXSpotQuotaUpcomingItem({
    super.key,
    required this.bean,
    required this.index,
    required this.controller,
    required this.convertCoinUnit,
    required this.onLongPress,
    required this.onTap,
  });

  @override
  State<MSXSpotQuotaUpcomingItem> createState() =>
      MSX_JuSpotQuotaUpcomingItemState();
}

class MSX_JuSpotQuotaUpcomingItemState extends State<MSXSpotQuotaUpcomingItem> {

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: widget.onLongPress,
      onLongPressEnd: (details) {
        setState(() {
          widget.controller.onLongPressedUpcomingIndex = null;
        });
      },
      child: Material(
        color: context.cvColors().bgFirst,
        child: InkWell(
          onTap: widget.onTap,
          splashColor: Colors.transparent,
          highlightColor: context.cvColors().bgSecond,
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            color: widget.controller.onLongPressedUpcomingIndex == widget.index
                ? context.cvColors().bgSecond
                : Colors.transparent,
            child: Row(
              children: [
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
                            targetTimeMs: widget.bean.nextStateTime?.toInt() ?? 0,
                            onComplete: () {
                              Future.delayed(const Duration(milliseconds: 750), () {
                                widget.controller.refreshData(isRefreshMarketConfig: true);
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: MSXUIConstants.px_4),
                      Row(
                        children: [
                          // 自选标记
                          if (widget.bean.isOptional == true)
                            Container(
                              padding: const EdgeInsets.only(right: 8, top: 1),
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxQuotaFavStarFill,
                                width: 12,
                                height: 12,
                              ),
                            ),
                          Text(
                            '--',
                            style: context.cvColors().textThird.s12W400,
                          ),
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
                text: widget.bean.baseCurrencyDisplayName ?? '',
                style: context.cvColors().textFirst.s16W500),
            TextSpan(
                text: ' / ${widget.bean.quoteCurrency?.toUpperCase() ?? ''}',
                style: context.cvColors().textThird.s12W400),
          ],
        ),
      ),
    );
  }
}
