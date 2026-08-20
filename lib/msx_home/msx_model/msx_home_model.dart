import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';

class MSXAssetBalance {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? netBtcAmount;

  MSXAssetBalance(
      {this.totalUsdtAmount, this.totalBtcAmount, this.netBtcAmount});

  MSXAssetBalance.fromJson(Map<String, dynamic> json) {
    totalUsdtAmount = json['totalUsdtAmount'];
    totalBtcAmount = json['totalBtcAmount'];
    netBtcAmount = json['netBtcAmount'];
  }
}

class MSXAssets {
  MSXAssetBalance? spot;
  MSXAssetBalance? lever;
  MSXAssetBalance? futuresU;
  MSXAssetBalance? futuresC;
  MSXAssetBalance? finance;
  MSXAssetBalance? jupay;

  MSXAssets(
      {this.spot, this.lever, this.futuresU, this.futuresC, this.finance});

  MSXAssets.fromJson(Map<String, dynamic> json) {
    spot =
        json['SPOT'] != null ? MSXAssetBalance?.fromJson(json['SPOT']) : null;
    lever = json['LEVER'] != null
        ? MSXAssetBalance?.fromJson(json['LEVER'])
        : null;
    futuresU = json['FUTURES_U'] != null
        ? MSXAssetBalance?.fromJson(json['FUTURES_U'])
        : null;
    futuresC = json['FUTURES_C'] != null
        ? MSXAssetBalance?.fromJson(json['FUTURES_C'])
        : null;
    finance = json['FINANCE'] != null
        ? MSXAssetBalance?.fromJson(json['FINANCE'])
        : null;
    jupay = json['JU_PAY'] != null
        ? MSXAssetBalance?.fromJson(json['JU_PAY'])
        : null;
  }
}

class MSXTotalBalance {
  String? totalUsdtAmount;
  String? totalBtcAmount;
  String? totalBtcNetAmount;
  MSXAssets? assets;

  MSXTotalBalance(
      {this.totalUsdtAmount,
      this.totalBtcAmount,
      this.totalBtcNetAmount,
      this.assets});

  MSXTotalBalance.fromJson(Map<String, dynamic> json) {
    totalUsdtAmount = json['totalUsdtAmount'];
    totalBtcAmount = json['totalBtcAmount'];
    totalBtcNetAmount = json['totalBtcNetAmount'];
    assets =
        json['assets'] != null ? MSXAssets?.fromJson(json['assets']) : null;
  }
}

class MSXAssetTrend {
  String? asset;
  String? date;

  MSXAssetTrend({this.asset, this.date});

  MSXAssetTrend.fromJson(Map<String, dynamic> json) {
    asset = json['asset'];
    date = json['date'];
  }
}

/// 排行榜配置
class MSXHomeTopConfig {
  /// 涨幅榜  使用涨跌幅比例排序
  MSXHomeTopConfigItem? up;

  /// 跌幅榜 使用涨跌幅比例排序
  MSXHomeTopConfigItem? down;

  /// 热门 使用成交额排序
  MSXHomeTopConfigItem? hot;

  /// 新币榜 使用开盘时间排序
  MSXHomeTopConfigItem? newest;

  MSXHomeTopConfig({this.up, this.down, this.hot, this.newest});

  MSXHomeTopConfig.fromJson(Map<String, dynamic> json) {
    up = MSXHomeTopConfigItem.fromJson(json['up']);
    down = MSXHomeTopConfigItem.fromJson(json['down']);
    hot = MSXHomeTopConfigItem.fromJson(json['hot']);
    newest = MSXHomeTopConfigItem.fromJson(json['newest']);
  }
}

class MSXHomeTopConfigItem {
  /// 过滤报价币种
  List<String>? excludeQuoteCurrencies;

  /// 过滤标的币种
  List<String>? excludeBaseCurrencies;

  /// 过滤交易对
  List<String>? excludeSymbols;

  /// 过滤成交额小于阈值
  String? excludeVolumeLt;

  /// 置顶交易对
  List<String>? topSymbols;

  MSXHomeTopConfigItem({
    this.excludeQuoteCurrencies,
    this.excludeBaseCurrencies,
    this.excludeSymbols,
    this.excludeVolumeLt,
    this.topSymbols,
  });

