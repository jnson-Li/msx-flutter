import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_auth_password_policy.dart';

void main() {
  test('新密码接受 8 和 32 位边界且必须包含数字、大小写', () {
    expect(const MSXAuthPasswordPolicy('Fixture1').valid, isTrue);
    expect(MSXAuthPasswordPolicy('A1${'b' * 30}').valid, isTrue);
    expect(const MSXAuthPasswordPolicy('Short1A').valid, isFalse);
    expect(MSXAuthPasswordPolicy('A1${'b' * 31}').valid, isFalse);
    expect(const MSXAuthPasswordPolicy('fixture1').valid, isFalse);
    expect(const MSXAuthPasswordPolicy('FIXTURE1').valid, isFalse);
    expect(const MSXAuthPasswordPolicy('FixtureX').valid, isFalse);
  });
  test('空值和空白字符不能通过新密码校验', () {
    expect(const MSXAuthPasswordPolicy('').valid, isFalse);
    expect(const MSXAuthPasswordPolicy('Fixture 1').valid, isFalse);
    expect(const MSXAuthPasswordPolicy('Fixture1\n').valid, isFalse);
  });
  test('支持键盘常见英文特殊符号，密码能正常通过校验', () {
    expect(const MSXAuthPasswordPolicy('Fixture1@#\$').valid, isTrue);
    expect(const MSXAuthPasswordPolicy('P@ssw0rd!').valid, isTrue);
    expect(const MSXAuthPasswordPolicy('A1!@#%^&*()_+-=[]{}|;:,.<>?~b').valid, isTrue);
  });
  test('中文、Emoji 表情及全角符号无法通过新密码校验', () {
    const chinesePolicy = MSXAuthPasswordPolicy('Fixture1中文');
    expect(chinesePolicy.valid, isFalse);
    expect(chinesePolicy.hasChinese, isTrue);
    expect(chinesePolicy.hasInvalidCharacters, isTrue);

    const emojiPolicy = MSXAuthPasswordPolicy('Fixture1😀');
    expect(emojiPolicy.valid, isFalse);
    expect(emojiPolicy.hasChinese, isFalse);
    expect(emojiPolicy.hasInvalidCharacters, isTrue);

    const fullWidthPolicy = MSXAuthPasswordPolicy('Fixture1！');
    expect(fullWidthPolicy.valid, isFalse);
    expect(fullWidthPolicy.hasInvalidCharacters, isTrue);
  });
}
