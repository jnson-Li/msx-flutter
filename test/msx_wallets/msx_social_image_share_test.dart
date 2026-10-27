import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_social_image_share.dart';

void main() {
  test('X / Telegram 原生分享目标包名与 URL scheme 固定', () {
    expect(
      MSXSocialImageShare.androidPackages(MSXSocialShareApp.x),
      ['com.twitter.android'],
    );
    expect(
      MSXSocialImageShare.androidPackages(MSXSocialShareApp.telegram),
      containsAll([
        'org.telegram.messenger',
        'org.telegram.messenger.web',
      ]),
    );
    expect(
      MSXSocialImageShare.iosSchemes(MSXSocialShareApp.x),
      contains('twitter://'),
    );
    expect(
      MSXSocialImageShare.iosSchemes(MSXSocialShareApp.telegram),
      containsAll(['tg://', 'telegram://']),
    );
    expect(MSXSocialImageShare.channelName, 'msx_social_share');
  });
}
