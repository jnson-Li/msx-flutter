import 'dart:async';

/// 麦点接口本地 mock 数据
///
/// 仅供单元测试：按接口路径返回与《麦点资讯接口文档》一致的 `data` 结构（`MSXRequest` 解包后的内容），
/// 让 mock 数据同样经过真实解析逻辑。时间戳基于调用时刻生成，保证「今天 / 昨天 / 跨天分组」
/// 等时间口径在任何日期都能看到效果。生产代码不引用本类，麦点数据全部走真实接口；
/// 单测通过 `MSXNewsPointRepository(requestExecutor: ...)` 或
/// `MSXNewsPointRepository.debugDefaultRequestExecutor` 显式注入。
class MSXNewsPointMockData {
  MSXNewsPointMockData._();

  /// 模拟网络延迟，便于观察 loading 态
  static const Duration latency = Duration(milliseconds: 350);

  /// 分类 key 约定（mock 内部使用；真实环境由后台生成，快讯分类固定 m-point-market）
  static const String marketNewsKey = 'm-point-market';
  static const String preIpoKey = 'm_point_classify_pre_ipo';
  static const String earningsKey = 'm_point_classify_earnings';
  static const String recapsKey = 'm_point_classify_recaps';
  static const String sectorsKey = 'm_point_classify_sectors';
  static const String traderKey = 'm_point_classify_trader';
  static const String companyResearchKey = 'm_point_classify_company';
  static const String outlookKey = 'm_point_classify_outlook';
  static const String yearbookKey = 'm_point_classify_yearbook';
  static const String beginnerKey = 'm_point_classify_beginner';
  static const String keyAssetsKey = 'm_point_classify_key_assets';

  /// 分页类接口的 mock 总条数
  static const int pagedTotal = 45;

  /// mock 请求执行器，签名与 `MSXNewsPointRepository` 的 requestExecutor 一致
  static Future<dynamic> execute({
    required String path,
    dynamic data,
    bool Function(dynamic error)? apiErrorHandler,
  }) async {
    await Future<void>.delayed(latency);
    final params = data is Map ? data : const {};
    return respond(path, params, now: DateTime.now());
  }

  /// 按路径生成 mock 响应（同步版本，便于单测直接断言）
  static dynamic respond(String path, Map params, {required DateTime now}) {
    if (path.endsWith('/classify/page')) return _classifyList();
    if (path.endsWith('/classify/classify-position')) {
      return _classifyPosition(params, now);
    }
    if (path.endsWith('/classify/classify-articles')) {
      return _classifyArticles(params, now);
    }
    if (path.endsWith('/classify/home-market-classify')) {
      return _homeFlashes(params, now);
    }
    if (path.endsWith('/classify/market-classify-page')) {
      return _flashPage(params, now);
    }
    if (path.endsWith('/article/selected')) return _selected(params, now);
    if (path.endsWith('/banner/page')) return _banners();
    if (path.endsWith('/article/detail')) return _detail(params, now);
    if (path.endsWith('/article/related')) return _related(params, now);
    if (path.endsWith('/article/search')) return _search(params, now);
    if (path.endsWith('/article/hot-search')) return _hotSearch(params, now);
    if (path.endsWith('/article/coin-data')) return _coinData(params);
    if (path.endsWith('/stockhome/hot_us')) return _tickerSymbols();
    return null;
  }

  // ---------------------------------------------------------------------------
  // 分类：class_key + 当前语言名称 + 英文名
  // ---------------------------------------------------------------------------

  /// 分类弹窗与首页区块的顺序（接口按 sort DESC 返回，这里直接给出最终顺序）
  static const List<List<String>> _classifies = [
    [preIpoKey, 'Pre-IPO Updates'],
    [marketNewsKey, 'Market News'],
    [sectorsKey, 'Sectors & Themes'],
    [earningsKey, 'Earnings & Events'],
    [keyAssetsKey, 'Key Assets'],
    [recapsKey, 'Recaps & Weekly'],
    [traderKey, 'Trader Insights'],
    [companyResearchKey, 'Company Research'],
    [outlookKey, 'Insights 2026 Outlook'],
    [yearbookKey, '2025 Market Yearbook'],
    [beginnerKey, 'Beginner & Education'],
  ];

