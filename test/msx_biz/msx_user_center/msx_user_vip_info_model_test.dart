import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';

void main() {
  test('费率解析忽略旧代理商字段', () {
    final info = MSXUserVipInfoModel.fromJson({
      'vipMakerFeeRate': 0.001,
      'vipTakerFeeRate': 0.002,
      'isAgent': 'legacy',
    });

    expect(info.vipMakerFeeRate, 0.001);
    expect(info.vipTakerFeeRate, 0.002);
  });

  test('费率缺失或为空时沿用默认值', () {
    final info = MSXUserVipInfoModel.fromJson({'vipMakerFeeRate': null});

    expect(info.vipMakerFeeRate, 0.0);
    expect(info.vipTakerFeeRate, 0.0);
  });
}
