import 'dart:math';
import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:get/get_utils/get_utils.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_web3_wallet/msx_constant_enum/msx_web3_swap_enum.dart';

part 'msx_web3_swap_detail_entity.g.dart';

@JsonSerializable()
class Web3SwapDetailEntity {
  int? chainId;
  String? chainName;
  String? chainLogo;
  String? chainSymbol;
  int? chainDecimal;

  String? status;// COMMIT/SUCCESS/FAIL/PENDING, 咨询服务端 COMMIT 按照PENDING处理

  String? fromTokenSymbol;
  String? estFromTokenAmount;
  String? fromTokenAmount;
  String? fromTokenLogo;
  String? fromAddress;
  int? fromTokenDecimals;

  String? toTokenSymbol;
  String? estToTokenAmount;
  String? toTokenAmount;
  String? toTokenLogo;
  String? toAddress;
  int? toTokenDecimals;

  int? createAt; //创建时间戳
  int? txTime; //交易时间戳
  String? txhash; //交易哈希

  String? gasUsed;
  String? gasPrice;
  String? txFeeDollar;// 矿工费的美元

  Web3SwapDetailEntity(
      {
        this.chainId,
        this.chainName,
        this.status,
        this.chainLogo,
        this.fromTokenSymbol,
        this.fromTokenAmount,
        this.fromTokenLogo,
        this.fromAddress,
        this.toTokenSymbol,
        this.toTokenAmount,
        this.toTokenLogo,
        this.toAddress,
        this.createAt,
        this.txTime,
        this.txhash,
      });

  String statusText(BuildContext context) {
    switch (swapStatus) {
      case MSXSwapDetailStatus.swapping:
        return context.l10n().in_progress;
      case MSXSwapDetailStatus.succeed:
        return context.l10n().had_complete;
      case MSXSwapDetailStatus.failed:
        return context.l10n().failed;
      default:
        return '';
    }
  }

  Color statusBgColor(BuildContext context) {
    switch (swapStatus) {
      case MSXSwapDetailStatus.swapping:
        return context.cvColors().mainA10;
      case MSXSwapDetailStatus.succeed:
        return context.cvColors().greenA10;
      case MSXSwapDetailStatus.failed:
        return context.cvColors().redA10;
      default:
        return context.cvColors().bgFirst;
    }
  }

  Color statusTextColor(BuildContext context) {
    switch (swapStatus) {
      case MSXSwapDetailStatus.swapping:
        return context.cvColors().main;
      case MSXSwapDetailStatus.succeed:
        return context.cvColors().green;
      case MSXSwapDetailStatus.failed:
        return context.cvColors().red;
      default:
        return context.cvColors().textFirst;
    }
  }

  MSXSwapDetailStatus get swapStatus {
    if(status != null) {
      status = status?.toUpperCase();
      switch (status) {
        case 'COMMIT':
        case 'PENDING':
          return MSXSwapDetailStatus.swapping;
        case 'SUCCESS':
          return MSXSwapDetailStatus.succeed;
        case 'FAIL':
          return MSXSwapDetailStatus.failed;
      }
    }

    return MSXSwapDetailStatus.unknow;
  }

  String get swapDuration {
    if(txTime == null || createAt == null) {
      return '1';
    }

    int createTimeSecond = createAt!;
    if(createAt.toString().length == 13) {
      createTimeSecond = (createTimeSecond / 1000).floor();
    }

    int txTimeSecond = txTime!;
    if(txTime.toString().length == 13) {
      txTimeSecond = (txTimeSecond / 1000).floor();
    }

    int second = txTimeSecond - createTimeSecond;
    if(second < 1) {
      return '1';
    } else {
      return second.toString();
    }
  }

  // 接收数量需使用此字段，进行中/失败时toTokenAmount无值
  String? get _usedToTokenAmount {
    if(toTokenAmount != null) {
      return toTokenAmount;
    }

    return estToTokenAmount;
  }

  // 9月29号沟通确认，发送数量需使用此字段，跟to的逻辑不同
  String? get _usedFromTokenAmount {
    return estFromTokenAmount;
  }

  String get displayToAmount {
    String toAmountStr =
        displayAmount(_usedToTokenAmount, toTokenDecimals, '+', toTokenSymbol ?? '');
    return toAmountStr;
  }

  String get displayFromAmount {
    String fromAmountStr = displayAmount(
        _usedFromTokenAmount, fromTokenDecimals, '-', fromTokenSymbol ?? '');
    return fromAmountStr;
  }

  String get displayFromAmountNoPrefix {
    String fromAmountStr = displayAmount(
        _usedFromTokenAmount, fromTokenDecimals, '', fromTokenSymbol ?? '');
    return fromAmountStr;
  }

  String displayAmount(String? amountStr, int? decimals, String prefix, String tokenSymbol) {
    if(amountStr == null) {
      return '';
    }

    double val = amountByHandleDecimals(amountStr, decimals).toDouble();
    String formatValue = MSXNumberUtils.commonAmountFormatNumber(input : val, decimalDigits: 8);
    formatValue = removeNumTailZero(formatValue);
    formatValue = '${prefix}${formatValue}';
    if(tokenSymbol.isNotEmpty) {
      formatValue = '${formatValue} ${tokenSymbol}';
    }

    return formatValue;
  }

  String amountByHandleDecimals(String? amountStr, int? decimals) {
    if (amountStr == null) {
      return '';
    }

    double amount = amountStr.toDouble();
    // 与服务端沟通，未返回的情况默认用18位
    int zerosCount = 18;
    if (decimals != null && decimals > 0) {
      zerosCount = decimals;
    }
    int decVal = 1 * pow(10, zerosCount).toInt();
    double val = amount / decVal;
    return val.toStringAsFixed(18);
  }

