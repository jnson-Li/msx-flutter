import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

void main() {
  setUp(() async => Lokalise.initMock());
  test('display preferences preserve contract and value modes', () {
    expect(MSXUnitType.fromInt(1), MSXUnitType.cont);
    expect(MSXUnitType.fromInt(2), MSXUnitType.amount);
    expect(MSXUnitType.fromInt(null), MSXUnitType.cont);
    expect(MSXUnitType.fromInt(-1, defaultUnit: MSXUnitType.cont),
        MSXUnitType.cont);
    expect(MSXUnitType.fromInt(3), MSXUnitType.costValue);
    expect(MSXUnitType.fromInt(4), MSXUnitType.nominalValue);
  });

  test(
      'unconfigured or unusable maxNotional does not become a zero quantity cap',
      () {
    expect(
      MSXFuturesOrderQuantity.exceedsConfiguredMaximum(
        value: Decimal.parse('0.01'),
        maximum: Decimal.zero,
        configuredLimit: Decimal.zero,
      ),
      isFalse,
    );
    expect(
      MSXFuturesOrderQuantity.exceedsConfiguredMaximum(
        value: Decimal.parse('0.01'),
        maximum: Decimal.parse('0.01'),
        configuredLimit: Decimal.parse('100'),
      ),
      isFalse,
    );
    expect(
      MSXFuturesOrderQuantity.exceedsConfiguredMaximum(
        value: Decimal.parse('0.02'),
        maximum: Decimal.parse('0.01'),
        configuredLimit: Decimal.parse('100'),
      ),
      isTrue,
    );
  });

  test('zero close maximum uses the close-quantity error, not a zero-unit cap',
      () {
    expect(
      MSXFuturesOrderQuantity.hasNoClosableAmount(
        isClose: true,
        maximum: Decimal.zero,
      ),
      isTrue,
    );
    expect(
      MSXFuturesOrderQuantity.hasNoClosableAmount(
        isClose: false,
        maximum: Decimal.zero,
      ),
      isFalse,
    );
    expect(
      MSXFuturesOrderQuantity.hasNoClosableAmount(
        isClose: true,
        maximum: Decimal.one,
      ),
      isFalse,
    );
  });

  test('quantity hint is needed only for non-empty invalid manual input', () {
    final minQty = Decimal.one;

    bool hasHint({
      required String input,
      required Decimal quantity,
      bool sliderActive = false,
    }) =>
        MSXFuturesQuantityText.hasInvalidInput(
          input: input,
          sliderActive: sliderActive,
          quantities: [quantity],
          minQty: minQty,
        );

    expect(hasHint(input: '', quantity: Decimal.zero), isFalse);
    expect(hasHint(input: '1', quantity: Decimal.one), isFalse);
    expect(hasHint(input: '0.5', quantity: Decimal.parse('0.5')), isTrue);
    expect(
      hasHint(
        input: '0.5',
        quantity: Decimal.parse('0.5'),
        sliderActive: true,
      ),
      isFalse,
    );
  });

  // 用真实中文资源验证金额与单位一起换算，避免只替换单位文字导致金额放大。
  testWidgets(
      'quantity hints use BTC and USD instead of internal contract units',
      (tester) async {
    late BuildContext localizedContext;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (context) {
        localizedContext = context;
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();
    final btc = MSXFuturesSymbolModel.fromMap({
      'underlyingType': 'U_BASED',
      'contractSize': '0.001',
      'minQty': 1,
      'baseCoin': 'btc',
      'quoteCoin': 'usdt',
    });
    expect(MSXFuturesQuantityText.minimum(localizedContext, btc),
        '最小下单 0.001 BTC');
    expect(
      MSXFuturesQuantityText.contractUnitDescription(localizedContext, btc),
      '1 张 = 0.001 BTC，最小下单 1 张（0.001 BTC）',
    );
    expect(
        MSXFuturesQuantityText.error(
            localizedContext, btc, Decimal.parse('0.0000')),
        '最小下单 0.001 BTC');
    expect(
        MSXFuturesQuantityText.error(
            localizedContext, btc, Decimal.parse('1.5')),
        '数量需为 0.001 BTC 的整数倍');
    expect(
        MSXFuturesQuantityText.inputError(
          localizedContext,
          btc,
          input: '0.',
          quantity: Decimal.zero,
          unitType: MSXUnitType.cont,
        ),
        '张数必须为整数');
    expect(
        MSXFuturesQuantityText.inputError(
          localizedContext,
          btc,
          input: '0',
          quantity: Decimal.zero,
          unitType: MSXUnitType.cont,
        ),
        '最小下单 1 张（0.001 BTC）');
    expect(
        MSXFuturesQuantityText.inputError(
          localizedContext,
          MSXFuturesSymbolModel.fromMap({
            'underlyingType': 'U_BASED',
            'contractSize': '1',
            'minQty': 1,
            'baseCoin': 'eth',
            'quoteCoin': 'usdt',
          }),
          input: '1000',
          quantity: Decimal.parse('0.5'),
          unitType: MSXUnitType.costValue,
        ),
        '最小下单 1 张（1 ETH）');
    expect(
        MSXFuturesQuantityText.inputError(
          localizedContext,
          MSXFuturesSymbolModel.fromMap({
            'underlyingType': 'U_BASED',
            'contractSize': '0.01',
            'minQty': 1,
            'baseCoin': 'eth',
            'quoteCoin': 'usdt',
            'quoteCoinDisplayPrecision': 2,
          }),
          input: '0.01',
          quantity: Decimal.zero,
          unitType: MSXUnitType.costValue,
          minimumCostValue: Decimal.one,
        ),
        '最小下单 1 张（0.01 ETH），成本价值 1.00 USDT');
    final ethContract = MSXFuturesSymbolModel.fromMap({
      'underlyingType': 'U_BASED',
      'contractSize': '0.01',
      'minQty': 1,
      'baseCoin': 'eth',
      'quoteCoin': 'usdt',
      'quoteCoinDisplayPrecision': 2,
    });
    expect(
        MSXFuturesQuantityText.inputError(
          localizedContext,
          ethContract,
          input: '10',
          quantity: Decimal.zero,
          unitType: MSXUnitType.nominalValue,
          minimumNominalValue: Decimal.fromInt(20),
        ),
        '最小下单 1 张（0.01 ETH），名义价值 20.00 USDT');
    final coin = MSXFuturesSymbolModel.fromMap({
      'underlyingType': 'COIN_BASED',
      'contractSize': 100,
      'minQty': 2,
      'baseCoin': 'btc',
      'quoteCoin': 'usd',
    });
    expect(
        MSXFuturesQuantityText.minimum(localizedContext, coin), '最小下单 200 USD');
    expect(
        MSXFuturesQuantityText.error(
            localizedContext, coin, Decimal.parse('2.5')),
        '数量需为 100 USD 的整数倍');
  });
}
