import 'dart:math';

import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';

extension MSXFinanceProductGroupEX on MSXFinanceProductGroup {
  double get maxYearRate {
    double max = 0;
    for (var collection in productCollections) {
      for (var p in collection.financialProducts) {
        if (p.maxYearRate > max) {
          max = p.maxYearRate;
        }
      }
    }
    return max;
  }

  List<MSXFinancialProduct> get allProducts {
    List<MSXFinancialProduct> list = [];
    for (var collection in productCollections) {
      for (var p in collection.financialProducts) {
        list.add(p);
      }
    }
    return list;
  }
}

extension MSXFinancialProductEX on MSXFinancialProduct {
  // 是否为云算力
  bool get isHashRate {
    return MSXJCFinanceCategoryType.HASH_RATE == categoryType;
  }

  // 是否为新手产品
  bool get isNewbie {
    return noviceExclusive == true;
  }

  // 标签列表：systemTag字符串以逗号连接
  List<String> get tagList {
    return systemTag.split(',');
  }

  // 是否为热门
  bool get isHot {
    return tagList.contains("HOT");
  }

  // 是否为VIP尊享
  bool get isVipEnjoy {
    return tagList.contains("VIP_EXCLUSIVE");
  }

  // 是否为尊享
  bool get isEnjoy {
    return tagList.contains("EXCLUSIVE");
  }

  // 是否为分级收益
  bool get isGrading {
    return profitType == "GRADING";
  }

  // 剩余可投是无限
  bool get isInfinitySurplus {
    return individualCap == -1 && totalQuota == -1;
  }

  // 产品类别（大类型）
  MSXJCFinanceCategoryType? get categoryType {
    return MSXJCFinanceCategoryType.fromValue(category);
  }

  // 产品类型
  MSXJCFinanceProductType? get type {
    return MSXJCFinanceProductType.fromValue(productType);
  }

  // 产品状态
  MSXJCNewCoinMineType? get status {
    return MSXJCNewCoinMineType.fromValue(financeProductStatus);
  }

  // 获取收益模式
  String getInterestType(BuildContext context) {
    // 数字 0-每日派息， 1-复投，2 到期派息。
    switch (interestType) {
      case 0:
        return context.l10n().daily_dividend_distribution;
      case 1:
        return context.l10n().daily_compounding; //每日复利
      case 2:
        return context.l10n().finance_onetime_dividends;
      default:
        return interestType.toString();
    }
  }

  // 获取收益模式的int类型
  int getInterestTypeInt() {
    return interestType.toInt();
  }

  // 获取收益模式点击说明
  String getInterestTypeDesc(BuildContext context) {
    // 数字 0-每日派息， 1-复投，2 到期派息。
    switch (interestType) {
      case 0:
        return context.l10n().daily_dividend_distribution_tips;
      case 1:
        return context.l10n().finance_daily_compounding;
      case 2:
        return context.l10n().finance_onetime_dividends_desc;
      default:
        return interestType.toString();
    }
  }

  // 仅有一个product的group
  MSXFinanceProductGroup singleGroup() {
    final financialProducts = [this];
    final productCollections = [
      MSXProductCollection(
          category: category, financialProducts: financialProducts)
    ];
    final group = MSXFinanceProductGroup(
        groupTag: currency, productCollections: productCollections);
    return group;
  }

  Decimal _mathHashYearRate({required num dailyCount}) {
    // 云算力的参考年化是一个区间
    // 最小收益率/最大收益率={【日最小/最大产量*（1-管理费率）*收益币种价格/产品总量（份）】/（产品价格*申购币种价格/产品期限）}-1
    final currencyConvertMap = kGlobalRef.read(currencyConvertMapProvider);
    if (currencyConvertMap?.containsKey(interestCurrency) == false) {
      return 0.decimal;
    }
    // 收益币种价格
    Map interestCurrencyMap = currencyConvertMap?[interestCurrency];
    Decimal interestPrice = (interestCurrencyMap["usd"] as String).decimal;
    // 申购币种价格
    Map? currencyMap = currencyConvertMap?[currency];
    Decimal coinPrice = (currencyMap?["usd"] as String?)?.decimal ?? 0.decimal;

    final a = dailyCount.decimal *
            (1.decimal - (managementFee / 100).decimal) *
            interestPrice |
        totalQuota.decimal;
    final b = productPrice.decimal * coinPrice | duration.decimal;
    final res = (a | b) - 1.decimal;
    return res * 100.decimal;
  }