  //执行价格
  //EG: 1 USDT =0.001175 BNB
  String get swapPrice {
    String? fromAmount = _usedFromTokenAmount;
    String? toAmount = _usedToTokenAmount;
    if(fromAmount == null || toAmount == null) {
      return '--';
    }

    double toVal = amountByHandleDecimals(toAmount, toTokenDecimals).toDouble();
    double fromVal = amountByHandleDecimals(fromAmount, fromTokenDecimals).toDouble();
    if(fromVal == 0) {
      return '--';
    }

    double rate = toVal / fromVal;
    String swapPriceStr = '1';
    swapPriceStr = appendSymbolIfNotNullOrEmpty(swapPriceStr, fromTokenSymbol);
    String rateStr = MSXNumberUtils.commonAmountFormatNumber(input : rate.toStringAsFixed(18), decimalDigits: 6);
    rateStr = removeNumTailZero(rateStr);
    // 前导超过4（包括4）时缩写，有效数字显示2位
    // Eg：0.0000012  展示  0.0{5}12
    if(rate < 0.0001) {
      String smallDisplayStr = formatSmallDecimalPart(rate);
      if(smallDisplayStr.isNotEmpty) {
        rateStr = smallDisplayStr;

      }
    }

    swapPriceStr = '${swapPriceStr} =${rateStr}';
    swapPriceStr = appendSymbolIfNotNullOrEmpty(swapPriceStr, toTokenSymbol);
    return swapPriceStr;
  }

  // 前导超过4（包括4）时缩写，有效数字显示2位
  // Eg：0.0000012  展示  0.0{5}12
  String formatSmallDecimalPart(double val) {
    String formatValue = '';
    String valStr = val.toStringAsFixed(18);
    final parts = valStr.split('.');
    String decimalPart = parts.length > 1 ? parts[1] : '';
    if(decimalPart.length > 0) {
      int count = 0 ;
      for(int i = 0; i < decimalPart.length; i++) {
        if(decimalPart[i] == '0') {
          count++;
        } else {
          break;
        }
      }
      String suffix = decimalPart.length > count ? decimalPart.substring(count) : '';
      if(decimalPart.length > count) {
        int end = decimalPart.length >= (count + 2) ? (count + 2) : decimalPart.length;
        suffix = decimalPart.substring(count, end);
      }
      formatValue = '0.0{$count}$suffix';
    }

    return formatValue;
  }

  String appendSymbolIfNotNullOrEmpty(String inputStr, String? symbol) {
    if(symbol != null && symbol.isNotEmpty) {
      return '${inputStr} ${symbol}';
    }

    return inputStr;
  }

  bool isChainMainToken(String? tokenSymbol) {
    if(tokenSymbol == null || chainSymbol == null) {
      return false;
    }
    return tokenSymbol.toUpperCase() == chainSymbol?.toUpperCase();
  }

  //滑点
  String get slippage {
    if(toTokenAmount == null || estToTokenAmount == null
    || toTokenAmount!.isEmpty || estToTokenAmount!.isEmpty) {
      return '';
    }

    String estAmount = estToTokenAmount!;
    String actualAmount = toTokenAmount!;
    // 兼容处理，服务端返回这两个值位数不同，eg：
    // estToTokenAmount: 21096115227665312415000000000000000000
    // toTokenAmount: 21073041165527742051
    if(estAmount.length > actualAmount.length) {
      estAmount = estAmount.substring(0, actualAmount.length);
    }
    double estVal = estAmount.toDouble();
    if(estVal == 0) {
      return '';
    }
    double actualVal = actualAmount.toDouble();
    double slippage = ((estVal - actualVal) / estVal) * 100;
    slippage = max(slippage, 0);
    String str = MSXNumberUtils.commonAmountFormatNumber(input : slippage, decimalDigits: 2);
    if(str.toDouble() == 0) {
      return '0%';
    }

    return '${str}%';
  }

  //矿工费
  String? get txFee {
    if(gasPrice == null
        || gasUsed == null
        || chainDecimal == null
        || chainDecimal! <= 0) {
      return '';
    }

    double price = gasPrice!.toDouble();
    double used = gasUsed!.toDouble();
    int decVal = 1 * pow(10, chainDecimal!).toInt();
    double val = price * used / decVal;
    String str = MSXNumberUtils.commonAmountFormatNumber(input : val, decimalDigits: 8);
    str = removeNumTailZero(str);
    if(chainSymbol != null && chainSymbol!.isNotEmpty) {
      str = '${str} ${chainSymbol!}';
    }
    if(txFeeDollar != null && txFeeDollar!.isNotEmpty) {
      double price = txFeeDollar!.toDouble();
      double dollarVal = val * price;
      String dollarStr = MSXNumberUtils.commonAmountFormatNumber(input : dollarVal, decimalDigits: 3);
      str = removeNumTailZero(str);
      if(dollarStr.isNotEmpty) {
        str = '${str}(\$${dollarStr})';
      }
    }

    return str;
  }

  // 需求：0做截取，移除小数末尾的0
  String removeNumTailZero(String str) {
    try {
      if (!str.contains('.')) {
        return str;
      }
      int tailZeroCount = 0;
      for (int i = str.length - 1; i >= 0; i--) {
        if (str[i] == '0') {
          tailZeroCount++;
        } else {
          if (str[i] == '.') {
            tailZeroCount++;
          }
          break;
        }
      }
      String removeTailZeroStr = str.substring(0, str.length - tailZeroCount);
      return removeTailZeroStr;
    } catch (e) {
    }
    return str;
  }

  factory Web3SwapDetailEntity.fromJson(Map<String, dynamic> json) => _$Web3SwapDetailEntityFromJson(json);

  Map<String, dynamic> toJson() => _$Web3SwapDetailEntityToJson(this);

}