import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:k_chart/extension/let_ext.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_model.dart';
import 'package:msx/generated/jc_assets.dart';

extension MSXDescExt on MSXAssetLimit {
  String desc(BuildContext context) {
    final validCurrencyAmounts = currencyAmounts
        ?.filter((element) =>
            element.name.isNotNullOrEmpty && element.value.isNotNullOrEmpty)
        .toList();
    final limits = validCurrencyAmounts?.map((e) {
      final config =
          MSXCurrencyConfigRepository().getCurrencyConfig(currency: e.name ?? '');
      final displayName = config?.displayName ?? e.name?.toUpperCase();
      final value =
          e.value?.toDecimalString(scale: config?.maxPrecision ?? 18) ?? '--';
      return '≥$value $displayName';
    }).toList();

    return '%1\$s'.format(limits ?? []);
  }
}

class MSXAssetLimitWidget extends StatelessWidget {
  const MSXAssetLimitWidget(
      {super.key,
      required this.limits,
      this.currencyReceive,
      this.startTime,
      this.endTime});

  final List<MSXAssetLimit> limits;

  // 出售币种
  final String? currencyReceive;

  final int? startTime;
  final int? endTime;

  @override
  Widget build(BuildContext context) {
    final dateFormat = getDefaultFormat(newPattern: 'yyyy.MM.dd');
    String start = '-';
    startTime?.let((p0) {
      start =
          dateFormat.format(DateTime.fromMillisecondsSinceEpoch(p0).toUtc());
    });
    String end = '-';
    endTime?.let((p0) {
      end = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(p0).toUtc());
    });
    final time = '$start-$end(UTC)';

    final config = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: currencyReceive ?? '');
    final displayName =
        config?.displayName ?? currencyReceive?.toUpperCase() ?? '';

    final limitCoin = limits.firstOrNull?.currencyAmounts
        ?.filter((element) =>
            element.name.isNotNullOrEmpty && element.value.isNotNullOrEmpty)
        .firstOrNull
        ?.name;
    final limitConfig =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: limitCoin ?? '');
    final limitDisplayName =
        limitConfig?.displayName ?? limitCoin?.toUpperCase() ?? '';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context
                    .l10n()
                    .launchpad_statistics_desc
                    .format([time, limitDisplayName]),
                style: context.h4().copyWith(
                    color: context.cvColors().textSecond),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          constraints:
              BoxConstraints(maxHeight: kJCScreenUtil.screenHeight * 0.3),
          child: SingleChildScrollView(
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(9),
                1: FlexColumnWidth(8),
              },
              border: TableBorder.all(
                  color: context.cvColors().bgStrokeTertiaryLine),
              children: [
                _tableRowWidget(
                  context,
                  isEven: false,
                  leftText: context.l10n().launchpad_average_holding,
                  rightText: context.l10n().can_subscription_num,
                ),
                ...limits
                    .mapIndexed((index, element) => _tableRowWidget(context,
                        isEven: index % 2 == 0,
                        textDirection: TextDirection.ltr,
                        leftText: element.desc(context),
                        rightText:
                            '${element.subscribeQuantity?.toDecimalString() ?? '0'} $displayName',
                        tag: element.isSatisfy == true))
                    .toList(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 30),
        MSXRoundedButton(
          context.l10n().launchpad_to_buy.format([limitDisplayName]),
          height: 40,
          onPressed: () {
            context.popHybrid();
            final symbol = '${limitCoin?.toLowerCase()}_usdt';
            final config = MSXSpotMarketConfigRepository()
                .getSpotMarketConfig(symbol: symbol);
            if (config != null) {
              //交易
              pushToSpotTrade(symbol: symbol);
            } else {
              pushToSpotTrade();
            }
          },
        ),
      ],
    );
  }

  TableRow _tableRowWidget(
    BuildContext context, {
    bool isEven = false,
    TextDirection? textDirection,
    required String leftText,
    required String rightText,
    bool tag = false,
  }) {
    return TableRow(
      decoration: BoxDecoration(
        color: isEven
            ? context.cvColors().bgFirst
            : context.cvColors().inputBackground,
      ),
      children: [
        TableCell(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: AutoSizeText(
              leftText,
              textDirection: textDirection,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              minFontSize: 5,
              textAlign: TextAlign.start,
              style: _textStyle(context),
            ),
          ),
        ),
        TableCell(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Flexible(
                  child: AutoSizeText(
                    rightText,
                    textDirection: textDirection,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    minFontSize: 5,
                    textAlign: TextAlign.start,
                    style: _textStyle(context),
                  ),
                ),
                Visibility(
                  visible: tag,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 6),
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsToastSuccess,
                          noDark: true),
                      height: 16,
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ],
    );
  }

  TextStyle _textStyle(BuildContext context) {
    return context.h4().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.medium,
        );
  }
}
