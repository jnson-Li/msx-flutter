import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_home_math.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  test('closable quantity subtracts frozen orders and clamps invalid bounds',
      () {
    for (final scenario in [
      ['10', '3', '7'],
      ['10', '10', '0'],
      ['10', '12', '0'],
      ['10', '-1', '10'],
      ['-1', '0', '0'],
      ['10', 'null', '10'],
      ['0.01', '0.003', '0.007'],
    ]) {
      final position = MSXFuturesPositionModel.fromMap({
        'positionSize': scenario[0],
        'closeOrderSize': scenario[1],
      });
      expect(MSXFuturesMath.closableQuantity(position).toString(), scenario[2]);
    }
  });

  // 使用真实 Provider 与中文校验文案，覆盖两种本位、多空及全仓/逐仓；不连接交易服务。
  for (final type in [MSXKlineMarketType.uType, MSXKlineMarketType.cType]) {
    testWidgets('close slider and maximum use available contracts for $type',
        (tester) async {
      late BuildContext context;
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Consumer(builder: (ctx, ref, child) {
          context = ctx;
          kGlobalRef = ref;
          return const SizedBox();
        }),
      )));
      await tester.pumpAndSettle();
      final provider = futuresStateProvider(type: type);
      final notifier = kGlobalRef.read(provider.notifier);
      notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'underlyingType': type.isUBased ? 'U_BASED' : 'C_BASED',
        'contractSize': type.isUBased ? 0.001 : 100,
        'minQty': 1,
        'initLeverage': 10,
        'quoteCoinDisplayPrecision': 2,
        'baseCoinDisplayPrecision': 8,
      }));

      void positions(
          {String frozen = '3',
          String margin = '60',
          String mode = 'ISOLATED'}) {
        notifier.updateAllPositionList([
          for (final side in ['LONG', 'SHORT'])
            MSXFuturesPositionModel.fromMap({
              'symbol': 'BTCUSDT',
              'positionSide': side,
              'positionType': mode,
              'positionSize': '10',
              'closeOrderSize': frozen,
              'isolatedMargin': margin,
              'leverage': 10,
              'welfareAccount': false,
            }),
        ]);
      }

      MSXFuturesState state(
              {int percent = 100,
              String count = '',
              String price = '66000',
              MSXUnitType unit = MSXUnitType.costValue}) =>
          kGlobalRef.read(provider).copyWith(
                orderSide: MSXPositionDirection.CLOSE,
                unitType: unit,
                sliderValue: percent,
                countInputValue: count,
                tickerM: MSXFuturesTickertModel.fromMap(
                    {'s': 'BTCUSDT', 'c': price}),
              );
      String? error(MSXFuturesState value, MSXLongShortDirection side) =>
          value.maximumQuantityError(context,
              longshortType: side, countUnit: 'USDT');

      for (final mode in ['ISOLATED', 'CROSSED']) {
        for (final margin in ['0', '1', '1000']) {
          positions(margin: margin, mode: mode);
          for (final side in MSXLongShortDirection.values) {
            for (final price in ['54000', '66000']) {
              final value = state(price: price);
              expect(value.getMaxOpenOrCloseZhang(side), Decimal.fromInt(7));
              expect(value.getZhang(side), Decimal.fromInt(7));
              expect(error(value, side), isNull);
              expect(state(percent: 50).getZhang(side), Decimal.fromInt(3));
              // 金额展示可以舍入，但不能允许超出真实可平张数；各单位共用同一数量校验。
              for (final unit in MSXUnitType.values) {
                final base = state(percent: 0, unit: unit, price: price);
                final tooMuch = base.getShowDecimalAmounts(Decimal.fromInt(8),
                    isLong: side.isLong);
                expect(error(base.copyWith(countInputValue: tooMuch), side),
                    isNotNull, reason: "type=$type unit=$unit side=$side price=$price amount=$tooMuch contracts=${base.copyWith(countInputValue: tooMuch).getZhang(side)}");
                expect(error(state(unit: unit, price: price), side), isNull);
              }
            }
          }
        }
      }

      // 挂单占用变化后滑杆按最新数量重算，全部冻结时给出无可平数量提示。
      positions(frozen: '9');
      expect(state().getZhang(MSXLongShortDirection.LONG), Decimal.one);
      positions(frozen: '10');
      expect(state().getZhang(MSXLongShortDirection.LONG), Decimal.zero);
      expect(error(state(), MSXLongShortDirection.LONG),
          context.l10n().toast_num_can_close_max_error);
    });
  }
}
