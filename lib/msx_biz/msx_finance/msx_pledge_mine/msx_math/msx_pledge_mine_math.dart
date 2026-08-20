import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_smh_era_model.dart';

class MSXJCPledgeMineMath {
  // 获取进程
  static int getProcess({
    required MSXJCFinancialProductsItem? productsItem,
    required MSXJCNewCoinMineType financeProductStatus,
  }) {
    if (productsItem == null) {
      return 0;
    }

    /// 获取当前的时间戳
    final int nowTimestamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    // 申购起始时间,时间戳ms
    // int subscribeStartTime = productsItem.subscribeStartTime ?? 0;
    // 申购结束时间，时间戳ms
    // int subscribeEndTime = productsItem.subscribeStartTime ?? 0;
    // 开始运行时间，时间戳ms
    int workStartTime = productsItem.workStartTime ?? 0;
    // 结束运行时间，时间戳ms
    int workEndTime = productsItem.workEndTime ?? 0;
    int difference = 0;
    if (financeProductStatus == MSXJCNewCoinMineType.WARMING) {
      // 预热中 - 距预申购开始
      difference = 0;
    } else if (financeProductStatus == MSXJCNewCoinMineType.PRE_SUBSCRIBING) {
      // 预申购 - 距挖矿开始
      difference = 0;
    } else if (financeProductStatus == MSXJCNewCoinMineType.PENDING) {
      // 预申购 - 距挖矿开始
      difference = 0;
    } else if (financeProductStatus == MSXJCNewCoinMineType.ONGOING) {
      // 运行中

      difference = nowTimestamp - workStartTime;
    } else if (financeProductStatus == MSXJCNewCoinMineType.MINING) {
      // 挖矿中 - 距挖矿结束
      difference = nowTimestamp - workStartTime;
    } else if (financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
      // 已结束
      difference = nowTimestamp - workStartTime;
    } else {
      difference = 0;
    }
    if (difference <= 0) {
      return 0;
    }
    // 将时间戳转换为DateTime对象
    DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(difference);
    // 获取时间差，并转换为天数
    int days0 = dateTime.difference(DateTime(1970)).inDays;
    int days = (difference / 86400000).floor();
    final duration = productsItem.duration ?? 0;
    if (days > duration) {
      days = duration;
    }
    return days;
  }

