import 'dart:math' as math;

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCoinIntroductionController extends ChangeNotifier {
  /// 币种
  String? coin;

  /// 更新数据
  updateCurrency({required String currency,}) {
    coin = currency;
    notifyListeners();
  }

  @override
  void dispose() {
    coin = null;
    super.dispose();
  }
}

class MSXCoinIntroductionModel {
  // image
  String? image;

  // 币种简称
  String? currencyName;

  // 币种id
  String? currencyId;

  // 币种全称
  String? currencyFullName;

  // 市值排名
  String? marketRank;

  // 市值
  String? marketCap;

  // 市值优势
  String? marketAdvantage;

  // 流通量/总市值
  String? volDivMarket;

  // 总供应量
  String? totalSupply;

  // 最大供应量
  String? maxSupply;

  // 完全摊薄估值
  String? fullyDilutedValuation;

  // 历史最高价
  String? highAllTime;

  // 历史最低价
  String? lowAllTime;

  // 币种详情
  String? desc;

  // 发布时间
  int? publishTime;

  // 流通总量
  String? circulatingSupply;

  // 众筹价格
  String? fundingPrice;

  // 白皮书
  String? whitePaperLink;

  // 官网
  String? websiteLink;

  // 区块查询
  String? blockLink;

  // etf
  /// 市场
  String? symbol;

  /// 跟踪标的名称
  String? baseCurrency;

  /// 最大杠杆倍数
  int? maxLeverage;

  /// 初始的净值
  String? initialNetWorth;

  /// 最新的净值
  String? latestNetWorth;

  /// 管率费率
  String? managementRate;

  /// LONG 看多 SHORT 看空
  MSXLongShortDirection? direction;

  MSXCoinIntroductionModel({
    this.image,
    this.currencyName,
    this.currencyId,
    this.currencyFullName,
    this.marketRank,
    this.marketCap,
    this.marketAdvantage,
    this.volDivMarket,
    this.totalSupply,
    this.maxSupply,
    this.fullyDilutedValuation,
    this.highAllTime,
    this.lowAllTime,
    this.desc,
    this.publishTime,
    this.circulatingSupply,
    this.fundingPrice,
    this.whitePaperLink,
    this.websiteLink,
    this.blockLink,
    this.symbol,
    this.baseCurrency,
    this.maxLeverage,
    this.initialNetWorth,
    this.latestNetWorth,
    this.managementRate,
    this.direction,
  });

  static Future<MSXCoinIntroductionModel?> fromOverview(
      {MSXCurrencyOverview? overview}) async {
    if (overview != null) {

      final unit = MSXConvertRepository().getLegalTenderUnit();

      final image = overview.image;
      final currencyName = overview.currencyName;
      final currencyId = overview.currencyId;
      final currencyFullName = overview.currencyFullName;
      final marketRank = overview.marketRank?.toString();

      final sourceMarketCap = overview.marketCap;
      String? marketCap;
      if (sourceMarketCap != null) {
        var amount = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: 'usd',
            amount: sourceMarketCap,
            fiat: MSXConvertRepository().currency);

        if (amount != null) {
          marketCap = '$unit$amount';
        }
      }

      final sourceMarketAdvantage = overview.marketAdvantage;
      var marketAdvantage = overview.marketAdvantage;
      if (sourceMarketAdvantage != null) {
        final advantage = sourceMarketAdvantage.substring(
            0, sourceMarketAdvantage.length - 1);
        marketAdvantage = '${advantage.toDecimalString()}%';
      }

      final volDivMarket = overview.volDivMarket;
      final totalSupply = overview.totalSupply;
      final maxSupply = overview.maxSupply;
      final sourceFullyDilutedValuation = overview.fullyDilutedValuation;
      final circulatingSupply = overview.circulatingSupply;
      String? fullyDilutedValuation;
      if (sourceFullyDilutedValuation != null) {
        var amount = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: 'usd',
            amount: sourceFullyDilutedValuation,
            fiat: MSXConvertRepository().currency);

        if (amount != null) {
          fullyDilutedValuation = '$unit$amount';
        }
      }