  static Map<String, dynamic> _classifyBase(List<String> classify) => {
        'parent_id': 1,
        'class_key': classify[0],
        'langs': [
          {'content': classify[1], 'config_key': classify[0]}
        ],
        'class_name': classify[1],
      };

  static Map<String, dynamic> _classifyList() => {
        'list': _classifies.map(_classifyBase).toList(),
      };

  // ---------------------------------------------------------------------------
  // 首页：分类置顶、精选、首页快讯
  // ---------------------------------------------------------------------------

  /// 聚合模式下展示在首页的分类（Company Research 等只在弹窗出现）
  static const Set<String> _homeKeys = {
    preIpoKey,
    marketNewsKey,
    sectorsKey,
    earningsKey,
    keyAssetsKey,
    recapsKey,
    traderKey,
    beginnerKey,
  };

  static Map<String, dynamic> _classifyPosition(Map params, DateTime now) {
    final size = _intParam(params, 'article_size', 10);
    return {
      'list': [
        for (final classify in _classifies)
          if (_homeKeys.contains(classify[0]))
            {
              ..._classifyBase(classify),
              // 快讯分类的内容在快讯表，分类置顶接口不返回文章
              'article_list': classify[0] == marketNewsKey
                  ? null
                  : List.generate(
                      size, (index) => _article(classify[0], index, now)),
            },
      ],
    };
  }

  static Map<String, dynamic> _selected(Map params, DateTime now) {
    final size = _intParam(params, 'size', 0);
    return {
      'list': List.generate(size, (index) {
        final article = _article('featured', index, now);
        return {
          'id': article['article_id'],
          'title': article['title'],
          'abstract': article['abstract'],
          'handpick_img_url': '',
          'ctime': article['ctime'],
          'tags': [
            {'tag_key': 'tag_markets', 'content': 'Markets'}
          ],
          'alias': 'featured-$index',
          'publish_time': article['publish_time'],
          'class_name': 'Markets',
        };
      }),
    };
  }

  static Map<String, dynamic> _homeFlashes(Map params, DateTime now) {
    if (params['class_key'] != marketNewsKey) return {'list': null};
    final size = _intParam(params, 'size', 10);
    return {
      'list': List.generate(size, (index) {
        final flash = _flash(index, now);
        return {
          'id': flash['id'],
          'title': flash['title'],
          'ctime': flash['ctime']
        };
      }),
    };
  }

  // ---------------------------------------------------------------------------
  // 文章条目（UserArticle）
  // ---------------------------------------------------------------------------

  static const String _abstract =
      'Designed for investors looking to understand futures trading and practical risk management in volatile markets.';

  /// 生成某分类下第 [index] 篇文章；每篇间隔 7 小时，保证列表跨越今天、昨天与更早日期
  static Map<String, dynamic> _article(
      String classKey, int index, DateTime now) {
    final time =
        now.subtract(Duration(hours: index * 7 + 1)).millisecondsSinceEpoch;
    return {
      'article_id': _articleId(classKey, index),
      'title': _titleOf(classKey, index),
      'cover_img_url': '',
      'h5_cover_img_url': '',
      'ctime': time,
      'abstract': _abstract,
      'alias': '$classKey-$index',
      'publish_time': time,
      'class_name': _englishNameOf(classKey),
    };
  }

  /// 文章 ID：分类序号 × 1000 + 序号，详情接口据此还原分类与标题
  static int _articleId(String classKey, int index) =>
      (_classOrdinal(classKey) + 1) * 1000 + index + 1;

  static int _classOrdinal(String classKey) {
    if (classKey == 'featured') return 20;
    final ordinal = _classifies.indexWhere((e) => e[0] == classKey);
    return ordinal < 0 ? 0 : ordinal;
  }

