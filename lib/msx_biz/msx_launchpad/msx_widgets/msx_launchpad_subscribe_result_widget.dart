import 'package:msx/msx_biz/msx_launchpad/msx_router/msx_launchpad_routers.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadSubscribeResultModel {
  // 活动形式名称
  MSXLaunchpadProductType? configFormName;

  // 支付币种
  String? currencyPay;

  // 出售币种
  String? currencyReceive;

  // 数量小数位
  int? decimalOfNumber;

  // 单价
  num? price;

  // 数量
  String? amount;

  // 金额
  String? money;

  MSXLaunchpadSubscribeResultModel({
    this.configFormName,
    this.currencyPay,
    this.currencyReceive,
    this.decimalOfNumber,
    this.price,
    this.amount,
    this.money,
  });
}

class MSXLaunchpadSubscribeResultWidget extends StatelessWidget {
  const MSXLaunchpadSubscribeResultWidget({super.key, required this.model});

  final MSXLaunchpadSubscribeResultModel model;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxFinanceBuySuccess),
          width: 60,
          height: 60,
        ),
        const SizedBox(height: 10),
        Text(
          model.configFormName == MSXLaunchpadProductType.airDrop
              ? context.l10n().jc_claim_successfully
              : context.l10n().launchpad_subscription_successful,
          style: context.font16().copyWith(fontWeight: MSXFontWeightXT.medium),
        ),
        const SizedBox(height: 16),
        Container(
          child: model.configFormName == MSXLaunchpadProductType.airDrop
              ? _airdropWidget(context)
              : _discountWidget(context),
        ),
        const SizedBox(height: 30),
        InkWell(
          onTap: () {
            context.popHybrid();
            String typeString = '';
            if (model.configFormName == MSXLaunchpadProductType.airDrop) {
              typeString = 'AIR_DROP';
            } else if (model.configFormName == MSXLaunchpadProductType.discount) {
              typeString = 'DISCOUNT';
            } else if (model.configFormName == MSXLaunchpadProductType.overFund) {
              typeString = 'EXCEED';
            }
            context.push(
                '${MSXLaunchpadRouters.launchpadRecord}?type=$typeString');
          },
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.cvColors().main,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              context.l10n().look_order,
              style: context.h2().copyWith(
                  color: context.cvColors().textWhite,
                  fontWeight: MSXFontWeightXT.medium),
            ),
          ),
        )
      ],
    );
  }

  Widget _discountWidget(BuildContext context) {
    final currencyPayName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: model.currencyPay ?? '')
            ?.displayName ??
        model.currencyPay?.toUpperCase();
    final payPrecision = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: model.currencyPay ?? '')
            ?.maxPrecision ??
        18;
    final currencyReceiveName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: model.currencyReceive ?? '')
            ?.displayName ??
        model.currencyReceive?.toUpperCase();
    final receivePrecision = model.decimalOfNumber ?? 18;

    return Column(
      children: [
        _titleValueWidget(context,
            title: context.l10n().launchpad_project_type,
            value: model.configFormName?.name(context) ?? '--'),
        const SizedBox(height: 8),
        model.configFormName == MSXLaunchpadProductType.overFund
            ? Container()
            : _titleValueWidget(context,
                title: context.l10n().launchpad_issue_price,
                value:
                    '1 $currencyReceiveName = ${model.price?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.floor) ?? '--'} $currencyPayName'),
        model.configFormName == MSXLaunchpadProductType.overFund
            ? Container()
            : const SizedBox(height: 8),
        model.configFormName == MSXLaunchpadProductType.overFund
            ? Container()
            : _titleValueWidget(context,
                title:
                    '${context.l10n().subscription_quantity}($currencyReceiveName)',
                value:
                    '${model.amount?.toDecimalString(scale: receivePrecision, mode: MSXRoundingMode.floor) ?? '--'}'),
        model.configFormName == MSXLaunchpadProductType.overFund
            ? Container()
            : const SizedBox(height: 8),
        _titleValueWidget(context,
            title: '${context.l10n().subscription_amount}($currencyPayName)',
            value:
                '${model.money?.toDecimalString(scale: payPrecision, mode: MSXRoundingMode.floor) ?? '--'}'),
      ],
    );
  }

  Widget _airdropWidget(BuildContext context) {
    final currencyReceiveName = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: model.currencyReceive ?? '')
            ?.displayName ??
        model.currencyReceive?.toUpperCase();
    final receivePrecision = model.decimalOfNumber ?? 18;
    return Column(
      children: [
        _titleValueWidget(context,
            title: context.l10n().launchpad_project_type,
            value: model.configFormName?.name(context) ?? '--'),
        const SizedBox(height: 8),
        _titleValueWidget(context,
            title:
                '${context.l10n().launchpad_receive_amount}($currencyReceiveName)',
            value:
                '${model.amount?.toDecimalString(scale: receivePrecision, mode: MSXRoundingMode.floor) ?? '--'}'),
      ],
    );
  }

  Widget _titleValueWidget(BuildContext context,
      {required String title, required String value}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: context
              .font14()
              .copyWith(color: context.cvColors().textThird),
        ),
        Text(
          value,
          style: context
              .font14()
              .copyWith(color: context.cvColors().textFirst),
        ),
      ],
    );
  }
}
