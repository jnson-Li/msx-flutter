import 'package:msx/msx_biz/msx_launchpad/msx_model/msx_launchpad_exceed_model.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_router/msx_launchpad_routers.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_subscribe_widget.dart';

class MSXLaunchpadMyExceedWidget extends StatefulWidget {
  const MSXLaunchpadMyExceedWidget(
      {super.key, required this.model, required this.onTapContinue});

  final MSXLaunchpadSubscribeWidgetModel model;

  final Function() onTapContinue;

  @override
  State<MSXLaunchpadMyExceedWidget> createState() =>
      MSXLaunchpadMyExceedWidgetState();
}

class MSXLaunchpadMyExceedWidgetState extends State<MSXLaunchpadMyExceedWidget>
    with SingleTickerProviderStateMixin {
  final _repository = MSXStarterRepository();

  /// 已持仓数量
  MSXLaunchpadExceedModel? _exceedModel;

  @override
  void initState() {
    super.initState();
    _fetchExceedValue();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: AnimatedPadding(
        padding: MediaQuery.of(context).viewInsets,
        duration: const Duration(milliseconds: 50),
        child: SingleChildScrollView(
          child: _subscribeWidget(context),
        ),
      ),
    );
  }

  // 认购
  Widget _subscribeWidget(BuildContext context) {
    final currencyPayName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '')
            ?.displayName ??
        widget.model.currencyPay?.toUpperCase();
    final payPrecision = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyPay ?? '')
            ?.maxPrecision ??
        18;
    final currencyReceiveName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: widget.model.currencyReceive ?? '')
            ?.displayName ??
        widget.model.currencyReceive?.toUpperCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildRow(
            context,
            '${context.l10n().launchpad_exceed_has_subscribe}($currencyPayName)',
            _exceedModel?.subscribed?.toDecimalString(
                    scale: payPrecision, mode: MSXRoundingMode.ceil) ??
                '--'),
        const SizedBox(height: 12),
        _buildRow(
          context,
          context.l10n().launchpad_partition_coefficient,
          '1 $currencyReceiveName = ${_exceedModel?.partitionCoefficient?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.ceil) ?? '--'} $currencyPayName',
        ),
        const SizedBox(height: 12),
        _buildRow(
            context,
            '${context.l10n().launchpad_expect_get}($currencyReceiveName)',
            _exceedModel?.expectedReceive?.toDecimalString(
                    scale: payPrecision, mode: MSXRoundingMode.ceil) ??
                '--'),
        const SizedBox(height: 12),
        _buildRow(
          context,
          context.l10n().launchpad_public_issue_price,
          '1 $currencyReceiveName = ${_exceedModel?.price?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.ceil) ?? '--'} $currencyPayName',
        ),
        const SizedBox(height: 12),
        _buildRow(
            context,
            '${context.l10n().launchpad_expect_return}($currencyPayName)',
            _exceedModel?.expectedReturn?.toDecimalString(
                    scale: payPrecision, mode: MSXRoundingMode.ceil) ??
                '--'),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: MSXRoundedButton(
                context.l10n().look_order,
                borderRadius: 24,
                height: 48,
                textColor: context.cvColors().textFirst,
                backgroundColor: context.cvColors().bgSecond,
                onPressed: () {
                  context.popHybrid();
                  context
                      .push('${MSXLaunchpadRouters.launchpadRecord}?type=EXCEED');
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: MSXRoundedButton(
                context.l10n().continue_purchase,
                borderRadius: 24,
                height: 48,
                textColor: context.cvColors().textWhite,
                backgroundColor: context.cvColors().main,
                onPressed: () {
                  context.popHybrid();
                  widget.onTapContinue();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Row _buildRow(BuildContext context, String firstName, String secondText) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          firstName,
          style: context.font14().copyWith(
                color: context.cvColors().textThird,
              ),
        ),
        Text(
          secondText,
          style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
              ),
        ),
      ],
    );
  }

  // 用户当前申购
  void _fetchExceedValue() {
    _repository.exceedSubscribe(productId: widget.model.id ?? 0).then((value) {
      setState(() {
        _exceedModel = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }
}

// {subscribed: 100.0, totalSubscribed: 2342.0, totalTokensIssued: 13000.0, price: 5.0, partitionCoefficient: 5.0, expectedReceive: 20.0, expectedReturn: 0.0}
