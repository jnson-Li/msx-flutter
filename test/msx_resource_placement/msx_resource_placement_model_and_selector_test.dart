import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_main_page.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_display_store.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_router.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_user_segment_service.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  group('新平台资源位 DTO 归一化与 5 主 Tab 页面映射', () {
    test('主页面 5 个底部 Tab 按顺序一一映射 home/market/trade/wallet/assets', () {
      expect(kMSXMainTabResourcePages, const <MSXResourcePage>[
        MSXResourcePage.home,
        MSXResourcePage.market,
        MSXResourcePage.trade,
        MSXResourcePage.wallet,
        MSXResourcePage.assets,
      ]);
      expect(normalizeResourcePage('wallet'), MSXResourcePage.wallet);
      expect(normalizeResourcePage('xcard'), MSXResourcePage.wallet);
      expect(normalizeResourcePage('assets'), MSXResourcePage.assets);
      expect(
        normalizeResourcePages('home,trade,wallet,assets'),
        const <MSXResourcePage>[
          MSXResourcePage.home,
          MSXResourcePage.trade,
          MSXResourcePage.wallet,
          MSXResourcePage.assets,
        ],
      );
    });

    test('兼容 biz-app camelCase、字符串化 i18nContent、freqMinutes 与相对图片域名补齐', () {
      final rawResponse = <String, dynamic>{
        'globalConfig': <String, dynamic>{
          'configValue': 45,
          'status': 2,
        },
        'list': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 101,
            'name': '全图活动海报',
            'platform': 2,
            'status': 1,
            'page': 'home,trade',
            'startTime': 1700000000000,
            'endTime': 1800000000000,
            'sort': 1,
            'isLogin': 1,
            'targetUserType': 2,
            'userSubType': 'new,no_deposit',
            'freqType': 2,
            'freqMinutes': 120,
            'isGlobalFreq': 0,
            'contentMode': 2,
            'isDarkMode': 1,
            'appUrl': 'msxpro://app.com/futures/trade?symbol=BTCUSDT',
            'i18nContent': jsonEncode(<String, dynamic>{
              'cn': <String, dynamic>{
                'day_icon': '/upload/poster_cn_day.png',
                'night_icon': 'https://cdn.msx.com/poster_cn_night.png',
              },
              'hk': <String, dynamic>{
                'day_icon': 'https://cdn.msx.com/poster_hk_day.png',
              },
              'en': <String, dynamic>{
                'day_icon': 'https://cdn.msx.com/poster_en_day.png',
              },
            }),
          },
          // 非移动端 platform=1 应被过滤
          <String, dynamic>{
            'id': 102,
            'platform': 1,
            'status': 1,
            'page': 'home',
            'freqType': 1,
            'contentMode': 2,
            'i18nContent': <String, dynamic>{
              'en': <String, dynamic>{
                'day_icon': 'https://cdn.msx.com/web.png'
              },
            },
          },
          // 已下线 status=2 应被过滤
          <String, dynamic>{
            'id': 103,
            'platform': 2,
            'status': 2,
            'page': 'home',
            'freqType': 1,
            'contentMode': 2,
            'i18nContent': <String, dynamic>{
              'en': <String, dynamic>{
                'day_icon': 'https://cdn.msx.com/off.png'
              },
            },
          },
        ],
      };

      expect(resolveGlobalFrequencyMinutes(rawResponse), 45);
      expect(
        resolveGlobalFrequencyMinutes(<String, dynamic>{
          'globalConfig': <String, dynamic>{'configValue': 60, 'status': 1},
        }),
        0,
      );

      final popups = normalizePopupList(
        rawResponse,
        baseHost: 'api.msx.com',
      );
      expect(popups.length, 1);

      final popup = popups.single;
      expect(popup.id, '101');
      expect(popup.pages, <MSXResourcePage>[
        MSXResourcePage.home,
        MSXResourcePage.trade,
      ]);
      expect(popup.requiresLogin, isTrue);
      expect(popup.targetUser, MSXResourceTargetUser.xcard);
      expect(popup.userSubTypes, <MSXResourceUserSubType>[
        MSXResourceUserSubType.newUser,
        MSXResourceUserSubType.noDeposit,
      ]);
      expect(popup.frequencyType, MSXPopupFrequencyType.everyNMinutes);
      expect(popup.frequencyMinutes, 120);
      expect(popup.globalFrequency, isFalse);
      expect(popup.contentMode, MSXPopupContentMode.image);
      expect(popup.darkMode, isTrue);
      expect(
        popup.dayIcons['cn'],
        'https://api.msx.com/upload/poster_cn_day.png',
      );
      expect(
        popup.nightIcons['cn'],
        'https://cdn.msx.com/poster_cn_night.png',
      );
    });

    test('悬浮球新平台 i18nContent 内嵌日夜间图标解析与多语言繁体优先回退', () {
      final floatings = normalizeFloatingList(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 501,
          'name': '新人礼包悬浮球',
          'platform': 2,
          'status': 1,
          'displayPage': 'market',
          'sort': 2,
          'appUrl': 'msxpro://app.com/welfare-center',
          'i18nContent': <String, dynamic>{
            'cn': <String, dynamic>{
              'day_icon': 'https://cdn.msx.com/float_cn.png',
              'night_icon': 'https://cdn.msx.com/float_cn_dark.png',
            },
            'hk': <String, dynamic>{
              'day_icon': 'https://cdn.msx.com/float_hk.png',
            },
            'en': <String, dynamic>{
              'day_icon': 'https://cdn.msx.com/float_en.png',
            },
          },
        },
      ]);

      expect(floatings.length, 1);
      final floating = floatings.single;

      // 繁体（zh_TW）必须严格优先命中 hk，不能误落到简体 cn
      expect(
        resolveFloatingResourceIcon(
          floating,
          isDark: false,
          language: 'zh_TW',
        ),
        'https://cdn.msx.com/float_hk.png',
      );
      // 暗黑模式下 hk 未配夜间图时回落 hk 白天图；cn 配了夜间图则命中夜间图
      expect(
        resolveFloatingResourceIcon(
          floating,
          isDark: true,
          language: 'zh_CN',
        ),
        'https://cdn.msx.com/float_cn_dark.png',
      );
      // 未配置语种（如 ja）回退英文 en
      expect(
        resolveFloatingResourceIcon(
          floating,
          isDark: false,
          language: 'ja',
        ),
        'https://cdn.msx.com/float_en.png',
      );
    });

    test('支持 platform=3（Web+App 双端投放）保留与空字符串 appUrl 自动回退 webUrl', () {
      final floatings = normalizeFloatingList(<Map<String, dynamic>>[
        // Web+App 双端浮窗（platform=3）必须保留，且 appUrl 为空字符串时自动回退 webUrl
        <String, dynamic>{
          'id': 601,
          'name': '双端活动浮窗',
          'platform': 3,
          'status': 1,
          'page': 'home',
          'appUrl': '',
          'webUrl': 'https://msx.com/en/activity/dual-end',
          'i18nContent': <String, dynamic>{
            'en': <String, dynamic>{
              'day_icon': '',
              'dayIcon': 'https://cdn.msx.com/float_both.png',
            },
          },
        },
        // 仅 Web 浮窗（platform=1）必须过滤
        <String, dynamic>{
          'id': 602,
          'name': '仅Web浮窗',
          'platform': 1,
          'status': 1,
          'page': 'home',
          'webUrl': 'https://msx.com/en/activity/web-only',
          'i18nContent': <String, dynamic>{
            'en': <String, dynamic>{
              'day_icon': 'https://cdn.msx.com/float_web.png',
            },
          },
        },
      ]);

      expect(floatings.length, 1);
      expect(floatings.single.id, '601');
      expect(floatings.single.appUrl, 'https://msx.com/en/activity/dual-end');
      expect(
        floatings.single.dayIcons['en'],
        'https://cdn.msx.com/float_both.png',
      );

      final popups = normalizePopupList(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 701,
          'platform': 3,
          'status': 1,
          'page': 'home',
          'freqType': 1,
          'contentMode': 2,
          'appUrl': '',
          'web_url': 'https://msx.com/en/activity/popup-both',
          'i18nContent': <String, dynamic>{
            'en': <String, dynamic>{
              'day_icon': 'https://cdn.msx.com/popup_both.png',
            },
          },
        },
      ]);
      expect(popups.length, 1);
      expect(popups.single.id, '701');
      expect(popups.single.appUrl, 'https://msx.com/en/activity/popup-both');
    });
  });

  group('弹窗轮转、排队不插队、全局频控豁免与下线裁剪算法', () {
    const int baseNow = 1710000000000;

    MSXPopupResource buildTestPopup({
      required String id,
      required int sort,
      List<MSXResourcePage> pages = const <MSXResourcePage>[
        MSXResourcePage.home,
      ],
      MSXPopupFrequencyType frequencyType = MSXPopupFrequencyType.everyEnter,
      int frequencyMinutes = 0,
      bool globalFrequency = true,
      MSXPopupContentMode contentMode = MSXPopupContentMode.image,
      Map<String, String>? dayIcons,
    }) {
      return MSXPopupResource(
        id: id,
        name: 'popup_$id',
        pages: pages,
        startTimeMs: null,
        endTimeMs: null,
        sort: sort,
        requiresLogin: false,
        targetUser: MSXResourceTargetUser.all,
        userSubTypes: const <MSXResourceUserSubType>[],
        frequencyType: frequencyType,
        frequencyMinutes: frequencyMinutes,
        globalFrequency: globalFrequency,
        contentMode: contentMode,
        darkMode: false,
        dayIcons: dayIcons ??
            const <String, String>{'en': 'https://cdn.msx.com/poster.png'},
        nightIcons: const <String, String>{},
        titles: const <String, String>{},
        contents: const <String, String>{},
        buttonTexts: const <String, String>{},
        appUrl: 'msxpro://app.com/welfare-center',
      );
    }

    test('轮转顺序、中途插队新增高优弹窗与新一轮防背靠背连续重复', () {
      final a = buildTestPopup(id: '1', sort: 1, globalFrequency: false);
      final b = buildTestPopup(id: '2', sort: 2, globalFrequency: false);
      final c = buildTestPopup(id: '3', sort: 3, globalFrequency: false);

      var state = MSXResourceDisplayState.empty;

      // 第 1 次进入：命中 A(1)
      final first = selectPopupForPage(
        popups: <MSXPopupResource>[a, b, c],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNow,
        isDark: false,
        language: 'en',
      );
      expect(first.popup?.id, '1');
      state = recordPopupShown(
        state: state,
        popup: first.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNow,
        cycleReset: first.cycleReset,
      );

      // 后台新增 D(sort=1)，数值 ID 为 10（验证数值比较 "2" < "10"，且 A 已展示不重播，D 优先于 B）
      final d = buildTestPopup(id: '10', sort: 1, globalFrequency: false);
      final second = selectPopupForPage(
        popups: <MSXPopupResource>[a, b, c, d],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNow + 1000,
        isDark: false,
        language: 'en',
      );
      expect(second.popup?.id, '10');
      state = recordPopupShown(
        state: state,
        popup: second.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNow + 1000,
        cycleReset: second.cycleReset,
      );

      // 接下来依次为 B(2) -> C(3)
      for (final expectedId in const <String>['2', '3']) {
        final res = selectPopupForPage(
          popups: <MSXPopupResource>[a, b, c, d],
          page: MSXResourcePage.home,
          viewer: MSXResourceViewer.guest,
          state: state,
          globalFrequencyMinutes: 0,
          nowMs: baseNow + 2000,
          isDark: false,
          language: 'en',
        );
        expect(res.popup?.id, expectedId);
        state = recordPopupShown(
          state: state,
          popup: res.popup!,
          page: MSXResourcePage.home,
          nowMs: baseNow + 2000,
          cycleReset: res.cycleReset,
        );
      }

      // 若新一轮仅剩 [C(sort=1), B(sort=2)] 且上次刚展示过 C，新一轮首项应后移 C 先弹 B 防连续重复
      final cTop = buildTestPopup(id: '3', sort: 1, globalFrequency: false);
      final nextRound = selectPopupForPage(
        popups: <MSXPopupResource>[cTop, b],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 0,
        nowMs: baseNow + 3000,
        isDark: false,
        language: 'en',
      );
      expect(nextRound.cycleReset, isTrue);
      expect(nextRound.popup?.id, '2');
    });

    test('单弹窗冷却占位不插队、时钟回拨自愈与全局频控豁免', () {
      final slowHead = buildTestPopup(
        id: '10',
        sort: 1,
        frequencyType: MSXPopupFrequencyType.everyNMinutes,
        frequencyMinutes: 5,
      );
      final secondControlled = buildTestPopup(
        id: '20',
        sort: 2,
        globalFrequency: true,
      );
      final thirdExempt = buildTestPopup(
        id: '30',
        sort: 3,
        globalFrequency: false,
      );

      var state = MSXResourceDisplayState.empty;

      // 0min: 展示 slowHead(10)，触发 60min 全局频控
      final s0 = selectPopupForPage(
        popups: <MSXPopupResource>[slowHead, secondControlled, thirdExempt],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 60,
        nowMs: baseNow,
        isDark: false,
        language: 'en',
      );
      expect(s0.popup?.id, '10');
      state = recordPopupShown(
        state: state,
        popup: s0.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNow,
        cycleReset: s0.cycleReset,
      );

      // 1min: 轮到 secondControlled(20)，但受 60min 全局频控拦截；thirdExempt(30) 不受全局频控，成功越过展示！
      final s1 = selectPopupForPage(
        popups: <MSXPopupResource>[slowHead, secondControlled, thirdExempt],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 60,
        nowMs: baseNow + 60 * 1000,
        isDark: false,
        language: 'en',
      );
      expect(s1.popup?.id, '30');
      state = recordPopupShown(
        state: state,
        popup: s1.popup!,
        page: MSXResourcePage.home,
        nowMs: baseNow + 60 * 1000,
        cycleReset: s1.cycleReset,
      );

      // 61min: 全局频控已过，轮到本轮最后一个未展示的 secondControlled(20)
      final s2 = selectPopupForPage(
        popups: <MSXPopupResource>[slowHead, secondControlled, thirdExempt],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: state,
        globalFrequencyMinutes: 60,
        nowMs: baseNow + 61 * 60 * 1000,
        isDark: false,
        language: 'en',
      );
      expect(s2.popup?.id, '20');

      // 验证排队不插队：单独队列 [slowHead(5min冷却), thirdExempt]，slowHead 刚在 t=0 展示完，t=2min 开启新一轮时轮到 slowHead 冷却中，整队静默不让 thirdExempt 插队
      var twoItemState = recordPopupShown(
        state: MSXResourceDisplayState.empty,
        popup: slowHead,
        page: MSXResourcePage.home,
        nowMs: baseNow,
        cycleReset: false,
      );
      twoItemState = recordPopupShown(
        state: twoItemState,
        popup: thirdExempt,
        page: MSXResourcePage.home,
        nowMs: baseNow + 60 * 1000,
        cycleReset: false,
      );

      final blockedAt2Min = selectPopupForPage(
        popups: <MSXPopupResource>[slowHead, thirdExempt],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: twoItemState,
        globalFrequencyMinutes: 0,
        nowMs: baseNow + 2 * 60 * 1000,
        isDark: false,
        language: 'en',
      );
      expect(blockedAt2Min.popup, isNull);

      // 设备时钟回拨（nowMs < lastShownAt）时视为异常记录不可信，自动放行自愈
      final clockSkewRecovered = selectPopupForPage(
        popups: <MSXPopupResource>[slowHead],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: twoItemState,
        globalFrequencyMinutes: 0,
        nowMs: baseNow - 10000,
        isDark: false,
        language: 'en',
      );
      expect(clockSkewRecovered.popup?.id, '10');
    });

    test('全图模式缺图自动跳过，且 pruneDisplayStateForPage 保留 shownOnce 与 floatingClosed',
        () {
      final brokenPoster = buildTestPopup(
        id: '99',
        sort: 1,
        contentMode: MSXPopupContentMode.image,
        dayIcons: const <String, String>{},
      );
      final res = selectPopupForPage(
        popups: <MSXPopupResource>[brokenPoster],
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: MSXResourceDisplayState.empty,
        globalFrequencyMinutes: 0,
        nowMs: baseNow,
        isDark: false,
        language: 'en',
      );
      expect(res.popup, isNull);

      const initialState = MSXResourceDisplayState(
        shownOnce: <String, bool>{'offline_once': true},
        floatingClosed: <String, bool>{'closed_float': true},
        cycleShownIds: <String, List<String>>{
          'home': <String>['1', 'offline_id'],
          'trade': <String>['trade_popup'],
        },
      );

      final pruned = pruneDisplayStateForPage(
        state: initialState,
        page: MSXResourcePage.home,
        knownPagePopupIds: const <String>['1'],
      );

      expect(pruned.cycleShownIds['home'], const <String>['1']);
      expect(pruned.cycleShownIds['trade'], const <String>['trade_popup']);
      expect(pruned.shownOnce['offline_once'], isTrue);
      expect(pruned.floatingClosed['closed_float'], isTrue);
    });
  });

  group('用户分群匹配、懒加载缓存、脱敏存储作用域与 msxpro:// 路由归一化', () {
    const int nowMs = 1710000000000;
    const int dayMs = 24 * 60 * 60 * 1000;

    test('matchesResourceUser 覆盖登录门槛、XCard、7天新老用户边界、KYC、未入金及未知放行', () {
      // 面向全部用户且仅勾选 requiresLogin 的资源允许向未登录访客展示（点击时引导登录，对应用例 #12/#27/#32）
      expect(
        matchesResourceUser(
          requiresLogin: true,
          targetUser: MSXResourceTargetUser.all,
          userSubTypes: const <MSXResourceUserSubType>[],
          viewer: MSXResourceViewer.guest,
          nowMs: nowMs,
        ),
        isTrue,
      );
      // 配置了特定人群定向（如 XCard 或子标签）的资源在未登录时拦截
      expect(
        matchesResourceUser(
          requiresLogin: false,
          targetUser: MSXResourceTargetUser.xcard,
          userSubTypes: const <MSXResourceUserSubType>[],
          viewer: MSXResourceViewer.guest,
          nowMs: nowMs,
        ),
        isFalse,
      );

      // 验证新老用户 7 天边界识别（对应用例 #77：不足 7 天为新用户，刚满 7 天及超过 7 天为老用户）
      const under7DaysViewer = MSXResourceViewer(
        isLoggedIn: true,
        registeredAtMs: nowMs - 7 * dayMs + 1000,
      );
      const exact7DaysViewer = MSXResourceViewer(
        isLoggedIn: true,
        registeredAtMs: nowMs - 7 * dayMs,
      );
      expect(
        matchesResourceUser(
          requiresLogin: true,
          targetUser: MSXResourceTargetUser.all,
          userSubTypes: const <MSXResourceUserSubType>[
            MSXResourceUserSubType.newUser,
          ],
          viewer: under7DaysViewer,
          nowMs: nowMs,
        ),
        isTrue,
      );
      expect(
        matchesResourceUser(
          requiresLogin: true,
          targetUser: MSXResourceTargetUser.all,
          userSubTypes: const <MSXResourceUserSubType>[
            MSXResourceUserSubType.newUser,
          ],
          viewer: exact7DaysViewer,
          nowMs: nowMs,
        ),
        isFalse,
      );
      expect(
        matchesResourceUser(
          requiresLogin: true,
          targetUser: MSXResourceTargetUser.all,
          userSubTypes: const <MSXResourceUserSubType>[
            MSXResourceUserSubType.oldUser,
          ],
          viewer: exact7DaysViewer,
          nowMs: nowMs,
        ),
        isTrue,
      );

      const unverifiedOldUser = MSXResourceViewer(
        isLoggedIn: true,
        hasXcard: false,
        kycVerified: false,
        hasDeposit: true,
        registeredAtMs: nowMs - 10 * dayMs,
      );

      // userSubTypes 为 OR 语义：[newUser, unverifiedKyc] 命中 unverifiedKyc 即放行
      expect(
        matchesResourceUser(
          requiresLogin: true,
          targetUser: MSXResourceTargetUser.nonXcard,
          userSubTypes: const <MSXResourceUserSubType>[
            MSXResourceUserSubType.newUser,
            MSXResourceUserSubType.unverifiedKyc,
          ],
          viewer: unverifiedOldUser,
          nowMs: nowMs,
        ),
        isTrue,
      );

      // 全部子标签均可判定且均不满足（既非新用户也非未入金）时拦截
      expect(
        matchesResourceUser(
          requiresLogin: true,
          targetUser: MSXResourceTargetUser.nonXcard,
          userSubTypes: const <MSXResourceUserSubType>[
            MSXResourceUserSubType.newUser,
            MSXResourceUserSubType.noDeposit,
          ],
          viewer: unverifiedOldUser,
          nowMs: nowMs,
        ),
        isFalse,
      );

      // 某项分群接口异常返回 null 时遵循「未知放行」不误伤
      const unknownDepositViewer = MSXResourceViewer(
        isLoggedIn: true,
        hasXcard: null,
        kycVerified: true,
        hasDeposit: null,
        registeredAtMs: nowMs - 60 * dayMs,
      );
      expect(
        matchesResourceUser(
          requiresLogin: true,
          targetUser: MSXResourceTargetUser.xcard,
          userSubTypes: const <MSXResourceUserSubType>[
            MSXResourceUserSubType.noDeposit,
          ],
          viewer: unknownDepositViewer,
          nowMs: nowMs,
        ),
        isTrue,
      );
    });

    test('置顶规则排序（用例 #60）与浮窗主动关闭冷却后重新露出（用例 #16）', () {
      final popups = normalizePopupList(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'sort': 1,
          'isTop': 0,
          'platform': 2,
          'status': 1,
          'page': 'home',
          'freqType': 1,
          'contentMode': 2,
          'i18nContent': <String, dynamic>{
            'en': <String, dynamic>{'day_icon': 'https://cdn.msx.com/p1.png'},
          },
        },
        <String, dynamic>{
          'id': 2,
          'sort': 5,
          'isTop': 1,
          'startTime': 1700000000000,
          'updatedAt': 1700000010000,
          'platform': 2,
          'status': 1,
          'page': 'home',
          'freqType': 1,
          'contentMode': 2,
          'i18nContent': <String, dynamic>{
            'en': <String, dynamic>{'day_icon': 'https://cdn.msx.com/p2.png'},
          },
        },
        <String, dynamic>{
          'id': 3,
          'sort': 9,
          'isTop': 1,
          'startTime': 1700000000000,
          'updatedAt': 1700000090000,
          'platform': 2,
          'status': 1,
          'page': 'home',
          'freqType': 1,
          'contentMode': 2,
          'i18nContent': <String, dynamic>{
            'en': <String, dynamic>{'day_icon': 'https://cdn.msx.com/p3.png'},
          },
        },
      ]);

      // 置顶项 #3 和 #2 优先于非置顶 #1(sort=1)，且同上架时间下 #3 更新时间更晚排第一
      final selected = selectPopupForPage(
        popups: popups,
        page: MSXResourcePage.home,
        viewer: MSXResourceViewer.guest,
        state: MSXResourceDisplayState.empty,
        globalFrequencyMinutes: 0,
        nowMs: nowMs,
        isDark: false,
        language: 'en',
      );
      expect(selected.popup?.id, '3');

      // 正式常量固定 8 小时；单测通过 cooldownMs 注入短冷却，不改生产默认值
      expect(kFloatingCloseCooldownMs, 8 * 60 * 60 * 1000);
      expect(kFloatingCloseCooldownDebugMs, 10 * 60 * 1000);
      expect(
        resolveFloatingCloseCooldownMs(overrideMs: 12345),
        12345,
      );

      final floatings = normalizeFloatingList(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 88,
          'sort': 1,
          'platform': 2,
          'status': 1,
          'page': 'home',
          'i18nContent': <String, dynamic>{
            'en': <String, dynamic>{'day_icon': 'https://cdn.msx.com/f88.png'},
          },
        },
      ]);

      final closedState = markFloatingClosed(
        state: MSXResourceDisplayState.empty,
        floatingId: '88',
        nowMs: nowMs,
      );

      // 注入短冷却：结束前 1 秒不展示，结束后重新露出
      const injectedCooldownMs = kFloatingCloseCooldownDebugMs;
      expect(
        selectFloatingForPage(
          floatings: floatings,
          page: MSXResourcePage.home,
          viewer: MSXResourceViewer.guest,
          state: closedState,
          nowMs: nowMs + injectedCooldownMs - 1000,
          isDark: false,
          language: 'en',
          cooldownMs: injectedCooldownMs,
        ),
        isNull,
      );
      expect(
        selectFloatingForPage(
          floatings: floatings,
          page: MSXResourcePage.home,
          viewer: MSXResourceViewer.guest,
          state: closedState,
          nowMs: nowMs + injectedCooldownMs,
          isDark: false,
          language: 'en',
          cooldownMs: injectedCooldownMs,
        )?.id,
        '88',
      );

      // 注入正式 8 小时：临近结束前仍隐藏，满 8 小时后露出
      expect(
        selectFloatingForPage(
          floatings: floatings,
          page: MSXResourcePage.home,
          viewer: MSXResourceViewer.guest,
          state: closedState,
          nowMs: nowMs + kFloatingCloseCooldownMs - 1000,
          isDark: false,
          language: 'en',
          cooldownMs: kFloatingCloseCooldownMs,
        ),
        isNull,
      );
      expect(
        selectFloatingForPage(
          floatings: floatings,
          page: MSXResourcePage.home,
          viewer: MSXResourceViewer.guest,
          state: closedState,
          nowMs: nowMs + kFloatingCloseCooldownMs,
          isDark: false,
          language: 'en',
          cooldownMs: kFloatingCloseCooldownMs,
        )?.id,
        '88',
      );
    });

    test('MSXResourceUserSegmentService 按需懒加载并在登出后清理缓存', () async {
      bool loggedIn = true;
      int xcardCalls = 0;
      int depositCalls = 0;

      final service = MSXResourceUserSegmentService(
        isLoginProvider: () => loggedIn,
        userInfoProvider: () => MSXUserInfoModel()
          ..userId = 889900
          ..email = 'alice@example.com'
          ..authLevel = 2
          ..regTime = '2026-10-20T00:00:00Z',
        xcardChecker: () async {
          xcardCalls++;
          return true;
        },
        depositChecker: () async {
          depositCalls++;
          return false;
        },
      );

      // 无定向资源时不触发任何私有查询
      final plainViewer = await service.resolveViewerForBundle(
        MSXResourceBundle.empty(),
      );
      expect(plainViewer.isLoggedIn, isTrue);
      expect(plainViewer.kycVerified, isTrue);
      expect(xcardCalls, 0);
      expect(depositCalls, 0);

      // 含 XCard 与 no_deposit 定向时懒加载一次并做会话内复用
      final targetedBundle = MSXResourceBundle(
        popups: normalizePopupList(<Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'platform': 2,
            'status': 1,
            'page': 'home',
            'freqType': 1,
            'targetUserType': 2,
            'userSubType': 'no_deposit',
            'contentMode': 2,
            'i18nContent': <String, dynamic>{
              'en': <String, dynamic>{'day_icon': 'https://cdn.msx.com/a.png'},
            },
          },
        ]),
        floatings: const <MSXFloatingResource>[],
        globalFrequencyMinutes: 0,
        fetchedAtMs: nowMs,
      );

      final v1 = await service.resolveViewerForBundle(targetedBundle);
      final v2 = await service.resolveViewerForBundle(targetedBundle);
      expect(v1.hasXcard, isTrue);
      expect(v2.hasDeposit, isFalse);
      expect(xcardCalls, 1);
      expect(depositCalls, 1);

      // 用户从入金页返回重进页面（refreshMutableSegments=true）：自动刷新未入金缓存（用例 #78）
      final vAfterDepositReturn = await service.resolveViewerForBundle(
        targetedBundle,
        refreshMutableSegments: true,
      );
      expect(vAfterDepositReturn.hasDeposit, isFalse);
      expect(depositCalls, 2);

      // 退出登录后绝不调用私有接口，且重新登录后重新拉取
      loggedIn = false;
      final guestViewer = await service.resolveViewerForBundle(targetedBundle);
      expect(guestViewer.isLoggedIn, isFalse);
      expect(xcardCalls, 1);

      loggedIn = true;
      await service.resolveViewerForBundle(targetedBundle);
      expect(xcardCalls, 2);
    });

    test('本地持久化作用域 Key 按环境命名空间隔离并对 UID/邮箱做 SHA-256 脱敏', () {
      final devGuestKey = buildResourceUserScopeKey(
        isLoggedIn: false,
        envName: 'develop',
      );
      final testGuestKey = buildResourceUserScopeKey(
        isLoggedIn: false,
        envName: 'test',
      );
      final userKey = buildResourceUserScopeKey(
        isLoggedIn: true,
        userId: 987654321,
        email: 'secret.user@msx.com',
        envName: 'develop',
      );

      expect(devGuestKey, 'resource_position_display_v1:develop:guest');
      expect(testGuestKey, 'resource_position_display_v1:test:guest');
      expect(devGuestKey, isNot(equals(testGuestKey)));
      expect(
        userKey.startsWith('resource_position_display_v1:develop:u_'),
        isTrue,
      );
      expect(userKey.contains('987654321'), isFalse);
      expect(userKey.contains('secret.user'), isFalse);
    });

    test('MSXResourceRouter 统一归一化 msxpro:// 内部链接并拦截非法协议', () async {
      final routedInternals = <String>[];
      final routedWebUrls = <String>[];

      final router = MSXResourceRouter(
        internalHandler: (String uri) async {
          routedInternals.add(uri);
          return true;
        },
        webViewHandler: (String url) async {
          routedWebUrls.add(url);
          return true;
        },
      );

      expect(
        await router.openUrl('msxpro://app.com/futures/trade?symbol=BTCUSDT'),
        isTrue,
      );
      expect(
        await router.openUrl('msxpro:///spot/trade?symbol=ETHUSDT'),
        isTrue,
      );
      expect(
        await router.openUrl('msxpro://welfare-center/tasks'),
        isTrue,
      );
      expect(
        await router.openUrl('https://msx.com/en/activity/spring'),
        isTrue,
      );
      expect(await router.openUrl('javascript:alert(1)'), isFalse);
      expect(await router.openUrl('   '), isFalse);

      expect(routedInternals, const <String>[
        'msxpro://app.com/futures/trade?symbol=BTCUSDT',
        'msxpro://app.com/spot/trade?symbol=ETHUSDT',
        'msxpro://app.com/welfare-center/tasks',
      ]);
      expect(routedWebUrls, const <String>[
        'https://msx.com/en/activity/spring',
      ]);
    });
  });
}
