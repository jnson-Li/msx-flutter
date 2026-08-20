import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_frozen_summary.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_unlock_history.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:intl/intl.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletSpotLockPage extends StatefulWidget {
  final String currency;
  const MSXWalletSpotLockPage({super.key, required this.currency});
  @override
  State<StatefulWidget> createState() {
    return MSXWalletSpotLockPageState();
  }
}

class MSXWalletSpotLockPageState extends State<MSXWalletSpotLockPage> {
  MSXCurrencyConfig? currency;
  List<MSXWalletFrozenSummary> summaryList = [];

  @override
  void initState() {
    currency =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: widget.currency);
    fetchFrozeSummary();

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().spot_lock_detail,
        actions: [
          InkWell(
            onTap: () {
              showLockHistory();
            },
            child: Text(
              context.l10n().spot_lock_history,
              style: context.h3().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.medium),
            ),
          )
        ],
      ),
      body: SafeArea(
        bottom: true,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              children: [
                Container(
                  height: 1,
                  color: context.cvColors().bgStrokePrimaryLine,
                ),
                ...summaryList.map((e) => getLockItem(e)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ///解锁记录
  showLockHistory() {
    showJCSafeModalBottomSheet(
        context,
        context.l10n().frozen_unlock_history,
        MSXWalletSpotUnlockHistory(
          currency: widget.currency,
        ),
        null);
  }

  Widget getLockItem(MSXWalletFrozenSummary summary) {
    var formatter = DateFormat('yyyy-MM-dd HH:mm');

    String lockTime = formatter.format(
        DateTime.fromMillisecondsSinceEpoch(summary.createdTime?.toInt() ?? 0));
    String expiredTime = formatter.format(DateTime.fromMillisecondsSinceEpoch(
        summary.expirationTime?.toInt() ?? 0));
    String currencyName = summary.currency?.toUpperCase() ?? '';
    int maxPrecision = currency?.maxPrecision ?? 18;
    String frozenAmount = (summary.frozenAmount
                ?.toString()
                .toDecimalString(scale: maxPrecision) ??
            '') +
        currencyName;
    String timeTile = context.l10n().spot_lock_time_expired;
    String lockType = context.l10n().spot_lock_fee_deduction;
    if (summary.type?.toString() == "2") {
      lockType = context.l10n().spot_lock_time_recycle;
      timeTile = context.l10n().spot_lock_total_unlock_time;
    }

    return Column(
      children: [
        Padding(
          padding:
              const EdgeInsets.only(left: 16, top: 10, bottom: 10, right: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().spot_lock_time,
                    style: context.h4(),
                  ),
                  Text(lockTime,
                      style: context.h4().copyWith(
                            color: context.cvColors().textFirst,
                          )),
                ],
              ),
              const SizedBox(
                height: 8,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().spot_lock_amount,
                    style: context.h4(),
                  ),
                  Text(frozenAmount,
                      style: context.h4().copyWith(
                            color: context.cvColors().textFirst,
                          )),
                ],
              ),
              const SizedBox(
                height: 8,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    timeTile,
                    style: context.h4(),
                  ),
                  Text(expiredTime,
                      style: context.h4().copyWith(
                            color: context.cvColors().textFirst,
                          )),
                ],
              ),
              const SizedBox(
                height: 8,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().spot_lock_type,
                    style: context.h4(),
                  ),
                  InkWell(
                    onTap: () {
                      showLockDialog(summary);
                    },
                    child: Row(
                      children: [
                        Text(lockType,
                            style: context.h4().copyWith(
                                  color:
                                      context.cvColors().textFirst,
                                )),
                        const SizedBox(
                          width: 2,
                        ),
                        SvgPicture.asset(context
                            .asset(MsximageAsset.assetSvgMsxWalletsWalletFrozeTips))
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          height: 1,
          color: context.cvColors().bgStrokePrimaryLine,
        ),
      ],
    );
  }

  Future<void> fetchFrozeSummary() async {
    MSXWalletRepository().getfFrozenSummary(widget.currency).then((value) {
      setState(() {
        summaryList = value ?? [];
      });
    });
  }

  showLockDialog(MSXWalletFrozenSummary summary) {
    if (summary.type?.toString() == "1") {
      String fee =
          "${((summary.feeDiscountRate?.toDouble() ?? 0.0) * 100).toStringAsFixed(0)}%";
      String text = '';
      if (summary.feeType == "SPOT") {
        text = context.l10n().spot_lock_for_spot.format([fee]);
      } else if (summary.feeType == "FUTURES") {
        text = context.l10n().spot_lock_for_futures.format([fee]);
      } else {
        text = context.l10n().spot_lock_for_spot_or_futures.format([fee]);
      }

      showBasicDialog(
          context: context,
          title: context.l10n().tips,
          content: text,
          positiveText: context.l10n().ok);
    } else {
      List<String> params = [];
      params.add(summary.timeCycle?.toString() ?? '');
      String timeCycleUnlockAmount = summary.timeCycleUnlockAmount
              ?.toString()
              .toDecimalString(scale: currency?.maxPrecision ?? 18) ??
          '';
      params.add(timeCycleUnlockAmount);
      params.add(summary.currency?.toUpperCase() ?? '');

      showBasicDialog(
          context: context,
          title: context.l10n().tips,
          content: context.l10n().frozen_for_unlock_automatic.format(params),
          positiveText: context.l10n().ok);
    }
  }
}
