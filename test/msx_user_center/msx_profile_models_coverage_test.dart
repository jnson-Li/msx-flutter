import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_user_center/msx_model/msx_avatar_model.dart';
import 'package:msx/msx_user_center/msx_model/msx_user_center_model.dart';

void main() {
  // 审核状态未知、允许和审核中必须保持区分，头像与昵称不得互相覆盖。
  for (final avatar in <bool?>[null, false, true]) {
    for (final nickname in <bool?>[null, false, true]) {
      test('审核状态 avatar=$avatar nickname=$nickname', () {
        final json = {'headImgIsAudit': avatar, 'nickIsAudit': nickname};
        final model = MSXReviewAvatarNickname.fromJson(json);
        expect(model.headImgIsAudit, avatar);
        expect(model.nickIsAudit, nickname);
        expect(model.toJson(), json);
      });
    }
  }
  test('未返回审核状态保持未知', () {
    expect(MSXReviewAvatarNickname.fromJson({}).toJson(), {
      'headImgIsAudit': null,
      'nickIsAudit': null,
    });
  });
  test('主用户与子账户 ID 分别解析，昵称与头像保持原文', () {
    final model = MSXNickImgModel.fromMap({
      'userId': 7,
      'accountId': 8,
      'nickName': '测试 Fixture',
      'headImg': 'avatar.png',
    });
    expect(model.userId, 7);
    expect(model.accountId, 8);
    expect(model.nickName, '测试 Fixture');
    expect(model.headImg, 'avatar.png');
    final missing = MSXNickImgModel.fromMap({});
    expect(missing.userId, isNull);
    expect(missing.accountId, isNull);
    expect(missing.nickName, isNull);
    expect(missing.headImg, isNull);
  });
  test('默认头像、标签和跟单本金上限独立解析且保留精度', () {
    final model = MSXCopyTradeSysAvatarTagsConfig.fromMap({
      'followCapitalMax': '9007199254740993.000000000000000001',
      'followCapitalMin': '0.000000000000000001',
      'tags': [
        {'id': 1, 'label': '稳健'},
        {'id': 2, 'label': 'Fixture'}
      ],
      'avatar': ['a.png', 'b.png'],
    });
    expect(model.followCapitalMax, '9007199254740993.000000000000000001');
    expect(model.followCapitalMin, '0.000000000000000001');
    expect(model.tags!.map((e) => e.id), [1, 2]);
    expect(model.tags!.map((e) => e.label), ['稳健', 'Fixture']);
    expect(model.avatarList, ['a.png', 'b.png']);
  });
  test('缺失、空列表及非列表头像标签不制造可选项', () {
    for (final json in <Map<String, dynamic>>[
      {},
      {'tags': 'bad', 'avatar': 1}
    ]) {
      final model = MSXCopyTradeSysAvatarTagsConfig.fromMap(json);
      expect(model.tags, isNull);
      expect(model.avatarList, isNull);
    }
    final empty =
        MSXCopyTradeSysAvatarTagsConfig.fromMap({'tags': [], 'avatar': []});
    expect(empty.tags, isEmpty);
    expect(empty.avatarList, isEmpty);
  });
}