  static String _classKeyOf(int articleId) {
    final ordinal = articleId ~/ 1000 - 1;
    if (ordinal == 20) return 'featured';
    if (ordinal < 0 || ordinal >= _classifies.length) return preIpoKey;
    return _classifies[ordinal][0];
  }

  static String _englishNameOf(String classKey) {
    for (final classify in _classifies) {
      if (classify[0] == classKey) return classify[1];
    }
    return 'Markets';
  }

  static String _titleOf(String classKey, int index) {
    switch (classKey) {
      case 'featured':
        return index.isEven
            ? 'The Beautiful Game Word Scramble'
            : 'Fed Cuts Rates by 25bps: What Comes Next';
      case preIpoKey:
        return 'MYSTONKS New User Bonus #${index + 1}';
      case earningsKey:
        const titles = [
          'Jito Foundation Holds Its First Token Holder Call',
          'South Korean Actress Hwang Jung-eum Embezzles KRW 4.3B, Final Ruling Due Sep',
          'Binance Supports Zilliqa (ZIL) Network Upgrade & Hard Fork',
          'Venom (VENOM) Unlocks ~59.26M Tokens, Accounting for',
        ];
        return titles[index % titles.length];
      case recapsKey:
        return 'MYSTONKS Weekly #${23 - index} | OpenAI Considers Leasing AMD Chips';
      case traderKey:
      case beginnerKey:
        return 'Futures Trading 101: From Getting Started to Risk Control #${index + 1}';
      default:
        return '2025 Stablecoin Landscape: Regulation, Adoption and Yield #${index + 1}';
    }
  }

  // ---------------------------------------------------------------------------
  // 分页接口（PageOK：list / count / pageIndex / pageSize）
  // ---------------------------------------------------------------------------

  static int _intParam(Map params, String key, int fallback) {
    final value = params[key];
    return value is int && value > 0 ? value : fallback;
  }

  /// 按接口行为生成分页结构：超出末页时 count 返回 0
  static Map<String, dynamic> _pageOf(Map params,
      List<Map<String, dynamic>> Function(int start, int count) build) {
    final page = _intParam(params, 'pageIndex', 1);
    final size = _intParam(params, 'pageSize', 10);
    final start = (page - 1) * size;
    final count = (pagedTotal - start).clamp(0, size);
    return {
      'list': count == 0 ? null : build(start, count),
      'count': count == 0 ? 0 : pagedTotal,
      'pageIndex': page,
      'pageSize': size,
    };
  }

  static Map<String, dynamic> _classifyArticles(Map params, DateTime now) {
    final classKey = (params['class_key'] ?? '').toString();
    if (_classifies.every((e) => e[0] != classKey)) {
      return {'list': null, 'count': 0, 'pageIndex': 1, 'pageSize': 10};
    }
    return _pageOf(
      params,
      (start, count) => List.generate(
          count, (index) => _article(classKey, start + index, now)),
    );
  }

  static const String _flashSummary =
      'Targa Resources (TRGP) is seeing increased interest from investors and '
      'institutional shareholders, with its stock trading near an all-time high. '
      'Major investors such as Goldman Sachs have recently increased their holdings, '
      'signaling growing market confidence in the midstream energy company.';

  static const List<String> _flashTitles = [
    'SBF Posts on X for the First Time Since March',
    'U.S. SEC Approves Grayscale Under "Generic Listing" Framework',
    '93% Chance of a 25bps Fed Rate Cut in October',
  ];

  /// 第 [index] 条快讯：每条间隔 3 小时，约每 8 条跨一天；偶数条为短摘要，用于验证不显示「展开」
  static Map<String, dynamic> _flash(int index, DateTime now) => {
        'id': 100000 + index + 1,
        'title': _flashTitles[index % _flashTitles.length],
        'ctime': now
            .subtract(Duration(hours: index * 3, minutes: 26))
            .millisecondsSinceEpoch,
        'summary': index.isEven
            ? 'SBF has posted on X for the first time since March.'
            : _flashSummary,
      };

