import 'dart:math';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadOrderItemWidgetModel {
  int? id;

  /// 收益币种
  String? interestCurrency;

  /// 收益币种ID
  int? interestCurrencyId;

  /// 购买价格
  double? price;

  /// 购买数量
  double? amount;

  /// 实际金额
  double? realMoney;

  /// 时间
  int? addTime;

  /// 状态( 1、结算中，2、已发放)
  int? status;

  /// 质押币种
  String? currency;

  ///类型
  String? financeProductType;

  /// 质押币种ID
  int? currencyId;

  /// 奖励数量
  num? rewardAmount;

  /// 奖励发放时
  int? rewardTime;

  MSXLaunchpadOrderItemWidgetModel({
    this.id,
    this.interestCurrency,
    this.interestCurrencyId,
    this.price,
    this.amount,
    this.realMoney,
    this.addTime,
    this.status,
    this.currency,
    this.currencyId,
    this.rewardAmount,
    this.rewardTime,
    this.financeProductType,
  });

  MSXLaunchpadOrderItemWidgetModel.fromModel(MSXIeoRecordItemModel model) {
    id = model.id;
    interestCurrency = model.interestCurrency;
    interestCurrencyId = model.interestCurrencyId;
    price = model.price;
    amount = model.amount;
    realMoney = model.realMoney;
    addTime = model.addTime;
    status = model.status;
    currency = model.currency;
    currencyId = model.currencyId;
    rewardAmount = model.rewardAmount;
    rewardTime = model.rewardTime;
    financeProductType = model.financeProductType;
  }
}

class MSXLaunchpadOrderItemWidget extends StatelessWidget {
  const MSXLaunchpadOrderItemWidget({super.key, required this.model});

  final MSXLaunchpadOrderItemWidgetModel model;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.cvColors().divideSecondLine, width: 0.5),
        ),
      ),
      child: _buildOrderDetails(context),
    );
  }

  Widget _buildOrderDetails(BuildContext context) {
    final interestCurrencyConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: model.interestCurrency ?? '');
    final currencyConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: model.currency ?? '');
    final interestCurrencyName = interestCurrencyConfig?.displayName ??
        model.interestCurrency?.toUpperCase() ??
        '--';
    final interestCurrencyPrecision =
        interestCurrencyConfig?.maxPrecision ?? 18;
    final currencyName =
        currencyConfig?.displayName ?? model.currency?.toUpperCase() ?? '--';
    final currencyPrecision = currencyConfig?.maxPrecision ?? 18;
    final isAirdrop = model.price == null || model.price == 0;
    String typeTitle = '';
    if(model.financeProductType == 'EXCEED') {
      typeTitle = context.l10n().launchpad_overfund;
    } else if (model.financeProductType == 'AIR_DROP') {
      typeTitle = context.l10n().launchpad_airdrop;
    } else {
      typeTitle = context.l10n().launchpad_rush;
    }
    return Column(
      children: [
        _currencyAndStatusWidget(context,
            currency: model.interestCurrency ?? ''),
        const SizedBox(height: 12),
        Wrap(
          runSpacing: 10,
          children: [
            _titleValueWidget(context,
                title: isAirdrop
                    ? context.l10n().launchpad_receive_time
                    : context.l10n().launchpad_subscription_time,
                value: getDefaultFormat(newPattern: 'yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(model.addTime ?? 0))),
            _titleValueWidget(context,
                title: context.l10n().launchpad_project_type,
                value: typeTitle,
                valueDirection: null),
            Visibility(
              visible: !isAirdrop,
              child: _titleValueWidget(context,
                  title: context.l10n().launchpad_issue_price,
                  value:
                      '1 $interestCurrencyName = ${model.price?.toDecimalString(scale: currencyPrecision) ?? '--'} $currencyName'),
            ),
            _titleValueWidget(context,
                title: isAirdrop
                    ? context.l10n().launchpad_receive_amount
                    : context.l10n().subscription_quantity,
                value:
                    '${model.amount?.toDecimalString(scale: interestCurrencyPrecision) ?? '--'} $interestCurrencyName'),
            Visibility(
              visible: !isAirdrop,
              child: _titleValueWidget(context,
                  title: context.l10n().subscription_amount,
                  value:
                      '${(model.price == 0 ? 0 : model.realMoney)?.toDecimalString(scale: currencyPrecision) ?? '--'} $currencyName'),
            ),
          ],
        )
      ],
    );
  }

  Widget _currencyAndStatusWidget(BuildContext context,
      {required String currency}) {
    final config =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: currency);

    return Row(
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: MSXJCNetWorkImage(
            config?.logo ?? '',
            fit: BoxFit.fill,
            placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          config?.displayName ?? currency.toUpperCase(),
          style: context.h7(),
        ),
      ],
    );
  }

  Widget _titleValueWidget(
    BuildContext context, {
    required String title,
    required String value,
    TextDirection? valueDirection = TextDirection.ltr,
  }) {
    return _spaceBetweenRowWidget(
      Text(
        title,
        style: context.font14().copyWith(color: context.cvColors().textThird),
      ),
      Text(
        value,
        textDirection: valueDirection,
        style: context
            .font14()
            .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight500),
      ),
    );
  }
}

class MSXLaunchpadOrderItemShimmerWidget extends StatelessWidget {
  const MSXLaunchpadOrderItemShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.cvColors().bgStrokeTertiaryLine),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 22, height: 22).intoShimmer(context),
              const SizedBox(width: 6),
              const SizedBox(width: 40, height: 18).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 12),
          ..._buildPlaceholderRows(context),
        ],
      ),
    );
  }

  List<Widget> _buildPlaceholderRows(BuildContext context) {
    var list = [
      _shimmerRowWidget(context),
      const SizedBox(height: 8),
      _shimmerRowWidget(context),
      const SizedBox(height: 8),
      _shimmerRowWidget(context),
      const SizedBox(height: 8),
      _shimmerRowWidget(context),
      const SizedBox(height: 8),
      _shimmerRowWidget(context),
    ];
    return list;
  }

  Widget _shimmerRowWidget(BuildContext context) {
    return _spaceBetweenRowWidget(
      SizedBox(
        width: (50 + Random().nextInt(51)).toDouble(),
        height: 12,
      ).intoShimmer(context),
      SizedBox(
        width: (50 + Random().nextInt(51)).toDouble(),
        height: 12,
      ).intoShimmer(context),
    );
  }
}

Widget _spaceBetweenRowWidget(Widget leading, Widget trailing) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [leading, trailing],
  );
}
