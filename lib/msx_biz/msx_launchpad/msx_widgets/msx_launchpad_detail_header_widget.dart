import 'dart:math';

import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadDetailHeaderWidgetModel {
  // 图片路径
  String? posterImg;

  // 活动形式名称
  MSXLaunchpadProductType? configFormName;

  // 单价
  num? price;

  // 发行总量
  num? issueVolume;

  // 最小认购金额
  num? minMoney;

  // 参与人数
  int? participantNum;

  // 剩余数量
  num? remaining;

  // 已售
  num? sold;

  // 出售数量/奖励数量
  num? totals;

  // admin设置的完成进度
  num? adminAmount;

  // 实际进度
  num? rate;

  // 是否admin隐藏进度
  int? isAdmin;

  // 支付币种
  String? currencyPay;

  // 出售币种
  String? currencyReceive;

  // 数量小数位
  int? decimalOfNumber;

  // 额度类型：1、固定额度 2、不限额度
  int? quotaType;

  // 如果quotaType是1则为固定的额度，2则不用填
  num? quota;

  // 主页网址
  String? website;

  // 白皮书网址
  String? whitepaper;

  // 参与规则
  String? regulationSite;

  String? overview;

  /// 是否为首发
  bool? firstIssue;

  /// 新手专享
  bool? noviceExclusive;

  /// jc专享
  bool? jcExclusive;

  MSXLaunchpadDetailHeaderWidgetModel({
    this.posterImg,
    this.configFormName,
    this.price,
    this.issueVolume,
    this.minMoney,
    this.participantNum,
    this.remaining,
    this.sold,
    this.totals,
    this.adminAmount,
    this.rate,
    this.isAdmin,
    this.currencyPay,
    this.currencyReceive,
    this.decimalOfNumber,
    this.quotaType,
    this.quota,
    this.website,
    this.whitepaper,
    this.regulationSite,
    this.overview,
    this.firstIssue,
    this.noviceExclusive,
    this.jcExclusive,
  });

  MSXLaunchpadDetailHeaderWidgetModel.fromData(MSXIeoConfigDetail data) {
    posterImg = data.posterImg;
    configFormName = data.configFormName;
    price = data.price;
    issueVolume = data.issueVolume;
    minMoney = data.minMoney;
    participantNum = data.participantNum;
    remaining = data.remaining;
    sold = data.sold;
    totals = data.totals;
    adminAmount = data.adminAmount;
    rate = data.rate;
    isAdmin = data.isAdmin;
    currencyPay = data.currencyPay;
    currencyReceive = data.currencyReceive;
    decimalOfNumber = data.decimalOfNumber;
    quotaType = data.quotaType;
    quota = data.quota;
    website = data.website;
    whitepaper = data.whitepaper;
    regulationSite = data.participantRule;
    overview = data.overview;
    firstIssue = data.firstIssue;
    noviceExclusive = data.noviceExclusive;
    jcExclusive = data.jcExclusive;
  }
}

/// 详情头部 widget
class MSXLaunchpadDetailHeaderWidget extends StatelessWidget {
  const MSXLaunchpadDetailHeaderWidget({
    super.key,
    required this.seconds,
    required this.status,
    this.model,
    this.receiveCurrencyInfo,
  });

  final int seconds;
  final MSXLaunchpadItemStatus status;

  final MSXLaunchpadDetailHeaderWidgetModel? model;

  final MSXCurrencyInfo? receiveCurrencyInfo;

  final _themeMode = ThemeMode.dark;

  /// 是否是空投
  bool get _isAirDrop => model?.configFormName == MSXLaunchpadProductType.airDrop;

  /// 出售币种配置
  MSXCurrencyConfig? get _currencyReceiveConfig => MSXCurrencyConfigRepository()
      .getCurrencyConfig(currency: model?.currencyReceive ?? '');

  /// 出售币种名
  String? get _currencyReceiveName =>
      _currencyReceiveConfig?.displayName ??
      model?.currencyReceive?.toUpperCase();

  /// 出售币种精度
  int get _currencyReceivePrecision => model?.decimalOfNumber ?? 18;

  /// 支付币种配置
  MSXCurrencyConfig? get _currencyPayConfig => MSXCurrencyConfigRepository()
      .getCurrencyConfig(currency: model?.currencyPay ?? '');

  /// 支付币种名
  String? get _currencyPayName =>
      _currencyPayConfig?.displayName ?? model?.currencyPay?.toUpperCase();

  /// 支付币种精度
  int get _currencyPayPrecision => _currencyPayConfig?.maxPrecision ?? 18;

  /// 已募集/领取
  String get _sold {
    if (_isAirDrop) {
      return model?.sold?.toDecimalString(
              scale: _currencyReceivePrecision, mode: MSXRoundingMode.floor) ??
          '-';
    } else {
      final soldDecimal = (model?.sold?.decimal ?? Decimal.zero) *
          (model?.price?.decimal ?? Decimal.zero);
      return soldDecimal.toString().toDecimalString(
              scale: _currencyPayPrecision, mode: MSXRoundingMode.floor) ??
          '-';
    }
  }