  MSXHomeTopConfigItem.fromJson(Map<String, dynamic> json) {
    final quotes = json['excludeQuoteCurrencies'];
    if (quotes is List) {
      excludeQuoteCurrencies =
          quotes.mapNotNull((e) => e is String ? e : null).toList();
    }
    final bases = json['excludeBaseCurrencies'];
    if (bases is List) {
      excludeBaseCurrencies =
          bases.mapNotNull((e) => e is String ? e : null).toList();
    }
    final symbols = json['excludeSymbols'];
    if (symbols is List) {
      excludeSymbols =
          symbols.mapNotNull((e) => e is String ? e : null).toList();
    }
    excludeVolumeLt = json['excludeVolumeLt'];
    final tops = json['topSymbols'];
    if (tops is List) {
      topSymbols = tops.mapNotNull((e) => e is String ? e : null).toList();
    }
  }
}

/// 轮播图
class MSXHomeBannerModel {
  /// 日间banner
  String? dayBanner;

  /// 日间banner宽图
  String? dayBannerWid;

  /// 是否需要登录（0：否 1：是）
  int? isNeedLogin;

  /// 新版本显示标题
  String? subTitle;

  /// 新版本显示内容
  String? content;

  /// 链接
  String? link;

  /// 夜间banner
  String? nightBanner;

  /// 夜间banner宽图
  String? nightBannerWide;

  /// 标题
  String? title;

  /// 活动类别0-最新活动，1-新币上线，默认0
  int? actType;
  String? bannerId;

  MSXHomeBannerModel(
      {this.dayBanner,
      this.dayBannerWid,
      this.isNeedLogin,
      this.link,
      this.nightBanner,
      this.nightBannerWide,
      this.title,
      this.bannerId,
      this.actType});

  MSXHomeBannerModel.fromJson(Map<String, dynamic> json) {
    dayBanner = json['dayBannerWebP'] ?? json['dayBanner'];
    dayBannerWid = json['dayBannerWid'];
    isNeedLogin = json['isNeedLogin'];
    link = json['link'];
    nightBanner = json['nightBannerWebP'] ?? json['nightBanner'];
    nightBannerWide = json['nightBannerWide'];
    title = json['title'];
    actType = json['actType'];
    content = json['content'];
    subTitle = json['subTitle'];
    bannerId = json['bannerId'];
  }

  // 比较方法
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXHomeBannerModel &&
        other.dayBanner == dayBanner &&
        other.dayBannerWid == dayBannerWid &&
        other.isNeedLogin == isNeedLogin &&
        other.subTitle == subTitle &&
        other.content == content &&
        other.link == link &&
        other.nightBanner == nightBanner &&
        other.nightBannerWide == nightBannerWide &&
        other.title == title &&
        other.bannerId == bannerId &&
        other.actType == actType;
  }

  @override
  int get hashCode => Object.hash(dayBanner, dayBannerWid, isNeedLogin,
      subTitle, content, link, nightBanner, nightBannerWide, bannerId, title, actType);
}

/// 公告
class MSXHomeArticleModel {
  /// Automatically assigned when the article is created
  int? id;

  /// The MSXAPI url of the article
  String? url;

  /// The url of the article in Help Center
  String? htmlUrl;

  /// The id of the user who wrote the article (set to the user who made the request on create by default)
  int? authorId;

  /// True if comments are disabled; false otherwise
  bool? commentsDisabled;

  /// True if the translation for the current locale is a draft; false otherwise. false by default. Can be set when creating but not when updating. For updating, see Translations
  bool? draft;

  /// True if this article is promoted; false otherwise. false by default
  bool? promoted;

  /// The position of this article in the article list. 0 by default
  int? position;

  /// The sum of upvotes (+1) and downvotes (-1), which may be positive or negative
  int? voteSum;

  /// The total number of upvotes and downvotes
  int? voteCount;

  /// The id of the section to which this article belongs
  int? sectionId;

  /// The time the article was created
  String? createdAt;

  /// The time the article was last updated
  String? updatedAt;
  String? name;

  /// The title of the article
  String? title;

  /// The source (default) locale of the article
  String? sourceLocale;

  /// The locale that the article is being displayed in
  String? locale;

  /// Deprecated. Always false because the source translation is always the most up-to-date translation
  bool? outdated;
  // 'outdated_locales': [],
  /// The time the article was last edited in its displayed locale
  String? editedAt;

