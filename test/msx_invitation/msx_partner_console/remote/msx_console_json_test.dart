import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_error.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_json.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';

import 'msx_console_fake_request.dart';

void main() {
  group('JSON 解析', () {
    test('十进制数值：字符串保留精度，数字取最短表示，非法与缺失返回兜底值', () {
      expect(MSXConsoleJson.decimal('12486.3200000001'), '12486.3200000001');
      expect(MSXConsoleJson.decimal(' 0.58 '), '0.58');
      // 字符串原样保留末尾的 0，展示层按 Web 规则需要原始小数位数
      expect(MSXConsoleJson.decimal('86.4100'), '86.4100');
      expect(MSXConsoleJson.decimal('1e-7'), '0.0000001');
      expect(MSXConsoleJson.decimal(100.0), '100');
      expect(MSXConsoleJson.decimal(0.58), '0.58');
      expect(MSXConsoleJson.decimal(1730782), '1730782');
      expect(MSXConsoleJson.decimal(1e-7), '0.0000001');
      expect(MSXConsoleJson.decimal(null), '0');
      expect(MSXConsoleJson.decimal('abc'), '0');
      expect(MSXConsoleJson.decimal(double.nan), '0');
      expect(MSXConsoleJson.decimal(double.infinity, fallback: '--'), '--');
    });

    test('布尔标记兼容 true / 1 / "1"，时间戳兼容数字和字符串', () {
      expect(MSXConsoleJson.flag(1), isTrue);
      expect(MSXConsoleJson.flag('1'), isTrue);
      expect(MSXConsoleJson.flag(true), isTrue);
      expect(MSXConsoleJson.flag(0), isFalse);
      expect(MSXConsoleJson.flag(null), isFalse);
      expect(
        MSXConsoleJson.time('1761459600000'),
        DateTime.fromMillisecondsSinceEpoch(1761459600000),
      );
      expect(MSXConsoleJson.time(0), isNull);
      expect(MSXConsoleJson.time('x'), isNull);
    });

    test('游标分页：下一页游标取本页最后一条 id，没有下一页时 hasMore 为 false', () {
      final page = MSXConsoleJson.cursorPage(
        {
          'hasNext': true,
          'items': [
            {'id': 11, 'v': 'a'},
            {'id': 12, 'v': 'b'},
            'bad item',
          ],
        },
        (item) => item['v'] as String,
      );
      expect(page.items, ['a', 'b']);
      expect(page.hasMore, isTrue);
      expect(page.nextCursor, '12');

      final last = MSXConsoleJson.cursorPage(
        {'hasNext': false, 'items': []},
        (item) => item,
      );
      expect(last.items, isEmpty);
      expect(last.hasMore, isFalse);
      expect(last.nextCursor, isNull);

      expect(MSXConsoleJson.cursorPage(null, (item) => item).items, isEmpty);
    });
  });

  group('查询时间范围', () {
    final range = MSXConsoleDateRange.custom(
      DateTime(2026, 10, 1),
      DateTime(2026, 10, 3),
    );

    test('列表按当地日期取开始日 0 点至结束日 23:59:59.999', () {
      final time = MSXConsoleTimeRange.localDays(range);
      expect(time.start, DateTime(2026, 10, 1).millisecondsSinceEpoch);
      expect(
        time.end,
        DateTime(2026, 10, 3, 23, 59, 59, 999).millisecondsSinceEpoch,
      );
    });

    test('看板概览按 UTC 自然日取起止，全部时间不传', () {
      final time = MSXConsoleTimeRange.utcDays(range);
      expect(time.start, DateTime.utc(2026, 10, 1).millisecondsSinceEpoch);
      expect(
        time.end,
        DateTime.utc(2026, 10, 3, 23, 59, 59, 999).millisecondsSinceEpoch,
      );
      final all = MSXConsoleTimeRange.utcDays(const MSXConsoleDateRange.all());
      expect(all.start, isNull);
      expect(all.end, isNull);
    });
  });

  group('Repository', () {
    test('空参数不发送，业务错误自行处理、登录失效交给全局处理', () async {
      final request = FakeConsoleRequest();
      await fakeConsoleRepository(request).commissionDetail({
        'uid': '',
        'startTime': null,
        'bizType': 2,
        'fromId': null,
      });
      final call = request.lastCall('/ex/invite/partner/commission');
      expect(call.query, {'bizType': 2});

      final handler = call.errorHandler!;
      final options = RequestOptions(path: '/');
      expect(
        handler(MSXJCBizError.jc3(
          requestOptions: options,
          code: '500',
          ma: const [],
          reason: 'COSMOS_1031',
        )),
        isTrue,
      );
      expect(
        handler(MSXJCBizError.unauthorized(
          requestOptions: options,
          code: '401',
          reason: 'unauthorized',
        )),
        isFalse,
      );
    });

    test('业务错误码取自接口 msg，非业务错误为空', () {
      final error = MSXJCBizError.jc3(
        requestOptions: RequestOptions(path: '/'),
        code: '500',
        ma: const [],
        reason: 'COSMOS_1031',
      );
      expect(
          MSXConsoleErrorCode.of(error), MSXConsoleErrorCode.inviteCodeExists);
      expect(MSXConsoleErrorCode.of(StateError('x')), isNull);
    });
  });
}