  static Map<String, dynamic> _flashPage(Map params, DateTime now) {
    if (params['class_key'] != marketNewsKey) {
      return {'list': null, 'count': 0, 'pageIndex': 1, 'pageSize': 10};
    }
    return _pageOf(
      params,
      (start, count) =>
          List.generate(count, (index) => _flash(start + index, now)),
    );
  }

  // ---------------------------------------------------------------------------
  // 搜索、热搜与跑马灯
  // ---------------------------------------------------------------------------

  static List<Map<String, dynamic>> _searchPool(DateTime now) => [
        for (final key in [
          preIpoKey,
          recapsKey,
          traderKey,
          sectorsKey,
          beginnerKey
        ])
          for (var index = 0; index < 6; index++) _article(key, index, now),
      ];

  static Map<String, dynamic> _search(Map params, DateTime now) {
    final keyword = (params['keyword'] ?? '').toString().toLowerCase();
    final size = _intParam(params, 'size', 10).clamp(1, 50);
    final matched = _searchPool(now)
        .where((e) => e['title'].toString().toLowerCase().contains(keyword))
        .take(size)
        .map((e) => {
              'id': e['article_id'],
              'title': e['title'],
              'abstract': e['abstract'],
              'cover_img_url': '',
              'h5_cover_img_url': '',
              'ctime': e['ctime'],
              'tags': null,
              'alias': e['alias'],
              'publish_time': e['publish_time'],
              'class_name': e['class_name'],
            })
        .toList();
    return {
      'suggestions': null,
      'articles': matched.isEmpty ? null : matched,
    };
  }

  static Map<String, dynamic> _hotSearch(Map params, DateTime now) {
    final size = _intParam(params, 'size', 10).clamp(1, 50);
    return {
      'list': List.generate(size, (index) {
        final article = _article(recapsKey, index, now);
        return {
          'article_id': article['article_id'],
          'title': '🔥USDH Stablecoin Goes Live on Hyperliquid #${index + 1}',
          'alias': article['alias'],
          'publish_time': article['publish_time'],
          'class_name': article['class_name'],
        };
      }),
    };
  }

  /// 跑马灯标的：美股 7 姐妹，价格来自真实 RWA 现货行情通道
  static List<Map<String, dynamic>> _tickerSymbols() => [
        for (final code in const [
          'GOOGL',
          'AAPL',
          'NVDA',
          'MSFT',
          'AMZN',
          'META',
          'TSLA'
        ])
          // 与 hot_us 真实返回结构一致：纯代码、中英文名、图标与行情快照
          {
            'symbol': code,
            'zh_name': code,
            'en_name': code,
            'icon': '',
            'icons': {'light': '', 'dark': ''},
            'price': 185.25,
            'todaysChangePerc': 1.25,
            'open_status': 1,
          },
      ];

  // ---------------------------------------------------------------------------
  // Banner、详情与相关文章
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> _banners() => {
        'list': [
          {
            'id': 1,
            'img_url': '',
            'h5_img_url': '',
            'en_img_url': '',
            'en_h5_img_url': '',
            'link_type': 1,
            'link_url': 'https://www.msx.com/insights',
            'app_link_url': 'https://www.msx.com/insights',
            'sort': 10,
            'title': [
              {
                'lang_key': 'en',
                'content': 'Why RWA Became a Key Narrative in 2025'
              }
            ],
            'content': null,
            'abstract': null,
            'platform': 3,
            'position': '1',
            'banner_type': 'notice',
            'class_name': 'MSX Research',
            'alias': '',
          },
          {
            'id': 2,
            'img_url': '',
            'h5_img_url': '',
            'en_img_url': '',
            'en_h5_img_url': '',
            'link_type': 1,
            'link_url': '',
            'sort': 9,
            'title': [
              {'lang_key': 'en', 'content': "Pre-IPO: SpaceX's Impending IPO"}
            ],
            'platform': 3,
            'position': '1',
            'banner_type': 'activity',
            'class_name': 'Pre-IPO Updates',
            'alias': '',
          },
        ],
      };