  // 年化率
  String? yearRate({bool? onlyMax}) {
    if (categoryType == MSXJCFinanceCategoryType.HASH_RATE) {
      final min =
          _mathHashYearRate(dailyCount: dailyMinOutput).scaleString(digits: 2);
      final max =
          _mathHashYearRate(dailyCount: dailyMaxOutput).scaleString(digits: 2);
      if (onlyMax == true) {
        return max;
      }
      return "$min~$max";
    }
    if (type == MSXJCFinanceProductType.LAUNCH_POOL) {
      final currencyConvertMap = kGlobalRef.read(currencyConvertMapProvider);
      final annualization = MSXJCPledgeMineMath.getAnnualization(
          productsItem: MSXJCFinancialProductsItem.fromJson(toMap()),
          currencyConvertMap: currencyConvertMap);
      return annualization.decimal.scaleString(digits: 2);
    }
    if (type == MSXJCFinanceProductType.SHARK_FIN) {
      final list = externalApy?.map((e) => e.value?.toDouble() ?? 0).toList();
      String yearRate = list?.max.decimal.scaleString(digits: 2) ?? "0.00";
      return yearRate;
    }
    // 年化率
    final list = apyList ?? [];
    if (list.isEmpty) {
      return "--";
    }
    double yearRate = list.map((e) => e.annualized).toList().max;
    return yearRate.decimal.scaleString(digits: 2);
  }

  //定期的最大年化利率
  double yearRateSaving({bool? onlyMax}) {
    // 年化率
    final list = apyList ?? [];
    if (list.isEmpty) {
      return 0.0;
    }
    double yearRate = list.map((e) => e.annualized).toList().max;
    return yearRate;
    // return yearRate.decimal.scaleString(digits: 2);
  }

  // 最大年化率
  double get maxYearRate {
    final value = apyList?.map((e) => e.annualized).toList().max;
    return value ?? 0;
  }

  // 最小年化率
  double get minYearRate {
    final value = apyList?.map((e) => e.annualized).toList().min;
    return value ?? 0;
  }

  // 获取数量参考年化(范围)
  String getYearRateRange() {
    final min = minYearRate.decimal;
    Decimal max = maxYearRate.decimal;
    final minText = min.scaleString(digits: 2);
    final maxText = max.scaleString(digits: 2);
    return max > min ? "$minText%～$maxText%" : "$minText%";
  }

  // 计算预计总收益
  Decimal _mathDayIncome({
    required Decimal amounts,
    required Decimal yearRate,
  }) {
    // 参考年化 = 接口当前最新年化
    // 每日派息： 预计总收益 = 输入金额*参考年化/365 * 期限
    // 每日复利： 预计总收益 = 输入金额*（1+参考年化/365）^期限 - 输入金额
    Decimal dayIncome;
    if (interestReinvest != true) {
      dayIncome = (amounts * yearRate | 365.decimal) * duration.decimal;
    } else {
      final days =
          type == MSXJCFinanceProductType.DEMAND_SAVING ? 1 : duration.toInt();
      final a = 1.decimal + (yearRate | 365.decimal);
      final b = pow(a.toDouble(), days);
      dayIncome = amounts * b.decimal - amounts;
    }
    dayIncome = MSXDecimalEx.max(0.decimal, dayIncome);
    return dayIncome;
  }

  // 按分级计算总收益
  Decimal sumLevelDayIncome({
    required Decimal inputAmounts,
    required Decimal positionAmounts,
  }) {
    final amounts = inputAmounts + positionAmounts;
    Decimal totalIncome = 0.decimal;
    final list = apyList ?? [];

    Decimal mathQty = 0.decimal;

    for (var i = list.length - 1; i >= 0; i--) {
      MSXApyList apy = list[i];
      final rate = (apy.annualized / 100).decimal;
      final start = i == 0 ? 0.decimal : list[i - 1].level.decimal;
      // final end = apy.level.decimal;

      // 计算分级的数量
      Decimal diff = 0.decimal;
      if (apy.level == -1) {
        diff = MSXDecimalEx.min(amounts - start, inputAmounts - mathQty);
      } else {
        diff = MSXDecimalEx.min(amounts - start, inputAmounts - mathQty);
      }

      if (diff > 0.decimal && mathQty < inputAmounts) {
        mathQty += diff;
        final income = _mathDayIncome(amounts: diff, yearRate: rate);
        totalIncome += income;
      }
    }
    return totalIncome;
  }

