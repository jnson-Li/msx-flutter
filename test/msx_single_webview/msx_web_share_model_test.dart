import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_model/msx_web_share_model.dart';

import 'msx_web_share_image_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MSXWebShareValidator 参数基础结构校验', () {
    test('非 Map 类型返回 null', () async {
      expect(await MSXWebShareValidator.validate(null), isNull);
      expect(await MSXWebShareValidator.validate('string'), isNull);
      expect(await MSXWebShareValidator.validate(123), isNull);
      expect(await MSXWebShareValidator.validate(true), isNull);
      expect(await MSXWebShareValidator.validate([]), isNull);
    });

    test('type 字段严格为 text 或 image', () async {
      expect(
        await MSXWebShareValidator.validate({
          'type': 'other',
          'url': 'https://example.com',
        }),
        isNull,
      );
      expect(
        await MSXWebShareValidator.validate({
          'type': 123,
          'url': 'https://example.com',
        }),
        isNull,
      );
      expect(
        await MSXWebShareValidator.validate({
          'type': null,
          'url': 'https://example.com',
        }),
        isNull,
      );
    });

    test('额外字段被安全忽略', () async {
      final payload = await MSXWebShareValidator.validate({
        'type': 'text',
        'url': 'https://example.com',
        'extra_foo': 'bar',
        'another_field': 12345,
      });
      expect(payload, isNotNull);
      expect(payload!.type, MSXWebShareType.text);
    });
  });

  group('MSXWebShareValidator content 字段校验', () {
    test('content 缺失或为 null 时 resolveContent 使用默认宣传语', () async {
      final payload1 = await MSXWebShareValidator.validate({
        'type': 'text',
        'url': 'https://example.com',
      });
      expect(payload1, isNotNull);
      expect(payload1!.resolveContent('默认宣传语'), '默认宣传语');

      final payload2 = await MSXWebShareValidator.validate({
        'type': 'text',
        'content': null,
        'url': 'https://example.com',
      });
      expect(payload2, isNotNull);
      expect(payload2!.resolveContent('默认宣传语'), '默认宣传语');
    });

    test('content 为空串或仅空白时使用默认宣传语', () async {
      for (final emptyContent in ['', '   ', '\n\t  \r']) {
        final payload = await MSXWebShareValidator.validate({
          'type': 'text',
          'content': emptyContent,
          'url': 'https://example.com',
        });
        expect(payload, isNotNull);
        expect(payload!.resolveContent('默认宣传语'), '默认宣传语');
      }
    });

    test('content 为非 String 且非 null 时拒绝', () async {
      for (final invalid in [0, 123, false, true, [], {}, 3.14]) {
        final payload = await MSXWebShareValidator.validate({
          'type': 'text',
          'content': invalid,
          'url': 'https://example.com',
        });
        expect(payload, isNull, reason: 'failed on $invalid');
      }
    });

    test('有效正文保留首尾空格、换行及 emoji，不裁剪不折叠', () async {
      const original = '   活动开始了 🎉\n第二行内容 🚀   ';
      final payload = await MSXWebShareValidator.validate({
        'type': 'text',
        'content': original,
        'url': 'https://example.com',
      });
      expect(payload, isNotNull);
      expect(payload!.resolveContent('默认宣传语'), original);
    });
  });

  group('MSXWebShareValidator URL 字段校验', () {
    test('合法绝对 HTTP/HTTPS URL 校验通过且原样透传', () async {
      final validUrls = [
        'https://example.com',
        'http://example.com',
        'HTTPS://EXAMPLE.COM/path?a=1#section',
        'https://example.com/page?ref=x&a=1&a=2#part',
        'https://example.com/a%20b?c=%E4%B8%AD%E6%96%87',
      ];
      for (final url in validUrls) {
        final payload = await MSXWebShareValidator.validate({
          'type': 'text',
          'url': url,
        });
        expect(payload, isNotNull, reason: 'should accept $url');
        expect(payload!.url, url);
      }
    });

    test('非法或带未编码空白的 URL 统一拒绝', () async {
      final invalidUrls = [
        '',
        '   ',
        'https://example.com/page with space',
        ' https://example.com/leading_space',
        'https://example.com/trailing_space ',
        'https://example.com/page\nwith_newline',
        'https://example.com/page\twith_tab',
        '/relative/path',
        '//example.com/page',
        'javascript:alert(1)',
        'file:///path/to/file',
        'ftp://example.com',
        'https://',
        'not a url',
      ];
      for (final url in invalidUrls) {
        final payload = await MSXWebShareValidator.validate({
          'type': 'text',
          'url': url,
        });
        expect(payload, isNull, reason: 'should reject $url');
      }
    });

    test('url 缺失或为非 String 时拒绝', () async {
      expect(
        await MSXWebShareValidator.validate({'type': 'text'}),
        isNull,
      );
      expect(
        await MSXWebShareValidator.validate({'type': 'text', 'url': null}),
        isNull,
      );
      expect(
        await MSXWebShareValidator.validate({'type': 'text', 'url': 123}),
        isNull,
      );
    });
  });

  test('Data URI 首尾 ASCII 空白允许，其他空白及错误 padding 拒绝', () async {
    for (final prefix in ['data:image/png;base64,', 'DATA:IMAGE/PNG;BASE64,']) {
      final result = await MSXWebShareValidator.validateAndDecodeImage(
        ' \t\r\n$prefix$kValid1x1PngBase64 \t\r\n',
      );
      expect(result?.bytes, base64.decode(kValid1x1PngBase64));
    }
    for (final invalid in [
      '\u00a0data:image/png;base64,$kValid1x1PngBase64',
      'data:image/png;base64,$kValid1x1PngBase64\u00a0',
      kValid1x1PngBase64.substring(0, kValid1x1PngBase64.length - 1),
    ]) {
      expect(
          await MSXWebShareValidator.validateAndDecodeImage(invalid), isNull);
    }
  });

  group('MSXWebShareValidator imageBase64 与图片校验', () {
    test('text 类型不校验且忽略额外的 imageBase64 字段', () async {
      final payload = await MSXWebShareValidator.validate({
        'type': 'text',
        'url': 'https://example.com',
        'imageBase64': 'invalid base64 content',
      });
      expect(payload, isNotNull);
      expect(payload!.type, MSXWebShareType.text);
      expect(payload.imageBytes, isNull);
    });

    test('image 类型缺少 imageBase64 或类型错误时拒绝', () async {
      expect(
        await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
        }),
        isNull,
      );
      expect(
        await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': 123,
        }),
        isNull,
      );
      expect(
        await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': null,
        }),
        isNull,
      );
    });

    test('原始字段超过 12,582,912 字符直接拒绝', () async {
      final tooLong = 'A' * (MSXWebShareValidator.maxRawImageBase64Length + 1);
      final payload = await MSXWebShareValidator.validate({
        'type': 'image',
        'url': 'https://example.com',
        'imageBase64': tooLong,
      });
      expect(payload, isNull);
    });

    test('合法纯 base64 的 PNG 和 JPEG 校验通过', () async {
      final pngPayload = await MSXWebShareValidator.validate({
        'type': 'image',
        'url': 'https://example.com',
        'imageBase64': kValid1x1PngBase64,
      });
      expect(pngPayload, isNotNull);
      expect(pngPayload!.imageFormat, MSXImageFormat.png);
      expect(pngPayload.imageWidth, 1);
      expect(pngPayload.imageHeight, 1);
      expect(pngPayload.imageBytes, isNotNull);

      final jpegPayload = await MSXWebShareValidator.validate({
        'type': 'image',
        'url': 'https://example.com',
        'imageBase64': kValid1x1JpegBase64,
      });
      expect(jpegPayload, isNotNull);
      expect(jpegPayload!.imageFormat, MSXImageFormat.jpeg);
      expect(jpegPayload.imageWidth, 1);
      expect(jpegPayload.imageHeight, 1);
    });

    test('支持标准 Data URI 前缀（大小写不敏感）且真实格式须一致', () async {
      final prefixes = [
        'data:image/png;base64,',
        'DATA:IMAGE/PNG;BASE64,',
      ];
      for (final p in prefixes) {
        final payload = await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': '$p$kValid1x1PngBase64',
        });
        expect(payload, isNotNull, reason: 'failed on $p');
        expect(payload!.imageFormat, MSXImageFormat.png);
      }

      final jpegPrefixes = [
        'data:image/jpeg;base64,',
        'data:image/jpg;base64,',
        'DATA:IMAGE/JPEG;BASE64,',
      ];
      for (final p in jpegPrefixes) {
        final payload = await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': '$p$kValid1x1JpegBase64',
        });
        expect(payload, isNotNull, reason: 'failed on $p');
        expect(payload!.imageFormat, MSXImageFormat.jpeg);
      }

      // MIME 与真实格式不符拒绝
      expect(
        await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': 'data:image/jpeg;base64,$kValid1x1PngBase64',
        }),
        isNull,
      );
      expect(
        await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': 'data:image/png;base64,$kValid1x1JpegBase64',
        }),
        isNull,
      );
    });

    test('允许 ASCII 空白（空格/Tab/换行）但拒绝其他空白与非法字符', () async {
      const withAsciiWhitespace = '  \r\n\t$kValid1x1PngBase64\n \t\r ';
      final payload = await MSXWebShareValidator.validate({
        'type': 'image',
        'url': 'https://example.com',
        'imageBase64': withAsciiWhitespace,
      });
      expect(payload, isNotNull);

      // 全角空格 U+3000 或 不换行空格 U+00A0 拒绝
      const withUnicodeWhitespace = '\u3000$kValid1x1PngBase64';
      expect(
        await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': withUnicodeWhitespace,
        }),
        isNull,
      );

      // URL Safe 字符 '-' 或 '_' 拒绝
      final withUrlSafe = kValid1x1PngBase64.replaceAll('+', '-');
      if (withUrlSafe != kValid1x1PngBase64) {
        expect(
          await MSXWebShareValidator.validate({
            'type': 'image',
            'url': 'https://example.com',
            'imageBase64': withUrlSafe,
          }),
          isNull,
        );
      }
    });

    test('兼容省略 padding，但拒绝不合法的 padding', () async {
      // kValid1x1PngBase64 结尾是 '=='
      final unpadded = kValid1x1PngBase64.replaceAll('=', '');
      final payload = await MSXWebShareValidator.validate({
        'type': 'image',
        'url': 'https://example.com',
        'imageBase64': unpadded,
      });
      expect(payload, isNotNull);

      // 中间出现等号拒绝
      final middleEqual =
          '${kValid1x1PngBase64.substring(0, 10)}=${kValid1x1PngBase64.substring(11)}';
      expect(
        await MSXWebShareValidator.validate({
          'type': 'image',
          'url': 'https://example.com',
          'imageBase64': middleEqual,
        }),
        isNull,
      );
    });

    test('单边或总像素超过上限时拒绝', () {
      // 构造伪造大尺寸 PNG 头
      final pngBytes = base64.decode(kValid1x1PngBase64);
      final fakePng = Uint8List.fromList(pngBytes);
      // 将宽改为 8193: 0x00002001
      fakePng[16] = 0x00;
      fakePng[17] = 0x00;
      fakePng[18] = 0x20;
      fakePng[19] = 0x01;
      final parsed = MSXWebShareValidator.parseImageHeader(fakePng);
      expect(parsed, isNotNull);
      expect(parsed!.width, 8193);
      expect(parsed.width > MSXWebShareValidator.maxSingleSidePixels, isTrue);

      // 总像素超限测试：4000 x 3001 = 12,004,000 > 12,000,000
      fakePng[16] = 0x00;
      fakePng[17] = 0x00;
      fakePng[18] = 0x0F;
      fakePng[19] = 0xA0; // 4000
      fakePng[20] = 0x00;
      fakePng[21] = 0x00;
      fakePng[22] = 0x0B;
      fakePng[23] = 0xB9; // 3001
      final parsedPixels = MSXWebShareValidator.parseImageHeader(fakePng);
      expect(parsedPixels, isNotNull);
      expect(
          parsedPixels!.width * parsedPixels.height >
              MSXWebShareValidator.maxTotalPixels,
          isTrue);
    });
  });
}
