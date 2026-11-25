import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';

void main() {
  group('MSXKlineStockNoticeRepository 结构化解析与边界测试', () {
    test('网关直接返回顶层 title 与 content 时，准确分离横幅标题与弹窗内容', () {
      const rawResponse = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 3,
          'title': 'MSX 关于 2026 年冬令时美股代币及合约交易时间调整的通知',
          'content': '美国将于 2026 年 11 月 1 日（周日）结束夏令时。\n•常规交易：22:30 - 次日 05:00',
          'startTime': null,
          'endTime': null,
          'createdTime': 1793761975000,
        },
      ];

      final item = MSXKlineStockNoticeRepository.parseActiveNotice(
        rawResponse,
        langKey: 'cn',
      );

      expect(item, isNotNull);
      expect(item!.id, 3);
      expect(item.displayTitle, 'MSX 关于 2026 年冬令时美股代币及合约交易时间调整的通知');
      expect(
        item.displayContent,
        '美国将于 2026 年 11 月 1 日（周日）结束夏令时。\n•常规交易：22:30 - 次日 05:00',
      );
      expect(
        MSXKlineStockNoticeRepository.parseActiveNoticeText(
          rawResponse,
          langKey: 'cn',
        ),
        'MSX 关于 2026 年冬令时美股代币及合约交易时间调整的通知',
      );
    });

    test('i18nContent 多语言字典按语言回退链准确提取对应语言的 title 与 content', () {
      const nowMs = 1793762000000;
      final payload = <String, dynamic>{
        'list': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 12,
            'status': 1,
            'startTime': nowMs - 10000,
            'endTime': nowMs + 10000,
            'i18nContent': <String, dynamic>{
              'cn': <String, dynamic>{
                'title': '简体休市提醒标题',
                'content': '简体休市提醒详情内容',
              },
              'tc': <String, dynamic>{
                'title': '繁體休市提醒標題',
                'content': '繁體休市提醒詳情內容',
              },
              'en': <String, dynamic>{
                'title': 'Market Closure Title',
                'content': 'Market Closure Full Content',
              },
            },
          },
        ],
      };

      final cnItem = MSXKlineStockNoticeRepository.parseActiveNotice(
        payload,
        langKey: 'cn',
        nowMs: nowMs,
      );
      expect(cnItem?.displayTitle, '简体休市提醒标题');
      expect(cnItem?.displayContent, '简体休市提醒详情内容');

      final tcItem = MSXKlineStockNoticeRepository.parseActiveNotice(
        payload,
        langKey: 'tc',
        nowMs: nowMs,
      );
      expect(tcItem?.displayTitle, '繁體休市提醒標題');
      expect(tcItem?.displayContent, '繁體休市提醒詳情內容');

      final enItem = MSXKlineStockNoticeRepository.parseActiveNotice(
        payload,
        langKey: 'en',
        nowMs: nowMs,
      );
      expect(enItem?.displayTitle, 'Market Closure Title');
      expect(enItem?.displayContent, 'Market Closure Full Content');
    });

    test('跳过下架记录与未开始/已过期记录，仅返回首条生效中的休市提醒', () {
      const nowMs = 1793762000000;
      final list = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'status': 0,
          'title': '已下架标题',
          'content': '已下架内容',
        },
        <String, dynamic>{
          'id': 2,
          'status': 1,
          'startTime': nowMs + 60000,
          'endTime': nowMs + 120000,
          'title': '未开始标题',
          'content': '未开始内容',
        },
        <String, dynamic>{
          'id': 3,
          'status': 1,
          'startTime': nowMs - 120000,
          'endTime': nowMs - 60000,
          'title': '已过期标题',
          'content': '已过期内容',
        },
        <String, dynamic>{
          'id': 4,
          'status': 1,
          'startTime': nowMs - 60000,
          'endTime': nowMs + 60000,
          'title': '当前生效标题',
          'content': '当前生效正文内容',
        },
      ];

      final active = MSXKlineStockNoticeRepository.parseActiveNotice(
        list,
        nowMs: nowMs,
      );
      expect(active, isNotNull);
      expect(active!.id, 4);
      expect(active.displayTitle, '当前生效标题');
      expect(active.displayContent, '当前生效正文内容');
    });

    test('支持解析 JSON 字符串格式的 i18nContent 与 ISO 时间，并在异常或空响应时安全返回 null', () async {
      final nowMs =
          DateTime.parse('2026-11-10T12:00:00Z').millisecondsSinceEpoch;
      final item = MSXKlineStockNoticeRepository.parseActiveNotice(
        <String, dynamic>{
          'records': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': '9',
              'status': '1',
              'start_time': '2026-11-10T00:00:00Z',
              'end_time': '2026-11-11T00:00:00Z',
              'i18n_content':
                  '{"zh_tw":{"noticeTitle":"繁體字串標題","desc":"繁體字串內容"}}',
            },
          ],
        },
        langKey: 'tc',
        nowMs: nowMs,
      );
      expect(item, isNotNull);
      expect(item!.id, 9);
      expect(item.displayTitle, '繁體字串標題');
      expect(item.displayContent, '繁體字串內容');

      final throwingRepo = MSXKlineStockNoticeRepository(
        fetcher: () async => throw Exception('network error'),
      );
      expect(await throwingRepo.fetchActiveNoticeText(), isEmpty);
      expect(MSXKlineStockNoticeRepository.parseActiveNotice(null), isNull);
    });

    test('手动关闭休市提醒后持久化记录，模拟重启 App 后不再返回同一公告，新公告上架时正常返回', () async {
      final persistedStore = <String, List<String>>{};
      MSXKlineStockNoticeRepository.configureDismissStorageForTest(
        reader: (key) => persistedStore[key],
        writer: (key, value) => persistedStore[key] = List<String>.from(value),
        clearMemory: true,
      );
      addTearDown(MSXKlineStockNoticeRepository.configureDismissStorageForTest);

      int activeId = 301;
      String activeTitle = '感恩节休市提醒';
      final repo = MSXKlineStockNoticeRepository(
        fetcher: () async => <Map<String, dynamic>>[
          <String, dynamic>{
            'id': activeId,
            'status': 1,
            'title': activeTitle,
            'content': '感恩节休市详情',
          },
        ],
      );

      // 首次拉取正常返回 id=301
      final firstFetch = await repo.fetchActiveNotice();
      expect(firstFetch, isNotNull);
      expect(firstFetch!.id, 301);

      // 用户点击关闭后写入持久化存储
      MSXKlineStockNoticeRepository.markNoticeDismissed(firstFetch);
      expect(
        persistedStore[MSXKlineStockNoticeRepository.dismissedNoticeStorageKey],
        contains('id:301'),
      );

      // 模拟重新打开 App（清空内存态，仅保留持久化存储）
      MSXKlineStockNoticeRepository.configureDismissStorageForTest(
        reader: (key) => persistedStore[key],
        writer: (key, value) => persistedStore[key] = List<String>.from(value),
        clearMemory: true,
      );
      expect(await repo.fetchActiveNotice(), isNull);

      // 后台上架新公告（id=302）时正常展示
      activeId = 302;
      activeTitle = '圣诞节休市提醒';
      final newNotice = await repo.fetchActiveNotice();
      expect(newNotice, isNotNull);
      expect(newNotice!.id, 302);
      expect(newNotice.displayTitle, '圣诞节休市提醒');
    });
  });
}