  /// The id of the user segment which defines who can see this article. Set to null to make it accessible to everyone
  int? userSegmentId;

  /// The id of the permission group which defines who can edit and publish this article
  int? permissionGroupId;

  /// An array of label names associated with this article. By default no label names are used. Only available on certain plans
  // 'label_names': []
  /// The body of the article
  String? body;

  MSXHomeArticleModel({
    this.id,
    this.url,
    this.htmlUrl,
    this.authorId,
    this.commentsDisabled,
    this.draft,
    this.promoted,
    this.position,
    this.voteSum,
    this.voteCount,
    this.sectionId,
    this.createdAt,
    this.updatedAt,
    this.name,
    this.title,
    this.sourceLocale,
    this.locale,
    this.outdated,
    this.editedAt,
    this.userSegmentId,
    this.permissionGroupId,
    this.body,
  });

  MSXHomeArticleModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    url = json['url'];
    htmlUrl = json['html_url'];
    authorId = json['author_id'];
    commentsDisabled = json['comments_disabled'];
    draft = json['draft'];
    promoted = json['promoted'];
    position = json['position'];
    voteSum = json['vote_sum'];
    voteCount = json['vote_count'];
    sectionId = json['section_id'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    name = json['name'];
    title = json['title'];
    sourceLocale = json['source_locale'];
    locale = json['locale'];
    outdated = json['outdated'];
    editedAt = json['edited_at'];
    userSegmentId = json['user_segment_id'];
    permissionGroupId = json['permission_group_id'];
    body = json['body'];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'html_url': htmlUrl,
      'author_id': authorId,
      'comments_disabled': commentsDisabled,
      'draft': draft,
      'promoted': promoted,
      'position': position,
      'vote_sum': voteSum,
      'vote_count': voteCount,
      'section_id': sectionId,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'name': name,
      'title': title,
      'source_locale': sourceLocale,
      'locale': locale,
      'outdated': outdated,
      'edited_at': editedAt,
      'user_segment_id': userSegmentId,
      'permission_group_id': permissionGroupId,
      'body': body,
    };
  }
}

/// 金刚区
class MSXHomeVajraModel {
  String? dayIcon;
  int? id;
  int? isNeedLogin;
  String? link;
  String? nameContent;
  String? nightIcon;
  int? isCustomize;
  int? weights;

  /// 标签 0:无，1:hot，2:new
  int? label;

  MSXHomeVajraModel(
      {this.dayIcon,
      this.id,
      this.isNeedLogin,
      this.link,
      this.nameContent,
      this.nightIcon,
      this.isCustomize,
      this.label,
      this.weights});

  MSXHomeVajraModel.fromJson(Map<String, dynamic> json) {
    dayIcon = json['dayIcon'];
    id = json['id'];
    isNeedLogin = json['isNeedLogin'];
    link = json['link'];
    nameContent = json['name'];
    nightIcon = json['nightIcon'];
    isCustomize = json['isCustomize'] ?? 1;
    label = json['label'] ?? 0;
    weights = json['weights'] ?? 999;
  }

  Map<String, dynamic> toJson() {
    return {
      'dayIcon': dayIcon,
      'id': id,
      'isNeedLogin': isNeedLogin,
      'link': link,
      'name': nameContent,
      'nightIcon': nightIcon,
      'isCustomize': isCustomize,
      'label': label,
      'weights': weights,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXHomeVajraModel &&
        other.dayIcon == dayIcon &&
        other.id == id &&
        other.isNeedLogin == isNeedLogin &&
        other.link == link &&
        other.nameContent == nameContent &&
        other.nightIcon == nightIcon &&
        other.isCustomize == isCustomize &&
        other.label == label &&
        other.weights == weights;
  }

  @override
  int get hashCode {
    return Object.hash(
      dayIcon,
      id,
      isNeedLogin,
      link,
      nameContent,
      nightIcon,
      isCustomize,
      label,
      weights,
    );
  }
}

/// 金刚区分区
class MSXHomeVajraSectionModel {
  String? name;
  List<MSXHomeVajraModel>? sonList;

  MSXHomeVajraSectionModel({this.name, this.sonList});