  /// 获取倒计时的时间
  static int getSeconds({
    MSXJCFinancialProductsItem? productsItem,
  }) {
    if (productsItem == null) {
      return 0;
    }
    //
    MSXJCNewCoinMineType financeProductStatus =
        MSXJCNewCoinMineType.fromValue(productsItem.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    if (financeProductStatus == MSXJCNewCoinMineType.NONE) {
      return 0;
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType);
    if (productType == null) {
      return 0;
    }

    /// 获取当前的时间戳
    final int nowTimestamp = DateTime.now().millisecondsSinceEpoch;
    int count = 0;
    if (financeProductStatus == MSXJCNewCoinMineType.WARMING) {
      // 预热中
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        // 预热中-无限期/ 有期限：显示距申购开始倒计时
        count = (productsItem.subscribeStartTime ?? 0) - nowTimestamp;
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        count = (productsItem.subscribeStartTime ?? 0) - nowTimestamp;
      } else {
        //  距预申购开始
        // 还没开始申购，申购起始时间 - 当前时
        count = (productsItem.subscribeStartTime ?? 0) - nowTimestamp;
      }
    } else if (financeProductStatus == MSXJCNewCoinMineType.PRE_SUBSCRIBING) {
      // 预申购 - 距挖矿开始
      // 已经开始申购了，距挖矿开始 - 当时
      count = (productsItem.workStartTime ?? 0) - nowTimestamp;
    } else if (financeProductStatus == MSXJCNewCoinMineType.PENDING) {
      // 预申购 - 距挖矿开始
      // 已经开始申购了，距挖矿开始 - 当时
      count = (productsItem.workStartTime ?? 0) - nowTimestamp;
    } else if (financeProductStatus == MSXJCNewCoinMineType.SUBSCRIBING) {
      // 申购中
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        // 申购中-无限期/有期限：显示距挖矿开始倒计时
        count = (productsItem.workStartTime ?? 0) - nowTimestamp;
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        //
        int cycle = productsItem.cycle?.toInt() ?? 0;
        int index = MSXJCPledgeMineMath.epochIndex(productsItem: productsItem);
        DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
        DateTime startDateTime = dateTime.add(Duration(days: index * cycle));
        DateTime endDateTime = startDateTime.add(Duration(days: cycle));
        count = endDateTime.millisecondsSinceEpoch - nowTimestamp;

        // int cycle = productsItem.cycle?.toInt() ?? 0;
        // int index = MSXJCPledgeMineMath.epochIndex(productsItem: productsItem);
        // DateTime subscribeEndDateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.subscribeEndTime ?? 0);
        // DateTime startDateTime = subscribeEndDateTime.add(Duration(days: index * cycle));
        // DateTime endDateTime = startDateTime.add(Duration(days: cycle));
        // if ((subscribeEndDateTime.millisecondsSinceEpoch - nowTimestamp) <= 0) {
        //   endDateTime = startDateTime.add(Duration(days: 2 * cycle));
        // }
        // count = endDateTime.millisecondsSinceEpoch - nowTimestamp;
      } else {
        // 申购中 - 距预申购结束
        // 已经开始申购了，距申购结束 - 当时
        count = (productsItem.workStartTime ?? 0) - nowTimestamp;
      }
    } else if (financeProductStatus == MSXJCNewCoinMineType.ONGOING) {
      // 运行中 - 距挖矿结束
      count = (productsItem.workEndTime ?? 0) - nowTimestamp;
    } else if (financeProductStatus == MSXJCNewCoinMineType.MINING) {
      // 挖矿中
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        // 持续性的挖矿产品不显示倒计时
        count = 0; // 2024年04月08日11:23:54
        // int duration = productsItem.duration ?? 0;
        // if (duration <= 0) {
        //   // 挖矿中-无限期：无倒计时
        //   count = 0;
        // } else {
        //   // 周期性
        //   // 挖矿中-有期限：显示距挖矿结束倒计时
        //   count = (productsItem.workEndTime ?? 0) - nowTimestamp;
        // }
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        int cycle = productsItem.cycle?.toInt() ?? 0;
        int index = MSXJCPledgeMineMath.epochIndex(productsItem: productsItem);
        DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
        DateTime startDateTime = dateTime.add(Duration(days: index * cycle));
        DateTime endDateTime = startDateTime.add(Duration(days: cycle));
        count = endDateTime.millisecondsSinceEpoch - nowTimestamp;
      } else {
        // 挖矿中 - 距挖矿结束
        count = (productsItem.workEndTime ?? 0) - nowTimestamp;
      }
    } else if (financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
      // 已结束
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        int duration = productsItem.duration ?? 0;
        if (duration <= 0) {
          // 挖矿中-无限期：无倒计时
          count = 0;
        } else {
          // 周期性
          // 挖矿中-有期限：显示距挖矿结束倒计时
          count = (productsItem.workEndTime ?? 0) - nowTimestamp;
        }
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        count = 0;
      } else {
        count = 0;
      }
    } else {
      count = 0;
    }
    count = count < 0 ? 0 : count;
    return count ~/ 1000;
  }

  /// 距下个纪元申购结束
  /// 距下下个纪元申购结束
  static int getEraSeconds({
    MSXJCFinancialProductsItem? productsItem,
  }) {
    if (productsItem == null) {
      return 0;
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType);
    if (productType == null) {
      return 0;
    }

    /// 获取当前的时间戳
    final int nowTimestamp = DateTime.now().millisecondsSinceEpoch;
    // 周期
    final int cycle = productsItem.cycle?.toInt() ?? 0;
    // 当前处于哪个纪元
    late int index = epochIndex(productsItem: productsItem);
    if (index <= 0) {
      index = 0;
    }
    // 订阅时间
    final DateTime subscribeEndDateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.subscribeEndTime ?? 0);
    //
    late DateTime dateTime = subscribeEndDateTime.add(Duration(days: (index + 1) * cycle));
    if ((dateTime.millisecondsSinceEpoch - nowTimestamp) <= 0) {
      dateTime = subscribeEndDateTime.add(Duration(days: (index + 2) * cycle));
    }
    late int count = dateTime.millisecondsSinceEpoch - nowTimestamp;
    count = count < 0 ? 0 : count;
    return count ~/ 1000;
  }

  /// 秒转天时分秒
  static List<int> second2DHMS(int sec) {
    List<int> dhmsList = [0, 0, 0, 0];
    if (sec > 0) {
      int day = sec ~/ 86400;
      int hour = (sec % 86400) ~/ 3600;
      int minute = (sec % 3600) ~/ 60;
      int second = sec % 60;
      dhmsList = [day, hour, minute, second];
    }
    return dhmsList;
  }

  /// 更新倒计时的标题 _countDownTitle
  static String getCountDownTitle({required BuildContext context, MSXJCFinancialProductsItem? productsItem}) {
    if (productsItem == null) {
      return "--";
    }
    //
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.HASH_RATE;
    // 产品状态（WARMING等）CLOSED, MINING, NONE, ONGOING, PENDING, PRE_SUBSCRIBING, SUBSCRIBING, WARMING
    final financeProductStatus =
        MSXJCNewCoinMineType.fromValue(productsItem.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    // 新币挖矿当前产品状态有预热中/预申购/挖矿中/已结束
    // 预热中：显示预申购开始倒计时
    // 预申购：显示挖矿开始倒计时
    // 挖矿中：显示挖矿结束倒计时
    // 已结束：显示挖矿结束倒计时
    String countDownTitle = "";
    if (financeProductStatus == MSXJCNewCoinMineType.WARMING) {
      // 预热中
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        // 预热中-无限期/ 有期限：距预申购开始
        countDownTitle = context.l10n().start_subscription;
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        countDownTitle = context.l10n().start_subscription;
      } else {
        // 预热中 - 距预申购开始
        countDownTitle = context.l10n().start_subscription;
      }
    } else if (financeProductStatus == MSXJCNewCoinMineType.PRE_SUBSCRIBING) {
      // 预申购 - 距挖矿开始
      countDownTitle = context.l10n().from_start_mining;
    } else if (financeProductStatus == MSXJCNewCoinMineType.PENDING) {
      // 待运行 - 距挖矿开始
      countDownTitle = context.l10n().from_start_mining;
    } else if (financeProductStatus == MSXJCNewCoinMineType.SUBSCRIBING) {
      // 申购中
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        // 申购中-无限期/有期限：距挖矿开始
        countDownTitle = context.l10n().from_start_mining;
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        // 距当前纪元结束
        countDownTitle = context.l10n().from_start_mining;
      } else {
        // 申购中 - 距挖矿开始
        countDownTitle = context.l10n().from_start_mining;
      }
    } else if (financeProductStatus == MSXJCNewCoinMineType.ONGOING) {
      // 运行中 - 距挖矿结束
      countDownTitle = context.l10n().from_end_mining;
    } else if (financeProductStatus == MSXJCNewCoinMineType.MINING) {
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        // 持续性的挖矿产品不显示倒计时
        countDownTitle = ""; // 2024年04月08日11:23:54
        // int duration = productsItem.duration ?? 0;
        // if (duration <= 0) {
        //   // 挖矿中-无限期：无倒计时
        //   countDownTitle = "";
        // } else {
        //   // 周期性
        //   // 挖矿中-有期限：距挖矿结束
        //   countDownTitle = context.l10n().from_end_mining;
        // }
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        // 挖矿中 - 距当前纪元结束
        countDownTitle = context.l10n().until_current_era_end;
      } else {
        // 挖矿中 - 距挖矿结束
        countDownTitle = context.l10n().from_end_mining;
      }
    } else if (financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
      // 已结束
      if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
        // 己结束：无倒计时
        countDownTitle = "";
      } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
        // 己结束：无倒计时
        countDownTitle = "";
      } else {
        countDownTitle = context.l10n().from_end_mining;
      }
    } else {
      countDownTitle = context.l10n().start_pre_subscription;
    }
    return countDownTitle;
  }

  //  剩余可投 = MIN（个人剩余可投，产品剩余可投）
  //  个人剩余可投 = 个人申购限额(individualCap) - 个人已持仓(接口获取)
  //  产品剩余可投 = 产品申购限额(totalQuota) - 产品已持仓(subscribed)
  static Decimal surplusInvestment({
    required Decimal personalPosition,
    required MSXJCFinancialProductsItem? productsItem,
  }) {
    if (productsItem == null) {
      return 0.decimal;
    }
    // 个人申购限额
    Decimal individualCap = productsItem.individualCap?.decimal ?? 0.decimal;
    // 产品申购限额
    Decimal totalQuota = productsItem.totalQuota?.decimal ?? 0.decimal;
    // 产品已持仓
    Decimal subscribed = productsItem.subscribed?.decimal ?? 0.decimal;
    // 产品剩余可投
    Decimal valueProduct = totalQuota - subscribed;
    //
    if (totalQuota <= 0.decimal) {
      return -1.decimal;
    }
    if (individualCap <= 0.decimal) {
      return valueProduct;
    }
    // 个人剩余可投
    Decimal valuePersonal = individualCap - personalPosition;
    // min（无限，无限）=无限
    // min（无限，1）=1
    // min（2，无限）=2
    if (valuePersonal < 0.decimal && valueProduct > 0.decimal) {
      return valueProduct;
    } else if (valuePersonal > 0.decimal && valueProduct < 0.decimal) {
      return valuePersonal;
    } else {
      return valuePersonal <= valueProduct ? valuePersonal : valueProduct;
    }
  }

  /// 获取interestCurrency的折算价格
  static Decimal getInterestCurrencyPrice({
    required MSXJCFinancialProductsItem? productsItem,
    required Map? currencyConvertMap,
  }) {
    if (currencyConvertMap == null || productsItem == null) {
      return 0.decimal;
    }

    String? interestCurrency = productsItem.interestCurrency?.toLowerCase();
    if (interestCurrency == null) {
      return getIssuePrice(productsItem: productsItem, currencyConvertMap: currencyConvertMap);
    }
    if (currencyConvertMap.containsKey(interestCurrency) == false) {
      getIssuePrice(productsItem: productsItem, currencyConvertMap: currencyConvertMap);
      return getIssuePrice(productsItem: productsItem, currencyConvertMap: currencyConvertMap);
    }
    Map interestCurrencyMap = currencyConvertMap[interestCurrency];
    // "etc": {
    //   "btc": "0.002675102871080907416294693612",
    //   "usd": "100.02703550227219"
    // },
    if (interestCurrencyMap.containsKey("usd") == false) {
      return getIssuePrice(productsItem: productsItem, currencyConvertMap: currencyConvertMap);
    }
    // interestCurrency "usd": "100.02703550227219"
    String usdString = interestCurrencyMap["usd"];
    Decimal interestCurrencyUsdDecimal = usdString.decimal;
    // "usdt": {
    //   "btc": "0.00002675102871080907416294693612",
    //   "usd": "1.0002703550227219"
    // },
    Decimal usdtUsdDecimal = (currencyConvertMap["usdt"]["usd"] as String).decimal;
    return interestCurrencyUsdDecimal | usdtUsdDecimal;
  }

  /// 获取launchpool 公开发行价的折算价格
  static Decimal getIssuePrice({
    required MSXJCFinancialProductsItem? productsItem,
    required Map? currencyConvertMap,
  }) {
    try {
      if (currencyConvertMap == null || productsItem == null) {
        return 0.decimal;
      }
      final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
      if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
        String usdString = productsItem.issuePrice ?? "0";
        Decimal interestCurrencyUsdDecimal = usdString.decimal;
        Decimal usdtUsdDecimal = (currencyConvertMap["usdt"]["usd"] as String).decimal;
        return interestCurrencyUsdDecimal | usdtUsdDecimal;
      }
      return 0.decimal;
    } catch (e, stack) {
      // 日志上报
      return 0.decimal;
    }
  }

  /// 根据interestCurrency获取每份日收益区间
  /// 最小每份日收益=最小日产量*（1-管理费率）/产品总份数
  /// 最大每份日收益=最大日产量*（1-管理费率）/产品总份数
  // static List<Decimal> getSingleMinMaxValue({
  //   required MSXJCFinancialProductsItem? productsItem
  // }) {
  //   // 日最大产量
  //   Decimal dailyMaxOutput = productsItem?.dailyMaxOutput?.decimal ?? 0.decimal;
  //   // 日最小产量
  //   Decimal dailyMinOutput = productsItem?.dailyMinOutput?.decimal ?? 0.decimal;
  //   // 管理费率
  //   final managementFee = (productsItem?.managementFee?.decimal ?? 0.decimal) / 100.decimal;
  //   // 产品总份数
  //   Decimal totalQuota = productsItem?.totalQuota?.decimal ?? 1.decimal;
  //   //
  //   final mixValue = dailyMinOutput * (1.decimal - managementFee.toDouble().decimal) / totalQuota;
  //   //
  //   final maxValue = dailyMaxOutput * (1.decimal - managementFee.toDouble().decimal) / totalQuota;
  //
  //   return [mixValue.toDouble().decimal, maxValue.toDouble().decimal];
  // }

  // 支付金额为购买云算力份额需支付的总成本（不可返还），支付金额=申购份额*每份价格
  static Decimal getPaymentAmount({
    required MSXJCFinancialProductsItem? productsItem,
    required double subscribeNum,
  }) {
    Decimal subscribed = subscribeNum.decimal;
    Decimal productPrice = productsItem?.productPrice?.decimal ?? 0.decimal;
    return subscribed * productPrice;
  }

  // 每日收益当输入申购份额后自动
  // 计算收益区间，= 每份日收益（区间）*份数
  // 这个每日收益，计算的话就直接用输入份额*每份日收益，不扣减管理费了，然后这个字段下面加个虚线，
  // 再加个悬浮说明文案：仅供参考，以实际每日挖矿产出收益为准，且需要扣除管理费。
  // 所有类型的云算力都按这个做
  static String getDailyRevenue({
    required MSXJCFinancialProductsItem? productsItem,
    required double subscribeNum,
    required int digits,
  }) {
    if (productsItem == null) {
      return "--";
    }
    if (productsItem.multiInterestIs == true) {
      // 多币种收益的
      List<String>? values = [];
      final interestCurrencies = productsItem.interestCurrencies ?? [];
      for (var item in interestCurrencies) {
        final value = item?.value?.decimal ?? 0.decimal;
        final revenue = value * subscribeNum.decimal;
        values.add("$revenue${item?.interestCurrency?.toUpperCase()}");
      }
      return values.join(" + ");
    }
    // 管理费率
    // final managementFee = (productsItem.managementFee?.decimal ?? 0.decimal) / 100.decimal;
    // 每份日收益
    // final values = getSingleMinMaxValue(productsItem: productsItem);
    Decimal dailyMinOutput = productsItem.dailyMinOutput?.decimal ?? 0.decimal;
    Decimal dailyMaxOutput = productsItem.dailyMaxOutput?.decimal ?? 0.decimal;
    // Decimal dailyMinOutput = values.first;
    // Decimal dailyMaxOutput = values.last;
    // 收益币种
    String interestCurrency = productsItem.interestCurrency?.toUpperCase() ?? "";
    //
    // Decimal minRevenue = dailyMinOutput * subscribeNum.decimal * (1.decimal - managementFee.toDouble().decimal);
    Decimal minRevenue = dailyMinOutput * subscribeNum.decimal;
    //
    // Decimal maxRevenue = dailyMaxOutput * subscribeNum.decimal * (1.decimal - managementFee.toDouble().decimal);
    Decimal maxRevenue = dailyMaxOutput * subscribeNum.decimal;
    //
    // String singleMinMaxValue = "${minRevenue.formatString(digits: digits)} - ${maxRevenue.formatString(digits: digits)} $interestCurrency";

    String singleMinMaxValue = "$minRevenue - $maxRevenue $interestCurrency";

    return singleMinMaxValue;
  }

  // 是否可以申购
  static bool isCanBug({
    required MSXJCFinancialProductsItem? productsItem,
  }) {
    if (productsItem == null) {
      return false;
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
    final financeProductStatus =
        MSXJCNewCoinMineType.fromValue(productsItem.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    //  POS质押 不判断financeProductStatus为none的情况
    if (productType != MSXJCFinanceProductType.POS_STAKING && financeProductStatus == MSXJCNewCoinMineType.NONE) {
      return false;
    }
    if (productType == MSXJCFinanceProductType.HASH_RATE) {
      double progressValue =
          (productsItem.subscribed?.toDouble() ?? 0) / (productsItem.totalQuota?.toDouble() ?? 0.0000001);
      if (progressValue < 0) {
        progressValue = 0;
      } else if (progressValue > 1) {
        progressValue = 1;
      }
      if (progressValue == 1) {
        // 已售罄
        return false;
      }
      if (financeProductStatus == MSXJCNewCoinMineType.SUBSCRIBING) {
        // 云算力 只有申购中  才能申购
        return true;
      }
      return false;
    }
    // 预热中的产品，不可以申购，质押按键置灰
    if (financeProductStatus == MSXJCNewCoinMineType.WARMING) {
      return false;
    }
    // 待运行的产品，按键置灰
    if (financeProductStatus == MSXJCNewCoinMineType.PENDING) {
      return false;
    }
    final subscribed = productsItem.subscribed?.toDouble() ?? 0;
    final totalQuota = productsItem.totalQuota?.toDouble() ?? 0.00001;
    double progressBarValue = subscribed / totalQuota;
    // 进度条显示当前池子质押申购比例，下面显示“已申购数量/总可
    // -申购数量”，当池子申购总量被全部申购完时，按键变为"售罄”
    if (progressBarValue >= 1) {
      return false;
    }
    // 已结束的产品
    if (financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
      return false;
    }
    if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // 云算力持续性产品-到期日最后两天产品不可申购，申购按钮置灰。后端也要限制下。
      // https://applink.larksuite.com/client/todo/detail?guid=cf095e3e-dcde-4f11-8c06-38f668ae2ecd&suite_entity_num=t119792
      // int seconds = getSeconds(productsItem: productsItem);
      // // 如果是无期限的也可以购买
      // num duration = productsItem.duration ?? 0;
      // if (seconds < 86400 * 2 && duration > 0) {
      //   return false;
      // }
      // app-持续性产品-已结束和预热中状态，申购按钮置灰不可点击。
      // https://applink.larksuite.com/client/todo/detail?guid=6570d47a-0e75-465f-9ac4-f4296661a954&suite_entity_num=t136879
      if (financeProductStatus == MSXJCNewCoinMineType.WARMING || financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
        return false;
      }
    } else if ((financeProductStatus == MSXJCNewCoinMineType.MINING ||
            financeProductStatus == MSXJCNewCoinMineType.ONGOING) &&
        productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      // 新币挖矿，且处于挖矿中
      // 倒计时小于24小时就不让购买了
      int seconds = getSeconds(productsItem: productsItem);
      if (seconds < 86400) {
        return false;
      }
    }
    return true;
  }

  /// 奖池参考年化
  /// 分币种池有申购时，池子参考收益率=（池子总收益*收益币种价格*365）/ (池子已申购总量*申购币种价格*质押期限）
  /// 申购后/赎回后/每日UTC 24点，参考年化会更新
  /// ---------- ---------- ----------
  /// 参考年化默认显示当前奖池计算的参考收益率，当输入无报错金额后，会将这部分作为成功申购
  /// 重新计算最新的参考收益率
  static double getAnnualization({
    required MSXJCFinancialProductsItem? productsItem,
    required Map? currencyConvertMap,
    Decimal? addSubscribed,
  }) {
    try {
      double annualization = 0.0;
      if (productsItem == null || currencyConvertMap == null) {
        return 0;
      }
      final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
      if (productType == MSXJCFinanceProductType.NONE) {
        return 0;
      }
      if (productType == MSXJCFinanceProductType.POS_STAKING) {
        // POS质押
        final annualization = productsItem.apyList?.first?.annualized?.toDouble() ?? 0;
        return annualization;
      }
      // 总奖励（新币挖矿)
      Decimal totalReward = productsItem.totalReward?.decimal ?? 0.decimal;

      Decimal poolReward = totalReward * Decimal.parse(productsItem.rewardPercent ?? '100') * Decimal.parse('0.01');


      // 收益币种价格
      Decimal interestCurrencyPrice = Decimal.zero;
      // 收益币种
      String interestCurrency = productsItem.interestCurrency ?? "";
      if (currencyConvertMap.containsKey(interestCurrency) == false) {
        //LAUNCH_POOL 若当前价格无值，则取配置的公开发行价
        if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
          interestCurrencyPrice = productsItem.issuePrice?.decimal ?? 0.decimal;
        } else {
          return 0;
        }
      } else {
        Map interestCurrencyMap = currencyConvertMap[interestCurrency];
        if (interestCurrencyMap.containsKey("usd") == false) {
          //LAUNCH_POOL 若当前价格无值，则取配置的公开发行价
          if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
            interestCurrencyPrice = productsItem.issuePrice?.decimal ?? 0.decimal;
          } else {
            return 0;
          }
        } else {
          interestCurrencyPrice = (interestCurrencyMap["usd"] as String).decimal;
        }
      }
      // 分子
      Decimal molecule = poolReward * interestCurrencyPrice * 365.decimal;
      // 池子已申购总量
      Decimal subscribed = productsItem.subscribed?.decimal ?? 0.decimal;
      if (addSubscribed != null) {
        subscribed += addSubscribed;
      }
      // 产品总额
      Decimal totalQuota = productsItem.totalQuota?.decimal ?? 0.decimal;
      // 申购币种
      String currency = productsItem.currency ?? "";
      if (currencyConvertMap.containsKey(currency) == false) {
        return 0;
      }
      Map currencyMap = currencyConvertMap[currency];
      if (currencyMap.containsKey("usd") == false) {
        return 0;
      }
      // flutter: (molecule: 0.0005---103954.23723360843941112
      // flutter: (denominator: 201.072954367171806---67----100----3
      // flutter: (getAnnualization: 9435.206417910447

      // 申购币种价格
      Decimal currencyPrice = (currencyMap["usd"] as String).decimal;
      // 质押期限
      Decimal duration = productsItem.duration?.decimal ?? 0.decimal;
      // 分母
      Decimal denominator = (subscribed > 0.decimal ? subscribed : totalQuota) * currencyPrice * duration;
      if (denominator <= 0.decimal) {
        return 0;
      }
      return (100.decimal * molecule / denominator).toDouble();
    } catch (e, stack) {
      // 日志上报
      return 0;
    }
  }

  // 每日最小收益为假设申购后当前池子满额，
  // 计算输入金额占总申购占比，从而计算出可分配的收益，
  // 每日最小收益=输入金额/池子申购限额*每日奖励
  // 收益精度与现货账户币种精度保持一致
  // 每日最小收益
  static Decimal getDailyMinimumRevenue({
    required MSXJCFinancialProductsItem? productsItem,
    required Decimal? inputAmount,
  }) {
    if (productsItem == null || inputAmount == null) {
      return 0.decimal;
    }
    if (inputAmount == 0.decimal) {
      return 0.decimal;
    }
    Decimal totalQuota = productsItem.totalQuota?.decimal ?? 0.decimal;
    if (totalQuota == 0) {
      return 0.decimal;
    }
    if (productsItem.rewardPercent == "null") {
      return 0.decimal;
    }
    // 池子奖励
    final rewardPercent = (productsItem.rewardPercent?.toDouble() ?? 0) / 100;

    final totalReward = productsItem.totalReward?.toDouble() ?? 0;
    Decimal poolRewardDe = "${totalReward * rewardPercent}".decimal;
    // 挖矿期限
    int duration = productsItem.duration ?? 0;
    // 每日奖池
    Decimal dayReward = 0.decimal;
    if (duration != 0) {
      dayReward = poolRewardDe | duration.decimal;
    }
    //rewardPercent-poolRewardDe-duration-dayReward1.0-1-3-0.0

    Decimal annualization = (inputAmount | totalQuota) * dayReward;
    return annualization;
  }

  // 预计总收益 = 输入金额*参考年化/365*产品期限，
  // 精度按币种精度截断显示
  static Decimal getPosEstimatedTotalRevenue({
    //
    required MSXJCFinancialProductsItem? productsItem,
    // 输入金额
    required Decimal? inputAmount,
  }) {
    if (productsItem == null || inputAmount == null) {
      return 0.decimal;
    }
    // 参考年化
    Decimal annualized = productsItem.apyList?.first?.annualized?.decimal ?? 0.decimal;
    // 质押期限
    Decimal duration = productsItem.duration?.decimal ?? 0.decimal;
    // 分子
    Decimal molecule = duration * inputAmount * (annualized / 100.decimal).toDecimal();
    // 分母
    Decimal denominator = 365.decimal;
    //
    final estimatedTotalRevenue = molecule / denominator;
    return estimatedTotalRevenue.toDouble().decimal;
  }

  /// 获取最大值
  /// 云算力：最大=MIN（可用余额/产品价格向下取整，剩余可投）
  /// 新币挖矿和POS质押：最大=MIN（可用余额，剩余可投，单笔最大），结果向下取到申购精度
  /// 云算力是整数，新币挖矿和POS质押
  static Decimal getMaxValue({
    //
    required MSXJCFinancialProductsItem? productsItem,
    // 可用余额
    required Decimal availableAmount,
    // 剩余可投
    required Decimal surplusInvestment,
    // 单笔最大
    required Decimal singleMaximum,
  }) {
    if (productsItem == null) {
      return 0.decimal;
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
    if (productType == MSXJCFinanceProductType.NONE) {
      return 0.decimal;
    }
    Decimal surplusInvestmentValue = surplusInvestment;
    if (productType == MSXJCFinanceProductType.HASH_RATE ||
        productType == MSXJCFinanceProductType.RATE_CYCLICAL ||
        productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // 产品单价
      Decimal productPrice = productsItem.productPrice?.decimal ?? 0.decimal;
      final canBuyPiece = availableAmount.toDouble() / productPrice.toDouble();
      if (surplusInvestment <= 0.decimal) {
        surplusInvestmentValue = canBuyPiece.decimal;
      }
      Decimal minValue = MSXDecimalEx.min(MSXDecimalEx.min(canBuyPiece.decimal, surplusInvestmentValue), singleMaximum);
      if (minValue < 1.decimal) {
        // 云算力的单位是份
        minValue = 0.decimal;
      }
      return minValue;
    } else if (productType == MSXJCFinanceProductType.LAUNCH_POOL || productType == MSXJCFinanceProductType.POS_STAKING) {
      Decimal minValue = MSXDecimalEx.min(MSXDecimalEx.min(availableAmount, surplusInvestmentValue), singleMaximum);
      // Decimal singleMin = productsItem.singleMin?.decimal ?? 0.decimal;
      // if (minValue < singleMin) {
      //   return 0.decimal;
      // }
      return minValue;
    }
    return 0.decimal;
  }

  // 起息时间 value_starting_time
  static String valueStartingTime({
    //
    required MSXJCFinancialProductsItem? productsItem,
    //
    required DateFormat dateFormat,
  }) {
    if (productsItem == null) {
      return "--";
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
    final financeProductStatus =
        MSXJCNewCoinMineType.fromValue(productsItem.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    if (productType == MSXJCFinanceProductType.NONE) {
      return "--";
    }
    String valueTime = "--";
    if (productType == MSXJCFinanceProductType.HASH_RATE) {
      // 云算力
      valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0));
    } else if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      if (financeProductStatus == MSXJCNewCoinMineType.SUBSCRIBING) {
        // 申购中。。。
        // 起息时间=挖矿 （产品）开始时间 （后台配置）
        valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0));
      } else if (financeProductStatus == MSXJCNewCoinMineType.MINING) {
        // 挖矿中
        // 起息时间-当前时间的下一个UTCO点
        // 设置时间为第二天UTC 0点
        DateTime tomorrowAt0AM = MSXDateTimeExt.utcTomorrowAt0AM().toLocal();
        // 起息时间
        valueTime = dateFormat.format(tomorrowAt0AM);
      }
    } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      int cycle = productsItem.cycle?.toInt() ?? 0;
      int index = epochIndex(productsItem: productsItem);
      int nowTimestamp = DateTime.now().millisecondsSinceEpoch;
      DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
      DateTime subscribeEndDateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.subscribeEndTime ?? 0);
      DateTime subscribeEndNextDateTime = subscribeEndDateTime.add(Duration(days: (index + 1) * cycle));
      DateTime startDateTime = dateTime.add(Duration(days: (index + 1) * cycle));
      if ((subscribeEndNextDateTime.millisecondsSinceEpoch - nowTimestamp) <= 0) {
        startDateTime = dateTime.add(Duration(days: (index + 2) * cycle));
      }
      valueTime = dateFormat.format(startDateTime);
    } else if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      // 新币挖矿
      if (financeProductStatus == MSXJCNewCoinMineType.ONGOING || financeProductStatus == MSXJCNewCoinMineType.MINING) {
        // 获取当前时间
        DateTime now = DateTime.now().toUtc();
        // 设置时间为UTC 0点
        DateTime tomorrowAt0AM = DateTime.utc(now.year, now.month, now.day, 0, 0, 0).toLocal();
        // 起息时间
        valueTime = dateFormat.format(tomorrowAt0AM.add(const Duration(days: 1)));
      } else {
        int time = (productsItem.workStartTime ?? 0);
        valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(time));
      }
    } else if (productType == MSXJCFinanceProductType.POS_STAKING) {
      // POS质押
      // 设置时间为第二天UTC 0点
      DateTime tomorrowAt0AM = MSXDateTimeExt.utcTomorrowAt0AM().toLocal();
      valueTime = dateFormat.format(tomorrowAt0AM);
    }
    return valueTime;
  }

  // 派息时间 dividend_payout_time
  static String dividendPayoutTime(
      {
      //
      required MSXJCFinancialProductsItem? productsItem,
      //
      required DateFormat dateFormat}) {
    if (productsItem == null) {
      return "--";
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
    final financeProductStatus =
        MSXJCNewCoinMineType.fromValue(productsItem.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    if (productType == MSXJCFinanceProductType.NONE) {
      return "--";
    }
    String valueTime = "--";
    if (productType == MSXJCFinanceProductType.HASH_RATE) {
      // 云算力
      int dividendPayout = 0;
      if (productsItem.workStartTime != null) {
        dividendPayout = (productsItem.workStartTime ?? 0) + 86400000;
      }
      valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(dividendPayout));
      // final workStartTime = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
      // valueTime = dateFormat.format(workStartTime.add(const Duration(days: 1)));
    } else if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // 云算力 持续性 - 周期性
      if (financeProductStatus == MSXJCNewCoinMineType.SUBSCRIBING) {
        // 申购中
        // 派息时间=挖矿（产品） 开始时间＋24小时（换算秒）
        final workStartTime = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
        valueTime = dateFormat.format(workStartTime.add(const Duration(days: 1)));
      } else if (financeProductStatus == MSXJCNewCoinMineType.MINING) {
        // 挖矿中
        // 获取当前时间
        DateTime now = DateTime.now();
        DateTime tomorrow = now.add(const Duration(days: 1));
        // 设置时间为UTC 0点
        DateTime tomorrowAt0AM = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0).toLocal();
        // 派息时间
        valueTime = dateFormat.format(tomorrowAt0AM.add(const Duration(days: 1)));
      }
    } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      int cycle = productsItem.cycle?.toInt() ?? 0;
      int index = epochIndex(productsItem: productsItem);
      int nowTimestamp = DateTime.now().millisecondsSinceEpoch;
      DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
      DateTime subscribeEndDateTime = DateTime.fromMillisecondsSinceEpoch(productsItem.subscribeEndTime ?? 0);
      DateTime subscribeEndNextDateTime = subscribeEndDateTime.add(Duration(days: (index + 1) * cycle));
      DateTime startDateTime = dateTime.add(Duration(days: (index + 1) * cycle));
      if ((subscribeEndNextDateTime.millisecondsSinceEpoch - nowTimestamp) <= 0) {
        startDateTime = dateTime.add(Duration(days: (index + 2) * cycle));
      }
      // 派息时间
      DateTime dividendPayoutDateTime = startDateTime.add(Duration(days: cycle + 1));
      valueTime = dateFormat.format(dividendPayoutDateTime);
    } else if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      // 新币挖矿
      if (financeProductStatus == MSXJCNewCoinMineType.ONGOING || financeProductStatus == MSXJCNewCoinMineType.MINING) {
        // 获取当前时间
        DateTime now = DateTime.now();
        // 设置时间为UTC 0点
        DateTime tomorrowAt0AM = DateTime.utc(now.year, now.month, now.day, 0, 0, 0).toLocal();
        // 派息时间
        valueTime = dateFormat.format(tomorrowAt0AM.add(const Duration(days: 2)));
      } else {
        int dividendPayout = 0;
        if (productsItem.workStartTime != null) {
          dividendPayout = (productsItem.workStartTime ?? 0) + 1 * 86400000;
        }
        valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(dividendPayout));
      }
    } else if (productType == MSXJCFinanceProductType.POS_STAKING) {
      // 获取当前时间
      DateTime now = DateTime.now();
      // 计算第二天的时间
      DateTime tomorrow = now.add(const Duration(days: 1));
      // 设置时间为UTC 0点
      DateTime tomorrowAt0AM = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0).toLocal();
      valueTime = dateFormat.format(tomorrowAt0AM.add(const Duration(days: 1)));
    }
    return valueTime;
  }

  // 到期时间 expiryTime
  static String expiryTime(
      {
      //
      required MSXJCFinancialProductsItem? productsItem,
      //
      required DateFormat dateFormat}) {
    if (productsItem == null) {
      return "--";
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
    final financeProductStatus =
        MSXJCNewCoinMineType.fromValue(productsItem.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    if (productType == MSXJCFinanceProductType.NONE) {
      return "--";
    }
    String valueTime = "--";
    if (productType == MSXJCFinanceProductType.HASH_RATE) {
      // 云算力
      valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(productsItem.workEndTime ?? 0));
    } else if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // 云算力 持续性的
      int duration = productsItem.duration ?? 0;
      if (financeProductStatus == MSXJCNewCoinMineType.MINING) {
        // 挖矿中
        DateTime now = DateTime.now();
        DateTime tomorrow = now.add(const Duration(days: 1));
        // 设置时间为UTC 0点
        DateTime tomorrowAt0AM = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0).toLocal();
        // 期限
        DateTime workEndDateTime = tomorrowAt0AM.add(Duration(days: duration));
        valueTime = dateFormat.format(workEndDateTime);
      } else {
        if (duration <= 0) {
          // 没有到期时间
          valueTime = "";
        } else {
          // 到期时间（有期限的才展示）= 挖矿（产品）开始时间＋产品期限（换算秒）
          DateTime workStartTime = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
          int duration = productsItem.duration ?? 0;
          valueTime = dateFormat.format(workStartTime.add(Duration(days: duration)));
        }
      }
    } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      // SMH 没有到期时间
      valueTime = "--";
    } else if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      int expirationDate = (productsItem.workEndTime ?? 0) + 86400000;
      valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(expirationDate));
    } else if (productType == MSXJCFinanceProductType.POS_STAKING) {
      // 获取当前时间
      DateTime now = DateTime.now();
      // 计算第二天的时间
      DateTime tomorrow = now.add(const Duration(days: 1));
      // 设置时间为UTC 0点
      DateTime tomorrowAt0AM = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0).toLocal();
      final duration = productsItem.duration ?? 0;
      valueTime = dateFormat.format(tomorrowAt0AM.add(Duration(days: duration.toInt())));
    }
    return valueTime;
  }

  // 到账时间 finance_got_time
  static String financeGotTime({
    //
    required MSXJCFinancialProductsItem? productsItem,
    //
    required DateFormat dateFormat,
  }) {
    if (productsItem == null) {
      return "--";
    }
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType) ?? MSXJCFinanceProductType.NONE;
    if (productType == MSXJCFinanceProductType.NONE) {
      return "--";
    }
    String valueTime = "--";
    if (productType == MSXJCFinanceProductType.POS_STAKING) {
      // 获取当前时间
      DateTime now = DateTime.now();
      // 计算第二天的时间
      DateTime tomorrow = now.add(const Duration(days: 1));
      // 设置时间为UTC 0点
      DateTime tomorrowAt0AM = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0).toLocal();
      final duration = productsItem.duration ?? 0;
      valueTime = dateFormat.format(tomorrowAt0AM.add(Duration(days: duration.toInt(), hours: 4)));
    } else if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      int expirationDate = (productsItem.workEndTime ?? 0) + 86400000;
      int financeGot = 0;
      if (productsItem.workEndTime != null) {
        financeGot = expirationDate + 14400000;
      }
      valueTime = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(financeGot));
    }
    return valueTime;
  }

  // 获取纪元数据
  static Future<List<MSXJCSMHEraModel>> getSMHEraModels({
    MSXJCSMHEraModel? eraModel,
    int limit = 20,
  }) async {
    List<MSXJCSMHEraModel> models = [];
    late MSXJCSMHEraModel? lastModel;
    if (eraModel == null) {
      String dateString = "2023-07-14 16:00:00";
      DateTime dateTime = DateTime.parse(dateString);
      int startTime = dateTime.toUtc().millisecondsSinceEpoch;
      DateTime endDateTime = dateTime.add(const Duration(days: 14));
      DateTime nextBuyEndDateTime = dateTime.add(const Duration(days: 11));
      lastModel = MSXJCSMHEraModel(
        index: 0,
        startTime: startTime,
        endTime: endDateTime.millisecondsSinceEpoch,
        nextBuyEndTime: nextBuyEndDateTime.millisecondsSinceEpoch,
      );
      models.add(lastModel);
    } else {
      lastModel = eraModel;
    }

    for (int index = 0; index < limit; index++) {
      if (models.isNotEmpty) {
        lastModel = models.last;
      }
      if (lastModel != null) {
        DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(lastModel.endTime, isUtc: true);
        DateTime endDateTime = dateTime.add(const Duration(days: 14));

        DateTime startDateTime = DateTime.fromMillisecondsSinceEpoch(lastModel.startTime, isUtc: true);
        DateTime buyEndDateTime = startDateTime.add(const Duration(days: 11));

        DateTime nextBuyEndDateTime = dateTime.add(const Duration(days: 11));

        final eraModel = MSXJCSMHEraModel(
          index: lastModel.index + 1,
          startTime: lastModel.endTime,
          endTime: endDateTime.millisecondsSinceEpoch,
          buyStartTime: lastModel.startTime,
          buyEndTime: buyEndDateTime.millisecondsSinceEpoch,
          nextBuyEndTime: nextBuyEndDateTime.millisecondsSinceEpoch,
        );

        models.add(eraModel);
      }
    }
    return models;
  }

  // 判断当前时间处于哪个纪元
  static int currentEpochIndex() {
    DateTime epoch0Start = DateTime.utc(2023, 07, 14, 08, 00, 00);
    DateTime currentUtcTime = DateTime.now().toUtc();
    int currentEpoch = ((currentUtcTime.difference(epoch0Start).inDays) / 14).floor();
    return currentEpoch;
  }

  // 判断当前时间处于哪个纪元
  static int epochIndex({
    required MSXJCFinancialProductsItem? productsItem,
  }) {
    if (productsItem == null) {
      return 0;
    }
    int cycle = productsItem.cycle?.toInt() ?? 0;
    if (cycle == 0) {
      return 0;
    }
    DateTime epoch0Start = DateTime.fromMillisecondsSinceEpoch(productsItem.workStartTime ?? 0);
    DateTime currentUtcTime = DateTime.now().toUtc();
    int currentEpoch = ((currentUtcTime.difference(epoch0Start).inDays) / cycle).floor();
    return currentEpoch;
  }

  // 获取当前纪元的模型
  static MSXJCSMHEraModel currentEpochModel() {
    return distanceNowEpochModel();
    // // 0纪元
    // DateTime epoch0Start = DateTime.utc(2023, 07, 14, 08, 00, 00);
    // // 当前UTC时间
    // DateTime currentUtcTime = DateTime.now().toUtc();
    // // 判断当前时间处于哪个纪元
    // int currentEpoch = ((currentUtcTime.difference(epoch0Start).inDays) / 14).floor();
    // // 纪元间隔天数
    // Duration epochDuration = const Duration(days: 14);
    // // 纪元N申购开始，也是上一个纪元的开始时间
    // DateTime lastStartDateTime = epoch0Start.add(epochDuration * (currentEpoch - 1));
    // // 纪元N开始
    // DateTime startDateTime = epoch0Start.add(epochDuration * currentEpoch);
    // // 纪元N结束
    // DateTime endDateTime = startDateTime.add(epochDuration);
    // // 纪元N申购结束，上一个纪元的开始时间+11天
    // DateTime buyEndDateTime = lastStartDateTime.add(const Duration(days: 11));
    // //
    // DateTime nextBuyEndDateTime = startDateTime.add(const Duration(days: 11));
    //
    // final eraModel = MSXJCSMHEraModel(
    //   index: currentEpoch,
    //   startTime: startDateTime.millisecondsSinceEpoch,
    //   endTime: endDateTime.millisecondsSinceEpoch,
    //   buyStartTime: lastStartDateTime.millisecondsSinceEpoch,
    //   buyEndTime: buyEndDateTime.millisecondsSinceEpoch,
    //   nextBuyEndTime: nextBuyEndDateTime.millisecondsSinceEpoch,
    // );
    //
    // return eraModel;
  }

  // 获取当前纪元的下【distanceNow】个纪元的模型
  static MSXJCSMHEraModel distanceNowEpochModel({int distanceNow = 0}) {
    // 0纪元
    DateTime epoch0Start = DateTime.utc(2023, 07, 14, 08, 00, 00);
    // 当前UTC时间
    DateTime currentUtcTime = DateTime.now().toUtc();
    // 判断当前时间处于哪个纪元
    int currentEpoch = ((currentUtcTime.difference(epoch0Start).inDays) / 14).floor();
    if (distanceNow > 0) {
      currentEpoch += distanceNow;
    }
    // 纪元间隔天数
    Duration epochDuration = const Duration(days: 14);
    // 纪元N申购开始，也是上一个纪元的开始时间
    DateTime lastStartDateTime = epoch0Start.add(epochDuration * (currentEpoch - 1));
    // 纪元N开始
    DateTime startDateTime = epoch0Start.add(epochDuration * currentEpoch);
    // 纪元N结束
    DateTime endDateTime = startDateTime.add(epochDuration);
    // 纪元N申购结束，上一个纪元的开始时间+11天
    DateTime buyEndDateTime = lastStartDateTime.add(const Duration(days: 11));
    //
    DateTime nextBuyEndDateTime = startDateTime.add(const Duration(days: 11));

    final eraModel = MSXJCSMHEraModel(
      index: currentEpoch,
      startTime: startDateTime.millisecondsSinceEpoch,
      endTime: endDateTime.millisecondsSinceEpoch,
      buyStartTime: lastStartDateTime.millisecondsSinceEpoch,
      buyEndTime: buyEndDateTime.millisecondsSinceEpoch,
      nextBuyEndTime: nextBuyEndDateTime.millisecondsSinceEpoch,
    );

    return eraModel;
  }

  // SMH 日平均收益
  // 日平均收益/T=当前纪元已挖SMH数量/(当前纪元已挖天数*当前纪元全网算力T）
  // rewards / (started * cp * 1024)
  static Decimal smhDailyAverage({
    required MSXJCFinancialProductsItem? productsItem,
  }) {
    if (productsItem == null) {
      return 0.decimal;
    }
    //
    double cp = productsItem.external?.cp?.toDouble() ?? 0;
    // 1P  = 1024T
    // double cpT = cp * 1024;
    // 已挖矿天
    double started = productsItem.external?.started?.toDouble() ?? 0;
    // 这一周期的挖矿奖励 (当前纪元已挖SMH数量)
    double rewards = productsItem.external?.rewards?.toDouble() ?? 0;
    // 分母
    // double denominator = started * cpT;
    if (rewards == 0 || started == 0 || cp == 0) {
      return 0.decimal;
    }
    double value = rewards / (started * cp * 1024);
    return value.decimal;
  }

  // 回本周期 = 每T价格 / ((日平均每T收益 * (1 - 管理费率)) * SMH价格 - 每T日电费)
  static Decimal smhPaybackCycle({
    //
    double? dailyReward,
    //
    required MSXJCFinancialProductsItem? productsItem,
    //
    required Map? currencyConvertMap,
  }) {
    if (productsItem == null || currencyConvertMap == null) {
      return 0.decimal;
    }
    // 收益币种
    String interestCurrency = productsItem.interestCurrency ?? "";
    if (currencyConvertMap.containsKey(interestCurrency) == false) {
      return 0.decimal;
    }
    Map interestCurrencyMap = currencyConvertMap[interestCurrency];
    if (interestCurrencyMap.containsKey("usd") == false) {
      return 0.decimal;
    }
    // 收益币种价格
    double interestCurrencyPrice = (interestCurrencyMap["usd"] as String).toDouble();
    double dailyAverage = 0;
    final productType = MSXJCFinanceProductType.fromValue(productsItem.productType);
    if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // KAS 日平均收益
      dailyAverage = dailyReward ?? 0;
    } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      // SMH 日平均收益
      dailyAverage = smhDailyAverage(
        productsItem: productsItem,
      ).toDouble();
    }
    if (dailyAverage == 0) {
      return 0.decimal;
    }
    // 管理费率
    double managementFee = productsItem.managementFee?.toDouble() ?? 0;
    // 电费
    double ecost = productsItem.ecost?.toDouble() ?? 0;
    // 每份算力
    double hashRatePerShare = productsItem.hashRatePerShare?.toDouble() ?? 0;
    //
    if (hashRatePerShare == 0) {
      return 0.decimal;
    }
    // 分母
    double denominator =
        dailyAverage * interestCurrencyPrice * ((100 - managementFee) / 100) - (ecost / hashRatePerShare);
    if (denominator == 0) {
      return 0.decimal;
    }
    double productPrice = (productsItem.productPrice?.toDouble() ?? 0) / hashRatePerShare;
    double value = productPrice / denominator;

    return value.decimal;
  }
}