      final sourceHighAllTime = overview.highAllTime;
      String? highAllTime;
      if (sourceHighAllTime != null) {
        var amount = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: 'usd',
            amount: sourceHighAllTime,
            fiat: MSXConvertRepository().currency);

        if (amount != null) {
          highAllTime = '$unit$amount';
        }
      }

      final sourceLowAllTime = overview.lowAllTime;
      String? lowAllTime;
      if (sourceLowAllTime != null) {
        var amount = MSXAssistPriceRepository().calculateConvertPriceSting(
            coin: 'usd',
            amount: sourceLowAllTime,
            fiat: MSXConvertRepository().currency);

        if (amount != null) {
          lowAllTime = '$unit$amount';
        }
      }

      return MSXCoinIntroductionModel(
        image: image,
        currencyName: currencyName,
        currencyId: currencyId,
        currencyFullName: currencyFullName,
        marketRank: marketRank,
        marketCap: marketCap,
        marketAdvantage: marketAdvantage,
        circulatingSupply: circulatingSupply,
        volDivMarket: volDivMarket,
        totalSupply: totalSupply,
        maxSupply: maxSupply,
        fullyDilutedValuation: fullyDilutedValuation,
        highAllTime: highAllTime,
        lowAllTime: lowAllTime,
        desc: overview.desc,
      );
    } else {
      return null;
    }
  }

  MSXCoinIntroductionModel.fromInfo(MSXCurrencyInfo info) {
    currencyFullName = info.fullName;
    publishTime = info.publishTime;
    totalSupply = info.totalSupply.toString();
    circulatingSupply = info.circulatingSupply.toString();
    fundingPrice = info.fundingPrice;
    whitePaperLink = info.whitePaperLink;
    websiteLink = info.websiteLink;
    blockLink = info.blockLink;
    desc = info.introduction;
  }

  MSXCoinIntroductionModel.fromEtfConfig(MSXETFMarketConfig config) {
    symbol = config.symbol;
    baseCurrency = config.baseCurrency;
    maxLeverage = config.maxLeverage;
    initialNetWorth = config.initialNetWorth;
    latestNetWorth = config.latestNetWorth;
    final rate = config.managementRate?.toDouble();
    if (rate != null) {
      managementRate = numToPercentValueNoScale(rate);
    }
    direction = config.direction;
    desc = config.instruction;
  }

  MSXCoinIntroductionModel copyWith({
    String? image,
    String? currencyName,
    String? currencyId,
    String? currencyFullName,
    String? marketRank,
    String? marketCap,
    String? marketAdvantage,
    String? volDivMarket,
    String? totalSupply,
    String? maxSupply,
    String? fullyDilutedValuation,
    String? highAllTime,
    String? lowAllTime,
    String? desc,
    int? publishTime,
    String? circulatingSupply,
    String? fundingPrice,
    String? whitePaperLink,
    String? websiteLink,
    String? blockLink,
    String? symbol,
    String? baseCurrency,
    int? maxLeverage,
    String? initialNetWorth,
    String? latestNetWorth,
    String? managementRate,
    MSXLongShortDirection? direction,
  }) {
    return MSXCoinIntroductionModel(
      image: image ?? this.image,
      currencyName: currencyName ?? this.currencyName,
      currencyId: currencyId ?? this.currencyId,
      currencyFullName: currencyFullName ?? this.currencyFullName,
      marketRank: marketRank ?? this.marketRank,
      marketCap: marketCap ?? this.marketCap,
      marketAdvantage: marketAdvantage ?? this.marketAdvantage,
      volDivMarket: volDivMarket ?? this.volDivMarket,
      totalSupply: totalSupply ?? this.totalSupply,
      maxSupply: maxSupply ?? this.maxSupply,
      fullyDilutedValuation:
          fullyDilutedValuation ?? this.fullyDilutedValuation,
      highAllTime: highAllTime ?? this.highAllTime,
      lowAllTime: lowAllTime ?? this.lowAllTime,
      desc: desc ?? this.desc,
      publishTime: publishTime ?? this.publishTime,
      circulatingSupply: circulatingSupply ?? this.circulatingSupply,
      fundingPrice: fundingPrice ?? this.fundingPrice,
      whitePaperLink: whitePaperLink ?? this.whitePaperLink,
      websiteLink: websiteLink ?? this.websiteLink,
      blockLink: blockLink ?? this.blockLink,
      symbol: symbol ?? this.symbol,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      maxLeverage: maxLeverage ?? this.maxLeverage,
      initialNetWorth: initialNetWorth ?? this.initialNetWorth,
      latestNetWorth: latestNetWorth ?? this.latestNetWorth,
      managementRate: managementRate ?? this.managementRate,
      direction: direction ?? this.direction,
    );
  }
}