  static const String _detailBody = '<p>$_flashSummary</p>'
      '<p>This is more than just a typical new asset listing. For users participating '
      'in early-stage Pre-IPO opportunities, CBRS.M provides a real-world example of '
      'completing the full journey from subscription to public-market trading in just '
      'over two months, offering a clearer reference for future Pre-IPO projects.</p>';

  /// 文章详情：偶数文章挂关联标的与标签，奇数文章不挂，用于验证空区块不渲染；
  /// 未知 ID 按接口行为返回全零对象
  static Map<String, dynamic> _detail(Map params, DateTime now) {
    final id = _intParam(params, 'id', 0);
    if (id <= 0) return _emptyDetail();
    final classKey = _classKeyOf(id);
    final index = (id % 1000 - 1).clamp(0, 999);
    final article = _article(classKey, index, now);
    final withExtras = id.isEven;
    return {
      'id': id,
      'class_id': 1,
      'class_key': classKey,
      'class_name': article['class_name'],
      'class_name_en': article['class_name'],
      'title': [
        {
          'config_key': 'title_$id',
          'lang_key': 'en',
          'content': _titleOf(classKey, index)
        }
      ],
      'abstract': [
        {'config_key': 'abstract_$id', 'lang_key': 'en', 'content': _abstract}
      ],
      'content': [
        {
          'config_key': 'content_$id',
          'lang_key': 'en',
          'content': '$_detailBody$_detailBody'
        }
      ],
      'ctime': article['ctime'],
      'publish_time': article['publish_time'],
      'author': 'MYSTONKS Research',
      'tags': null,
      'tag_contents': withExtras
          ? [
              {'tag_key': 't1', 'content': 'Fotbal', 'lang_key': 'en'},
              {'tag_key': 't2', 'content': 'Solana', 'lang_key': 'en'},
              {'tag_key': 't3', 'content': 'DAT', 'lang_key': 'en'},
            ]
          : null,
      'coins': withExtras
          ? [
              _coin('AAPL.M-USDT', 'Apple', 1),
              _coin('GOOGL.M-USDT', 'Alphabet', 1, session: 'pre_market'),
              _coin('BTC', 'Bitcoin', 5, price: 67321.5, rate: -1.25),
            ]
          : null,
      'total_views': 0,
      'channel_stats': null,
      'alias': article['alias'],
    };
  }

  /// 币对行情接口 mock 返回
  static List<Map<String, dynamic>> _coinData(Map params) {
    final coins = params['coins'] as List? ?? const [];
    return [
      for (final item in coins)
        if (item is Map)
          _coin(
            (item['coin'] ?? '').toString(),
            (item['coin'] ?? '').toString(),
            item['coin_type'] as int? ?? 1,
            price: 185.25,
            rate: 1.25,
            session: 'regular',
          ),
    ];
  }

  /// 接口默认行情模式下价格与涨幅为 0，非 0 值模拟真实报价
  static Map<String, dynamic> _coin(String coin, String name, int type,
          {num price = 0, num rate = 0, String? session}) =>
      {
        'coin': coin,
        'coin_name': name,
        'coin_type': type,
        'current_price': price,
        'current_rate': rate,
        'pre_prices': 0,
        'pre_rate': '0',
        'is_collect': 0,
        if (type == 1 || type == 3) 'market_session': session ?? 'regular',
      };

  static Map<String, dynamic> _emptyDetail() => {
        'id': 0,
        'class_id': 0,
        'class_name': '',
        'title': null,
        'content': null,
        'abstract': null,
        'coins': null,
        'tag_contents': null,
        'publish_time': 0,
        'ctime': 0,
      };

  static Map<String, dynamic> _related(Map params, DateTime now) {
    final size = _intParam(params, 'size', 10);
    return {
      'articles': List.generate(size, (index) {
        final article = _article(recapsKey, index, now);
        return {
          'article_id': article['article_id'],
          'title': article['title'],
          'alias': article['alias'],
          'publish_time': article['publish_time'],
          'class_name': article['class_name'],
        };
      }),
    };
  }
}
