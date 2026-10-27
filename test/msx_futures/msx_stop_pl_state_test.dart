import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

void main() {
  MSXFuturesStopPLState state() => MSXFuturesStopPLState(
        isHighSettings: true,
        priceType: MSXJCCoinSelectedPrice.NEW,
        isEnableP: true,
        isEnableL: true,
        isBuyLong: true,
        isProfitDelegateMarket: true,
        isLossDelegateMarket: true,
        pTriggerNormalPrice: '',
        lTriggerNormalPrice: '',
        pTriggerPrice: '',
        pDelegatePrice: '',
        lTriggerPrice: '',
        lDelegatePrice: '',
        amounts: '1',
      );

  test(
      'submit sync keeps slider-calculated trigger prices in all-position params',
      () {
    final synced = state().copyWithInputValues(
      pTriggerPrice: '105.5',
      pDelegatePrice: '',
      lTriggerPrice: '95.5',
      lDelegatePrice: '',
    );

    expect(synced.allTabParams, {
      'triggerPriceType': 'LATEST_PRICE',
      'triggerProfitPrice': '105.5',
      'triggerStopPrice': '95.5',
    });
    expect(synced.amounts, '1');
  });

  test('submit input sync preserves the latest calculated contract quantity', () {
    final synced = state().copyWith(amounts: '20').copyWithInputValues(
          pTriggerPrice: '3170.30',
          pDelegatePrice: '',
          lTriggerPrice: '2221.90',
          lDelegatePrice: '',
        );

    expect(synced.amounts, '20');
  });

  test('successful order draft reset clears normal and advanced TP/SL values', () {
    final configured = state().copyWith(
      isHighSettings: true,
      pTriggerNormalPrice: '120',
      lTriggerNormalPrice: '80',
      pTriggerPrice: '121',
      pDelegatePrice: '122',
      lTriggerPrice: '79',
      lDelegatePrice: '78',
      amounts: '3',
      isProfitDelegateMarket: false,
      isLossDelegateMarket: false,
    );

    final reset = configured.resetOrderDraft();

    expect(reset.isHighSettings, isFalse);
    expect(reset.pTriggerNormalPrice, isEmpty);
    expect(reset.lTriggerNormalPrice, isEmpty);
    expect(reset.pTriggerPrice, isEmpty);
    expect(reset.pDelegatePrice, isEmpty);
    expect(reset.lTriggerPrice, isEmpty);
    expect(reset.lDelegatePrice, isEmpty);
    expect(reset.amounts, isEmpty);
    expect(reset.isProfitDelegateMarket, isTrue);
    expect(reset.isLossDelegateMarket, isTrue);
    expect(reset.priceType, configured.priceType);
  });

  test('submit sync clears a trigger that was removed from the input', () {
    final synced = state().copyWith(pTriggerPrice: '105.5').copyWithInputValues(
          pTriggerPrice: '',
          pDelegatePrice: '',
          lTriggerPrice: '',
          lDelegatePrice: '',
        );

    expect(synced.allTabParams, {'triggerPriceType': 'LATEST_PRICE'});
  });
}