  /// 总量
  String get _totals {
    if (_isAirDrop) {
      return model?.totals?.toDecimalString(
              scale: _currencyReceivePrecision, mode: MSXRoundingMode.floor) ??
          '-';
    } else {
      final totalsDecimal = (model?.totals?.decimal ?? Decimal.zero) *
          (model?.price?.decimal ?? Decimal.zero);
      return totalsDecimal.toString().toDecimalString(
              scale: _currencyPayPrecision, mode: MSXRoundingMode.floor) ??
          '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyPayName = _currencyPayName;
    final currencyReceiveName = _currencyReceiveName;
    double progress = model?.rate?.toDouble() ?? 0;

    // 是否为空投
    final isAirDrop = _isAirDrop;
    final currencyName = isAirDrop ? currencyReceiveName : currencyPayName;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titleWidget(context),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isAirDrop
                          ? context.l10n().launchpad_claimed
                          : context.l10n().launchpad_rasied,
                      style: context.font14().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium),
                    ),
                    Text(
                      '${context.l10n().number_of_participants}: ${model?.participantNum?.toDecimalString() ?? '0'}人',
                      style: context.font14().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: progress > 1 ? progress - 1 : progress,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                  color: progress > 1 ? context.cvColors().orange : context.cvColors().main,
                  backgroundColor:progress > 1 ? context.cvColors().main : context.cvColors().bgSecond,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text.rich(
                      textDirection: TextDirection.ltr,
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '$_sold/',
                            style: context.font12().copyWith(
                                color:
                                    context.cvColors().textThird),
                          ),
                          TextSpan(
                            text: '$_totals ${currencyName ?? ''}',
                            style: context.font12().copyWith(
                                color:
                                    context.cvColors().textThird),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      stringToPercentValue(model?.rate?.toString()),
                      textDirection: TextDirection.ltr,
                      style: context.font12().copyWith(
                          color: context.cvColors().textThird),
                    ),
                  ],
                ),
              ],
            ),
          ),
          model == null
              ? _shimmerDataWidget(context)
              : _launchpadDataWidget(context),
        ],
      ),
    );
  }

  Widget _titleWidget(BuildContext context) {
    final m = model;
    if (m != null) {
      final logo =
          _currencyReceiveConfig?.logo ?? receiveCurrencyInfo?.logo ?? '';
      final fullName = _currencyReceiveConfig?.fullName ??
          receiveCurrencyInfo?.fullName ??
          '';
      final currencyName = _currencyReceiveName;

      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: MSXJCNetWorkImage(
                  logo,
                  placeholderWidget:
                  SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    currencyName ?? '--',
                    style: context.font22().copyWith(
                        fontWeight: MSXFontWeightXT.bold,
                        color: context.cvColors().textFirst),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    fullName,
                    style: context.h3().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: context.cvColors().textFirst),
                  ),
                ],
              ),
            ],
          ),
          _sitesWidget(context),
        ],
      );
    } else {
      return Row(
        children: [
          const SizedBox(
            height: 36,
            width: 140,
          ).intoShimmer(context, themeMode: ThemeMode.dark),
        ],
      );
    }
  }

  Widget _sitesWidget(BuildContext context) {
    final m = model;
    if (m != null) {
      List<Widget> siteWidgets = [];
      final website = m.website;
      if (website != null && website.isNotEmpty) {
        siteWidgets.add(
            _siteWidget(context, type: MSXJCSiteType.officialSite, url: website));
      }
      final whitepaper = m.whitepaper;
      if (whitepaper != null && whitepaper.isNotEmpty) {
        siteWidgets.add(_siteWidget(context,
            type: MSXJCSiteType.whitePaperSite, url: whitepaper));
      }
      final regulationSite = m.regulationSite;
      if (regulationSite != null && regulationSite.isNotEmpty) {
        siteWidgets.add(_siteWidget(context,
            type: MSXJCSiteType.regulationSite, url: regulationSite));
      }
      return Offstage(
        offstage: (website == null || website.isEmpty) &&
            (whitepaper == null || whitepaper.isEmpty) &&
            (regulationSite == null || regulationSite.isEmpty),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: siteWidgets,
          ),
        ),
      );
    } else {
      return Row(
        children: [
          const SizedBox(
            height: 24,
            width: 200,
          ).intoShimmer(context, themeMode: ThemeMode.dark),
        ],
      );
    }
  }

  Widget _siteWidget(BuildContext context,
      {required MSXJCSiteType type, required String url}) {
    return InkWell(
      onTap: () async {
        pushToWebView(url: url);
      },
      child: Container(
        height: 28,
        width: 28,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(child: SvgPicture.asset(type.launchpadIcon, height: 16)),
      ),
    );
  }

  Widget _launchpadDataWidget(BuildContext context) {
    final currencyPayName = _currencyPayName;
    final currencyPayPrecision = _currencyPayPrecision;
    final currencyReceiveName = _currencyReceiveName;
    final currencyReceivePrecision = _currencyReceivePrecision;
    // 是否为空投
    final isAirDrop = _isAirDrop;
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Visibility(
            visible: !isAirDrop,
            child: _titleValueWidget(context,
                title: context.l10n().subscription_price,
                value:
                    '1 $currencyReceiveName = ${model?.price?.toDecimalString(scale: currencyPayPrecision, mode: MSXRoundingMode.ceil) ?? '--'} $currencyPayName'),
          ),
          Visibility(visible: !isAirDrop, child: const SizedBox(height: 16)),
          _titleValueWidget(context,
              title: isAirDrop
                  ? context.l10n().total_airdrop_amount
                  : context.l10n().total_issuance_amount,
              value:
                  '${model?.totals?.toDecimalString(scale: currencyReceivePrecision, mode: MSXRoundingMode.floor) ?? '--'} $currencyReceiveName'),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Visibility(
            visible: !isAirDrop,
            child: _titleValueWidget(context,
                title: context.l10n().min_subscription_amount,
                value:
                    '${model?.minMoney?.toDecimalString(scale: currencyPayPrecision, mode: MSXRoundingMode.ceil) ?? '--'} $currencyPayName',
                crossAxisAlignment: CrossAxisAlignment.end),
          ),
          Visibility(visible: !isAirDrop, child: const SizedBox(height: 16)),
          _titleValueWidget(context,
              title: isAirDrop
                  ? context.l10n().max_receive_amount
                  : context.l10n().max_subscription_amount,
              value: isAirDrop
                  ? model?.quotaType == 2
                      ? context.l10n().infinite
                      : '${model?.quota?.toDecimalString(scale: currencyReceivePrecision, mode: MSXRoundingMode.floor) ?? '--'} $currencyReceiveName'
                  : model?.quotaType == 2
                      ? context.l10n().infinite
                      : '${model?.quota?.toDecimalString(scale: currencyPayPrecision, mode: MSXRoundingMode.floor) ?? '--'} $currencyPayName',
              crossAxisAlignment: CrossAxisAlignment.end),
        ]),
      ]),
    );
  }

  Widget _titleValueWidget(BuildContext context,
      {required String title,
      String? value,
      Widget? valueWidget,
      CrossAxisAlignment? crossAxisAlignment}) {
    return Column(
      crossAxisAlignment: crossAxisAlignment ?? CrossAxisAlignment.start,
      children: [
        Text(
          title,
          overflow: TextOverflow.ellipsis,
          style: context
              .font12()
              .copyWith(color: context.cvColors().textDisable),
        ),
        const SizedBox(height: 4),
        valueWidget ??
            Text(
              value ?? '-',
              textDirection: TextDirection.ltr,
              style: context.h3().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.medium),
            ),
      ],
    );
  }

  Widget _shimmerDataWidget(BuildContext context) {
    return Column(
      children: [
        _shimmerRowWidget(context),
        const SizedBox(height: 12),
        _shimmerRowWidget(context),
        const SizedBox(height: 12),
        _shimmerRowWidget(context),
        const SizedBox(height: 12),
        _shimmerRowWidget(context),
        const SizedBox(height: 12),
        _shimmerRowWidget(context),
        const SizedBox(height: 12),
        _shimmerRowWidget(context),
        const SizedBox(height: 12),
        Container(
          height: 8,
        ).intoShimmer(context, themeMode: ThemeMode.dark),
      ],
    );
  }

  Widget _shimmerRowWidget(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: (50 + Random().nextInt(51)).toDouble(),
          height: 12,
        ).intoShimmer(context, themeMode: ThemeMode.dark),
        SizedBox(
          width: (50 + Random().nextInt(51)).toDouble(),
          height: 12,
        ).intoShimmer(context, themeMode: ThemeMode.dark),
      ],
    );
  }
}

enum MSXJCSiteType {
  whitePaperSite, // 白皮书
  officialSite, // 官网
  regulationSite; // 规则

  String title(BuildContext context) {
    switch (this) {
      case MSXJCSiteType.whitePaperSite:
        return context.l10n().white_paper;
      case MSXJCSiteType.officialSite:
        return context.l10n().website;
      case MSXJCSiteType.regulationSite:
        return context.l10n().jc_rule;
    }
  }

  String get launchpadIcon {
    switch (this) {
      case MSXJCSiteType.whitePaperSite:
        return MsximageAsset.assetSvgMsxJcWhitepaper;
      case MSXJCSiteType.officialSite:
        return MsximageAsset.assetSvgMsxJcWebsite;
      case MSXJCSiteType.regulationSite:
        return MsximageAsset.assetSvgMsxFinanceJcRule;
    }
  }
}