enum MSXCoinInfoType {
  /// jc设置
  byNative,

  /// Coingecko网站收录
  byCoingecko,

}

class MSXCoinIntroductionPage extends StatefulWidget {
  const MSXCoinIntroductionPage(
      {super.key,
      required this.coin,
      this.controller});

  /// 币种
  final String coin;

  final MSXCoinIntroductionController? controller;

  @override
  State<MSXCoinIntroductionPage> createState() => MSXCoinIntroductionPageState();
}

class MSXCoinIntroductionPageState extends State<MSXCoinIntroductionPage> {

  MSXCurrencyOverview? currencyOverview;
  MSXCurrencyInfo? currencyInfo;

  MSXCoinInfoType _type = MSXCoinInfoType.byNative;

  bool _isShowMore = false;

  String? _coinLogo;
  late String _currencyName;

  late String _currency;

  @override
  void initState() {
    super.initState();
    _updateCoin(coin: widget.coin,);
    widget.controller?.addListener(() {
      final coin = widget.controller?.coin;
      if (coin != null) {
        _updateCoin(coin: coin,);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (_type) {
      case MSXCoinInfoType.byNative:
        body = _nativeWidget(context);
        break;
      case MSXCoinInfoType.byCoingecko:
        body = _coingeckoWidget(context);
        break;
    }

    return MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: body,
      ),
    );
  }

  void _updateCoin({required String coin,}) {
    _currency = coin;
    currencyOverview = null;
    currencyInfo = null;
    _loadData();
    _getCoinName();
  }

  void _loadData() {
    if (_currency == '-') {
      return;
    }
    MSXSpotRepository().currencySupported(currency: _currency).then((value) {
      if (value == true) {
        MSXSpotRepository().currencyOverview(currency: _currency).then((value) {

          if (mounted) {
            setState(() {
              _type = MSXCoinInfoType.byCoingecko;
              currencyOverview = value;
            });
          }

        }).onError((error, stackTrace) {
          logger.e(error.toString());
        });
      } else {
        MSXSpotRepository().getCurrencyInfo(currency: _currency).then((value) {
          if (mounted) {
            setState(() {
              _type = MSXCoinInfoType.byNative;
              currencyInfo = value;
            });
          }
        }).onError((error, stackTrace) {
        });
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
    final config =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: _currency);
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      setState(() {
        _coinLogo = config?.logo;
      });
    });
  }

  void _getCoinName() {
    final config =
        MSXCurrencyConfigRepository().getCurrencyConfig(currency: _currency);
    var displayName = config?.displayName;
    if (displayName != null) {
      _currencyName = displayName;
    } else {
      _currencyName = _currency.toUpperCase();
    }
  }

  Widget _nativeWidget(BuildContext context) {
    return Column(
      children: [
        _coinNameWidget(context),
        const SizedBox(height: 16),
        _coinInfoWidget(context),
        const SizedBox(height: 30),
        Offstage(
            offstage: currencyInfo?.introduction == null || currencyInfo?.introduction == '',
            child: _coinIntroductionWidget(context)),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _coingeckoWidget(BuildContext context) {
    return Column(
      children: [
        _coinNameWidget(context),
        const SizedBox(height: 20),
        _coinOverviewWidget(context),
        const SizedBox(height: 26),
        // _coinResourceWidget(context),
        // const SizedBox(height: 30),
        Offstage(
            offstage: currencyOverview?.desc == null || currencyOverview?.desc == '',
            child: _coinDescriptionWidget(context)),
        const SizedBox(height: 30),
        // _coinSocialMediaWidget(context),
        // const SizedBox(height: 30),
      ],
    );
  }

  Widget _coinNameWidget(BuildContext context) {

    return Align(
      alignment: Alignment.centerLeft,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 24,
          height: 24,
          child: MSXJCNetWorkImage(
            _coinLogo ?? '',
            placeholderWidget: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _currencyName,
          style: context.cvColors().textFirst.s16W600,
        ),
      ]),
    );
  }

  Widget _coinOverviewWidget(BuildContext context) {
    bool isLoading = currencyOverview == null;

    final unit = MSXConvertRepository().getLegalTenderUnit();
    var marketCapAmount = MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: 'usd',
        amount: currencyOverview?.marketCap ?? '0',
        isNeedGroupSeparator: false,
        fiat: MSXConvertRepository().currency);

    var fullyDilutedValuationAmount = MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: 'usd',
        amount: currencyOverview?.fullyDilutedValuation ?? '0',
        isNeedGroupSeparator: false,
        fiat: MSXConvertRepository().currency);

    return Column(mainAxisSize: MainAxisSize.min, children: [
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_introduction_market_rank,
          value: (currencyOverview?.marketRank != null) ? 'No.${currencyOverview?.marketRank}' : '--', valueColor: context.cvColors().main),
      const SizedBox(height: 24),
      _rowItem(context,
          isLoading: isLoading,
          prefix: '\$',
          title: context.l10n().k_line_introduction_market_cap,
          value: currencyOverview?.marketCap?.toAbbreviationString(context)),
      const SizedBox(height: 2,),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('$unit${marketCapAmount?.toAbbreviationString(context)}', style: context.cvColors().textThird.s12W400,),
        ],
      ),
      const SizedBox(height: 12),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_introduction_market_advantage,
          value: currencyOverview?.marketAdvantage),
      const SizedBox(height: 24),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_introduction_vol,
          value: currencyOverview?.circulatingSupply?.toAbbreviationString(context)),
      const SizedBox(height: 24),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_introduction_total_supply,
          value: currencyOverview?.totalSupply?.toAbbreviationString(context)),
      const SizedBox(height: 24),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_introduction_max_supply,
          value: currencyOverview?.maxSupply?.toAbbreviationString(context)),
      const SizedBox(height: 24),
      _rowItem(context,
          isLoading: isLoading,
          prefix: '\$',
          title: context.l10n().k_line_introduction_full_diluted_valuation,
          value: currencyOverview?.fullyDilutedValuation?.toAbbreviationString(context)),
      const SizedBox(height: 2,),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('$unit${fullyDilutedValuationAmount?.toAbbreviationString(context)}', style: context.cvColors().textThird.s12W400,),
        ],
      ),
      const SizedBox(height: 12),
      _rowItem(context,
          isLoading: isLoading,
          prefix: '\$',
          title: context.l10n().k_line_introduction_high_all_time,
          value: currencyOverview?.highAllTime),
      const SizedBox(height: 24),
      _rowItem(context,
          isLoading: isLoading,
          prefix: '\$',
          title: context.l10n().k_line_introduction_low_all_time,
          value: currencyOverview?.lowAllTime),
    ]);
  }

  Widget _coinInfoWidget(BuildContext context) {
    bool isLoading = currencyInfo == null;
    final publishTime = currencyInfo?.publishTime;
    String? time;
    if (publishTime != null) {
      time = DateFormat('yyyy-MM-dd HH:mm')
          .format(DateTime.fromMillisecondsSinceEpoch(publishTime));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_coin_issue_time,
          value: time),
      const SizedBox(height: 16),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_coin_total_supply,
          value: currencyInfo?.totalSupply?.toAbbreviationString()),
      const SizedBox(height: 16),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_coin_total_circulation,
          value: currencyInfo?.circulatingSupply?.toAbbreviationString()),
      const SizedBox(height: 16),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_coin_crowdfunding_price,
          value: currencyInfo?.fundingPrice?.toDecimalString()),
      const SizedBox(height: 16),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_coin_white_paper,
          value: currencyInfo?.whitePaperLink,
          valueColor: context.cvColors().linkClick,
          isLink: true),
      const SizedBox(height: 16),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_coin_website,
          value: currencyInfo?.websiteLink,
          isLink: true,
          valueColor: context.cvColors().linkClick,
      ),
      const SizedBox(height: 16),
      _rowItem(context,
          isLoading: isLoading,
          title: context.l10n().k_line_coin_block_query,
          value: currencyInfo?.blockLink,
          valueColor: context.cvColors().linkClick,
          isLink: true),
    ]);
  }

  Widget _coinDescriptionWidget(BuildContext context) {
    final desc = currencyOverview?.desc ?? '';
    final sections = desc.split('</p>');

    String html;
    bool canExpanded = false;
    if (sections.length > 2) {
      canExpanded = true;
      if (_isShowMore) {
        html = desc;
      } else {
        html = '${sections[0]}</p>${sections[1]}...</p>';
      }
    } else {
      canExpanded = false;
      html = desc;
    }

    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context
                .l10n()
                .k_line_introduction_regarding
                .format([_currencyName]),
            style: context.cvColors().textFirst.s16W600,
          ),
          const SizedBox(height: 16),
          Html(
            data: html,
            style: {
              "body": Style(
                color: context.cvColors().textFirst,
                fontSize: FontSize(12),
                fontWeight: FontWeight.w400,
                lineHeight: const LineHeight(1.4),
                margin: Margins.zero,
                padding: HtmlPaddings.zero,
              ),
              "a": Style(
                color: context.cvColors().main,
                textDecoration: TextDecoration.none,
              ),
            },
            onLinkTap: (url, attributes, element) {
              if (url != null) {
                MSXStarterRepository().launchURL(url);
              }
            },
          ),
          const SizedBox(height: 12),
          Offstage(
            offstage: !canExpanded,
            child: InkWell(
              onTap: () {
                setState(() {
                  _isShowMore = !_isShowMore;
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isShowMore
                        ? context.l10n().k_line_introduction_shrink_view
                        : context.l10n().k_line_introduction_view_more,
                    style:
                        context.h4().copyWith(color: context.cvColors().main),
                  ),
                  const SizedBox(width: 4),
                  Transform(
                    transform: _isShowMore
                        ? Matrix4.rotationX(math.pi)
                        : Matrix4.rotationX(0),
                    alignment: Alignment.center,
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxKShowMoreArrow,
                          noDark: true),
                      width: 8,
                      height: 8,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _coinIntroductionWidget(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context
                .l10n()
                .k_line_introduction_regarding
                .format([_currencyName]),
            style: context.h1(),
          ),
          const SizedBox(height: 12),
          Html(
            data: currencyOverview?.desc ?? '',
            style: {
              "body": Style(
                color: context.cvColors().textFirst,
                lineHeight: const LineHeight(1.4),
                fontSize: FontSize(16),
              ),
              "a": Style(
                color: context.cvColors().main,
                textDecoration: TextDecoration.none,
              ),
            },
            onLinkTap: (url, attributes, element) {
              if (url != null) {
                MSXStarterRepository().launchURL(url);
              }
            },
          )
        ],
      ),
    );
  }

  Widget _rowItem(
    BuildContext context, {
    required bool isLoading,
    required String title,
    String? value,
    String prefix = '',
    Color? valueColor,
    bool isLink = false,
  }) {
    Widget titleWidget = Text(
      title,
      style: context.cvColors().textFirst.s14W400,
    );
    String valueString = value == null ? '--' : '$prefix$value';
    // 白皮书/官网/区块查询等 URL 可能很长，必须限制在剩余宽度内省略，避免 Row 横向溢出
    Widget valueWidget = InkWell(
      onTap: () {
        if (isLink && value != null) {
          MSXStarterRepository().launchURL(value);
        }
      },
      child: Text(
        isLoading ? '----' : valueString,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.right,
        style: (valueColor ?? context.cvColors().textFirst).s14W500,
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        isLoading ? titleWidget.intoShimmer(context) : titleWidget,
        const SizedBox(width: 12),
        Flexible(
          child: isLoading ? valueWidget.intoShimmer(context) : valueWidget,
        ),
      ],
    );
  }
}
