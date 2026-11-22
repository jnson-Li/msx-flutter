import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_overview_model.dart'
    as wallet;
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart' as home;
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';

void main() {
  test('退役红包业务码仍按通用安全认证协议解析', () {
    expect(MSXFaBizType.fromString('125'), MSXFaBizType.redPackLimit);
    expect(MSXFaBizType.fromString('126'), MSXFaBizType.redPack);
    expect(MSXFaBizType.redPackLimit.codeType, isNull);
    expect(MSXFaBizType.redPack.codeType, isNull);
    expect(MSXFaBizType.fromString('101'), MSXFaBizType.withdraw);
  });

  // 接口属性名与品牌命名分离：两个资产入口均使用原字段，金额字符串不转换。
  test('首页和钱包使用 jupay 属性读取 JU_PAY 资产', () {
    const amount = '9007199254740993.000000000000000001';
    final input = <String, dynamic>{
      'FUTURES_U': <String, dynamic>{},
      'FINANCE': <String, dynamic>{},
      'FUTURES_C': <String, dynamic>{},
      'CE_DEFI': <String, dynamic>{},
      'SPOT': <String, dynamic>{},
      'LEVER': <String, dynamic>{},
      'JU_PAY': {
        'totalUsdtAmount': amount,
        'totalBtcAmount': '0.000000000000000001',
        'netBtcAmount': '0.58',
      },
    };
    final overview = wallet.MSXAssets.fromJson(input);
    final homepage = home.MSXAssets.fromJson(input);
    expect(overview.jupay!.totalUsdtAmount, amount);
    expect(homepage.jupay!.totalUsdtAmount, amount);
    expect(overview.jupay!.netBtcAmount, '0.58');
    expect(homepage.jupay!.netBtcAmount, '0.58');
    expect(wallet.MSXAssets(jupay: overview.jupay).jupay, same(overview.jupay));

    input.remove('JU_PAY');
    input['msxPay'] = {'totalUsdtAmount': '1'};
    expect(wallet.MSXAssets.fromJson(input).jupay, isNull);
    expect(home.MSXAssets.fromJson(input).jupay, isNull);
  });

  test('小额兑换保留 convertJUAmount 属性和双向 JSON 字段', () {
    for (final amount in ['0', '0.000000000000000001', '9007199254740993.58']) {
      final json = <String, dynamic>{
        'currencyId': 1,
        'currency': 'BTC',
        'availableAmount': '1',
        'convertJUAmount': amount,
      };
      final model = MSXSmallAssetToJuItemModel.fromJson(json);
      expect(model.convertJUAmount, amount);
      expect(model.toJson(), json);
      expect(model.toJson().containsKey('convertMSXAmount'), isFalse);
    }
    final missing = MSXSmallAssetToJuItemModel.fromJson({
      'currencyId': 1,
      'convertMSXAmount': '2',
    });
    expect(missing.convertJUAmount, '0');
  });

  // type 使用枚举字符串持久化，必须能读取旧完整名称及无前缀名称并原样保存。
  for (final entry in {
    MSXHomeCardType.exploreJu: 'MSXHomeCardType.exploreJu',
    MSXHomeCardType.exploreJuNoLogin: 'MSXHomeCardType.exploreJuNoLogin',
  }.entries) {
    final type = entry.key;
    final persistedType = entry.value;
    test('首页卡片兼容历史缓存 $type', () {
      for (final stored in [persistedType, persistedType.split('.').last]) {
        final card =
            MSXHomeCardModel.fromJson({'id': 'fixture', 'type': stored});
        expect(card.type, type);
        expect(card.toJson()['type'], persistedType);
        expect(MSXHomeCardModel.fromJson(card.toJson()).type, type);
      }
    });
  }

  test('未知首页卡片仍使用原有默认类型', () {
    expect(MSXHomeCardModel.fromJson({'type': 'unknown'}).type,
        MSXHomeCardType.search);
    expect(MSXHomeCardModel.fromJson({}).type, MSXHomeCardType.search);
  });

  test('账户枚举和验证业务码保留原接口命名与取值', () {
    expect(MSXWalletContractApiType.JU_PAY.value, 'ju-pay');
    expect(MSXFaBizType.settingJuPayPwd.value, '140');
    expect(MSXFaBizType.jucardInfo.value, '142');
    expect(MSXFaBizType.jucardRecharge.value, '141');
    expect(MSXFaBizType.jucardCancel.value, '143');
  });

  test('旧支付和未知账户的历史账单方向不冒充现货', () {
    expect(transferDirectionAccount('JU_PAY'), MSXTransferDirectionAccount.unknown);
    expect(transferDirectionAccount('NEW_TYPE'), MSXTransferDirectionAccount.unknown);
    expect(transferDirectionAccount('SPOT'), MSXTransferDirectionAccount.spot);
    expect(transferDirectionAccount(null), MSXTransferDirectionAccount.spot);
  });

  test('Web3 切换事件保留原命名参数及默认状态', () {
    expect(MSXWeb3SwitchEvent(fromWeb3: false).goJuPay, isFalse);
    final event = MSXWeb3SwitchEvent(fromWeb3: true, goJuPay: true);
    expect(event.fromWeb3, isTrue);
    expect(event.goJuPay, isTrue);
  });
}