  // 获取倒计时时间戳
  // 只有限时抢购/新币挖矿/云算力有倒计时
  // 限时抢购:预热中显示产品开始申购倒计时;申购中显示申购结束倒计时
  // 新币挖矿:预热中显示开始预申购倒计时;预申购显示产品开始倒计时;运行中显示产品结束倒计时
  // 云算力:预热中显示产品开始申购倒计时;申购中显示认购结束倒计时
  int? get countdownTime {
    int? time;
    switch (type) {
      case MSXJCFinanceProductType.RUSH:
        if (status == MSXJCNewCoinMineType.SUBSCRIBING) {
          time = subscribeEndTime.toInt();
        } else if (status == MSXJCNewCoinMineType.WARMING) {
          time = subscribeStartTime.toInt();
        }
        break;
      case MSXJCFinanceProductType.LAUNCH_POOL:
        if (status == MSXJCNewCoinMineType.PRE_SUBSCRIBING) {
          time = subscribeStartTime.toInt();
        } else if (status == MSXJCNewCoinMineType.ONGOING) {
          time = subscribeEndTime.toInt();
        } else if (status == MSXJCNewCoinMineType.WARMING) {
          time = workStartTime.toInt();
        }
        break;
      case MSXJCFinanceProductType.HASH_RATE:
        if (status == MSXJCNewCoinMineType.SUBSCRIBING) {
          time = subscribeEndTime.toInt();
        } else if (status == MSXJCNewCoinMineType.WARMING) {
          time = subscribeStartTime.toInt();
        }
        break;
      default:
    }
    return time;
  }

  // 是否售罄
  // 抢购/新币挖矿产品,当产品剩余可申购金额小于产品最小申购金额时,就显示为"售罄"置灰
  bool get isSellout {
    final a = totalQuota.decimal - subscribed.decimal;
    if (totalQuota == -1) {
      return false;
    }
    if (a <= 0.decimal) {
      return true;
    }
    if (a < singleMin.decimal) {
      return true;
    }
    return false;
  }

  // 是否可以申购
  bool isCanBuy() {
    final product = this;
    if (product.isNewbie && kGlobalRef.read(isNotNewUserProvider) == true) {
      return false;
    }
    final p = product;
    if (p.available == false) {
      return false;
    }

    final status = product.status;
    if (status == MSXJCNewCoinMineType.PENDING ||
        status == MSXJCNewCoinMineType.WARMING ||
        status == MSXJCNewCoinMineType.CLOSED) {
      return false;
    }
    if (categoryType == MSXJCFinanceCategoryType.HASH_RATE) {
      // 云算力 只有申购中  才能申购
      return status == MSXJCNewCoinMineType.SUBSCRIBING;
    }
    // final subscribed = p.subscribed.toDouble();
    // final totalQuota = p.totalQuota.toDouble();
    // 进度条显示当前池子质押申购比例，下面显示“已申购数量/总可
    // -申购数量”，当池子申购总量被全部申购完时，按键变为"售罄”
    // double progressBarValue = subscribed / totalQuota;
    // if (progressBarValue >= 1) {
    //   return false;
    // }
    // 抢购产品申购时间是否结束
    final endDate =
        DateTime.fromMillisecondsSinceEpoch(product.subscribeEndTime.toInt());
    if (product.type == MSXJCFinanceProductType.RUSH &&
        endDate.isBefore(DateTime.now())) {
      return false;
    }
    return true;
  }

  // 不可购买的提示
  String? getValidTips(BuildContext context) {
    final product = this;
    if (product.isNewbie && kGlobalRef.read(isNotNewUserProvider) == true) {
      return context.l10n().newbie_only_tips;
    }
    // 已售罄
    if (product.isSellout) {
      return context.l10n().sell_out_tips;
    }
    // 未开始
    final status = product.status;
    if (status == MSXJCNewCoinMineType.WARMING) {
      return context.l10n().purchase_not_start_tips;
    }
    // 已结束
    if (status == MSXJCNewCoinMineType.CLOSED) {
      return context.l10n().purchase_closed_tips;
    }
    // 抢购产品申购时间是否结束
    final endDate =
        DateTime.fromMillisecondsSinceEpoch(product.subscribeEndTime.toInt());
    if (product.type == MSXJCFinanceProductType.RUSH &&
        endDate.isBefore(DateTime.now())) {
      return context.l10n().purchase_closed_tips;
    }
    // 云算力额外判断
    if (categoryType == MSXJCFinanceCategoryType.HASH_RATE) {
      if (status == MSXJCNewCoinMineType.PENDING ||
          status == MSXJCNewCoinMineType.ONGOING) {
        return context.l10n().purchase_closed_tips;
      }
    }
    return null;
  }

  //! 云算力的产品名称，如果后台只配置了部分语言，前端显示产品名称的地方，没配置的语言默认显示英文名称文案（目前是直接空的）
  String? getProductName() {
    final language = MSXAppInfoManager().getJCLang();
    var name =
        productNames?.firstWhereOrNull((e) => e.language == language)?.name;
    if (name.isNullOrEmpty) {
      name = productNames?.firstWhereOrNull((e) => e.language == "en")?.name;
    }
    return name;
  }
}