  MSXHomeVajraSectionModel.fromJson(Map<String, dynamic> json) {
    name = json['name'];
    final sons = json['sonList'];
    if (sons is List) {
      sonList = sons.map((e) => MSXHomeVajraModel.fromJson(e)).toList();
    }
  }
}

// 精英交易员
class MSXFuturesCopyTradeEliteLeader {
  /// 是否有更多
  bool? hasMore;
  MSXFuturesCopyTradeSortType? sotType;
  List<MSXFuturesCopyTradeLeader>? items;

  MSXFuturesCopyTradeEliteLeader({this.hasMore, this.sotType, this.items});

  MSXFuturesCopyTradeEliteLeader.fromJson(Map<String, dynamic> json) {
    hasMore = json['hasMore'];
    sotType = MSXFuturesCopyTradeSortType.fromString(json['sotType']);
    final datas = json['items'];
    if (datas is List) {
      items = datas.map((e) => MSXFuturesCopyTradeLeader.fromJson(e)).toList();
    }
  }
}

/// 跟单排序方式
enum MSXFuturesCopyTradeSortType {
  /// 智能推荐
  recommend('RECOMMEND'),

  /// 收益率
  incomeRate('INCOME_RATE'),

  /// 稳健
  steady('STEADY'),

  /// 累计跟单
  totalFollowerCount('TOTAL_FOLLOWER_COUNT'),

  /// 累计跟单
  newFollowerNumber('NEW_FOLLOWER_NUMBER'),

  /// 收益
  income('INCOME'),

  /// 跟单者收益
  followerProfit('FOLLOWER_PROFIT'),

  /// 带单规模
  followerTrade('FOLLOWER_TRADE'),

  /// 胜率
  winRate('WIN_RATE');

  final String value;

  const MSXFuturesCopyTradeSortType(this.value);

  static MSXFuturesCopyTradeSortType? fromString(dynamic value) =>
      MSXFuturesCopyTradeSortType.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 跟单筛选时长
enum MSXFuturesCopyTradeFilterDays {
  near7Days(7),
  near30Days(30),
  near90Days(90),
  near180Days(180),
  allDays(null);

  final int? value;

  const MSXFuturesCopyTradeFilterDays(this.value);

  static MSXFuturesCopyTradeFilterDays? fromString(dynamic value) =>
      MSXFuturesCopyTradeFilterDays.values
          .firstOrNullWhere((element) => element.value == value);
}

/// 交易员列表
class MSXFuturesCopyTradeLeader {
  /// 账户id
  int? accountId;

  /// 头像
  String? avatar;

  /// 图表数据
  List<MSXFuturesCopyTradeChart>? chart;

  /// 近N天
  MSXFuturesCopyTradeFilterDays? days;

  /// 累计跟随人数
  int? followNumber;

  /// 跟随人数
  String? followerCount;

  /// 跟随者收益
  String? followerProfit;

  /// 带单规模
  String? followerTrade;

  /// 收益
  String? income;

  /// 收益率
  String? incomeRate;

  /// 标签
  List<String>? label;

  /// 等级
  int? level;

  /// 等级名称
  String? levelName;

  /// 最多跟随人数
  int? maxFollowerSize;

  /// 最大回撤
  num? maxRetraction;

  /// 近30天新增跟随人数
  int? newFollowNumber;

  /// 名称
  String? nickName;

  /// 总的跟随者收益
  String? totalFollowerProfit;

  /// 总带单规模
  String? totalFollowerTrade;

  /// 胜率
  String? winRate;

  MSXFuturesCopyTradeLeader({
    this.accountId,
    this.avatar,
    this.chart,
    this.days,
    this.followNumber,
    this.followerCount,
    this.followerProfit,
    this.followerTrade,
    this.income,
    this.incomeRate,
    this.label,
    this.level,
    this.levelName,
    this.maxFollowerSize,
    this.maxRetraction,
    this.newFollowNumber,
    this.nickName,
    this.totalFollowerProfit,
    this.totalFollowerTrade,
    this.winRate,
  });

