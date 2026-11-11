import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_pay/msx_widgets/msx_payment_attachment.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('卡申请及 KRW 申诉沿用图片和视频格式限制', () async {
    for (final path in ['photo.JPG', 'photo.jpeg', 'photo.png', 'video.MOV']) {
      expect(await checkPaymentAttachment(path), isTrue, reason: path);
    }
    for (final path in ['file.pdf', 'video.mov.exe', 'photo']) {
      expect(await checkPaymentAttachment(path), isFalse, reason: path);
    }
  });

  test('卡申请及 KRW 申诉只拒绝超过各自大小限制的文件', () {
    final directory = Directory.systemTemp.createTempSync();
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/attachment.png');
    expect(exceedsPaymentAttachmentLimit(null, 1), isFalse);
    for (final limit in [1, 10]) {
      final maxBytes = limit * 1024 * 1024;
      final handle = file.openSync(mode: FileMode.write);
      try {
        handle.truncateSync(maxBytes);
        expect(exceedsPaymentAttachmentLimit(file, limit), isFalse);
        handle.truncateSync(maxBytes + 1);
        expect(exceedsPaymentAttachmentLimit(file, limit), isTrue);
      } finally {
        handle.closeSync();
      }
    }
  });
}
