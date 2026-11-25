import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

class MSXStockStateController extends GetxController {
  static String stockStateUpdateId = 'stockStateUpdateId';

  String symbol;

  MSXStockStateController(this.symbol);

  MSXStockStateModel? symbolState;

  Timer? timer;

  void startTask() {
    updateSymbolState();
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      updateSymbolState();
    },
    );
  }

  void stopTask() {
    timer?.cancel();
  }

  void changeSymbol(String newSymbol) {
    symbol = newSymbol;
    updateSymbolState();
  }

  Future<void> updateSymbolState() async {
    MSXSpotMarketConfig? stock = stocksDataController.getStockSymbol(symbol);
    MSXStockStateModel? state =
        await MSXStocksApi.getStateSymbol(stock?.baseCurrency ?? '');

    if (state != null) {
      symbolState = state;
      update([stockStateUpdateId]);
    }
  }

  String getTagName(BuildContext context) {
    if (symbolState?.equityStatus == MSXEquityStatus.STOPPED.code) {
      return context.l10n().stock_symbol_state_stopped;
    } else if (symbolState?.equityStatus == MSXEquityStatus.DELISTED.code) {
      return context.l10n().stock_symbol_state_delisted;
    } else if (symbolState?.equityStatus == MSXEquityStatus.TRADING.code) {
      return context.l10n().stock_symbol_state_trading;
    } else if (symbolState?.equityStatus == MSXEquityStatus.BROKEN.code) {
      return context.l10n().stock_symbol_state_broken;
    } else if (symbolState?.equityStatus == MSXEquityStatus.CLOSED.code) {
      return context.l10n().stock_symbol_state_close;
    }
    return '';
  }

  Color getTagColor(BuildContext context) {
    if (symbolState?.equityStatus == MSXEquityStatus.STOPPED.code) {
      return context.cvColors().textError;
    } else if (symbolState?.equityStatus == MSXEquityStatus.DELISTED.code) {
      return context.cvColors().textSecond;
    } else if (symbolState?.equityStatus == MSXEquityStatus.TRADING.code) {
      return context.cvColors().green;
    } else if (symbolState?.equityStatus == MSXEquityStatus.BROKEN.code) {
      return context.cvColors().textError;
    } else if (symbolState?.equityStatus == MSXEquityStatus.CLOSED.code) {
      return context.cvColors().textSecond;
    }
    return context.cvColors().textSecond;
  }

  Color getTagBorderColor(BuildContext context) {
    if (symbolState?.equityStatus == MSXEquityStatus.STOPPED.code) {
      return context.cvColors().primaryClick;
    } else if (symbolState?.equityStatus == MSXEquityStatus.DELISTED.code) {
      return context.cvColors().borderStrong;
    } else if (symbolState?.equityStatus == MSXEquityStatus.TRADING.code) {
      return context.cvColors().textSuccess;
    } else if (symbolState?.equityStatus == MSXEquityStatus.BROKEN.code) {
      return context.cvColors().primaryClick;
    } else if (symbolState?.equityStatus == MSXEquityStatus.CLOSED.code) {
      return context.cvColors().borderStrong;
    }
    return context.cvColors().borderStrong;
  }
}

enum MSXEquityStatus {
  STOPPED(1), //停牌
  DELISTED(5), //退市
  TRADING(6), //交易中
  BROKEN(7), //熔断
  CLOSED(8); //休市

  final int code;
  const MSXEquityStatus(this.code);
}