  MSXFuturesCopyTradeLeader.fromJson(Map<String, dynamic> json) {
    accountId = json['accountId'];
    avatar = json['avatar'];
    final datas = json['chart'];
    if (datas is List) {
      chart = datas.map((e) => MSXFuturesCopyTradeChart.fromJson(e)).toList();
    }
    days = MSXFuturesCopyTradeFilterDays.fromString(json['days']);
    followNumber = json['followNumber'];
    followerCount = json['followerCount'];
    followerProfit = json['followerProfit'];
    followerTrade = json['followerTrade'];
    income = json['income'];
    incomeRate = json['incomeRate'];
    final labels = json['label'];
    if (labels is List) {
      label = labels.mapNotNull((e) => e is String ? e : null).toList();
    }
    level = json['level'];
    levelName = json['levelName'];
    maxFollowerSize = json['maxFollowerSize'];
    maxRetraction = json['maxRetraction'];
    newFollowNumber = json['newFollowNumber'];
    nickName = json['nickName'];
    totalFollowerProfit = json['totalFollowerProfit'];
    totalFollowerTrade = json['totalFollowerTrade'];
    winRate = json['winRate'];
  }
}

class MSXFuturesCopyTradeChart {
  String? amount;
  int? time;

  MSXFuturesCopyTradeChart({this.amount, this.time});

  MSXFuturesCopyTradeChart.fromJson(Map<String, dynamic> json) {
    amount = json['amount'];
    time = json['time'];
  }
}

/// 悬浮广告
class MSXHomeAppFloatAd {
  String? imgFormatUrl;
  String? link;

  MSXHomeAppFloatAd({this.imgFormatUrl, this.link});

  MSXHomeAppFloatAd.fromJson(Map<String, dynamic> json) {
    link = json['link'];
    imgFormatUrl = json['imgFormatUrl'];
  }
}

class MSXHomeAdModel {
  String? code;
  String? title;
  int? dailyDisplayTimes;
  String? imgUrl;
  String? clickLink;
  String? appLanguage;

  MSXHomeAdModel(
      {this.code,
      this.title,
      this.dailyDisplayTimes,
      this.imgUrl,
      this.clickLink,
      this.appLanguage});

  MSXHomeAdModel.fromJson(Map<String, dynamic> json) {
    code = json['code'];
    title = json['title'];
    dailyDisplayTimes = json['dailyDisplayTimes'];
    imgUrl = json['imgUrl'];
    clickLink = json['clickLink'];
    appLanguage = json['appLanguage'];
  }
}

class MSXRedPacketTakeRecord {
  int? accountId;
  int? createdTime;
  int? currencyId;
  int? fromId;
  String? id;
  int? isNewUser;
  String? mobile;
  String? redPacketId;
  // [ EXPIRED, INIT, RECEIVED, TRANSFERRING, TRANSFER_FAIL ]
  String? status;
  num? takeAmount;
  int? tenantId;
  int? updatedTime;
  int? userId;

  MSXRedPacketTakeRecord({
    this.accountId,
    this.createdTime,
    this.currencyId,
    this.fromId,
    this.id,
    this.isNewUser,
    this.mobile,
    this.redPacketId,
    this.status,
    this.takeAmount,
    this.tenantId,
    this.updatedTime,
    this.userId,
  });

  MSXRedPacketTakeRecord.fromJson(Map<String, dynamic> json) {
    accountId = json['accountId'];
    createdTime = json['createdTime'];
    currencyId = json['currencyId'];
    fromId = json['fromId'];
    id = json['id'];
    isNewUser = json['isNewUser'];
    mobile = json['mobile'];
    redPacketId = json['redPacketId'];
    status = json['status'];
    takeAmount = json['takeAmount'];
    tenantId = json['tenantId'];
    updatedTime = json['updatedTime'];
    userId = json['userId'];
  }
}

class MSXQrLoginPrivateKey {
  String? qrKey;
  String? privateKey;

  MSXQrLoginPrivateKey({this.qrKey, this.privateKey});

  MSXQrLoginPrivateKey.fromJson(Map<String, dynamic> json) {
    qrKey = json['qrKey'];
    privateKey = json['privateKey'];
  }
}

class MSXQrLoginClient {
  String? clientDeviceName;
  String? clientIp;
  String? clientIpAddr;

  MSXQrLoginClient({this.clientDeviceName, this.clientIp, this.clientIpAddr});

  MSXQrLoginClient.fromJson(Map<String, dynamic> json) {
    clientDeviceName = json['clientDeviceName'];
    clientIp = json['clientIp'];
    clientIpAddr = json['clientIpAddr'];
  }
}

class MSXServerStatusModel {
  bool? flag;
  String? startTime;
  String? endTime;

  MSXServerStatusModel.fromJson(Map<String, dynamic> json) {
    flag = json['flag'];
    startTime = json['startTime'];
    endTime = json['endTime'];
  }
}
