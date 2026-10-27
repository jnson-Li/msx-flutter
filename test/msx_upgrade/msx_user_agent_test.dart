import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  // 两个平台保留真实包名与版本，品牌字段统一为 MSX，避免误改 UA 协议结构。
  test('Android UA keeps package, OS and version with the MSX identifier', () {
    expect(
      buildMsxUserAgent(
        packageName: 'com.example.android',
        version: '1.10.0',
        isAndroid: true,
      ),
      'ex/1.10.0(com.example.android;android 1.10.0;com.msx.app;Flutter)',
    );
  });

  test('iOS UA keeps package, OS and version with the MSX identifier', () {
    expect(
      buildMsxUserAgent(
        packageName: 'com.example.ios',
        version: '2.0.0',
        isAndroid: false,
      ),
      'ex/2.0.0(com.example.ios;ios 2.0.0;com.msx.app;Flutter)',
    );
  });
}
