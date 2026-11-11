import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_json.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_links.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';

/// 数据看板接口实现，字段与 Web 合伙人后台数据看板一致。
class MSXConsoleDashboardRemoteDataSource
    implements MSXConsoleDashboardDataSource {
  MSXConsoleDashboardRemoteDataSource({
    MSXPartnerConsoleRepository? repository,
    String Function(String code)? inviteLink,
  })  : _repository = repository ?? MSXPartnerConsoleRepository(),
        _inviteLink = inviteLink ?? MSXConsoleLinks.invite;

  final MSXPartnerConsoleRepository _repository;
  final String Function(String code) _inviteLink;

  /// 看板只展示最近 3 条注册
  static const registrationLimit = 3;

  /// 趋势图对应的 daily-data types 参数和响应字段名
  static const _trendTypes = {
    MSXDashboardTrendKind.newUsers: 0,
    MSXDashboardTrendKind.volume: 1,
    MSXDashboardTrendKind.fee: 2,
    MSXDashboardTrendKind.commission: 3,
  };
  static const _trendKeys = {
    MSXDashboardTrendKind.newUsers: 'newUserData',
    MSXDashboardTrendKind.volume: 'tradeData',
    MSXDashboardTrendKind.fee: 'tradeFeeData',
    MSXDashboardTrendKind.commission: 'commissionData',
  };

  @override
  Future<MSXDashboardSummary> fetchSummary(MSXConsoleDateRange range) async {
    final time = MSXConsoleTimeRange.utcDays(range);
    final results = await Future.wait([
      _repository.dataBoardOverview(startTime: time.start, endTime: time.end),
      _repository.partnerInviteCode(),
      _fetchRegistrations(),
    ]);
    final overview = MSXConsoleJson.map(results[0]);
    final code = MSXConsoleJson.string(
      MSXConsoleJson.map(results[1])['inviteCode'],
    );
    return MSXDashboardSummary(
      rebate: MSXDashboardRebate(
        contractSelf:
            MSXConsoleJson.string(overview['partnerFutureSelfCommissionRate']),
        contractFriend: MSXConsoleJson.string(
            overview['partnerFutureInviteeCommissionRate']),
        spotSelf:
            MSXConsoleJson.string(overview['partnerSpotSelfCommissionRate']),
        spotFriend:
            MSXConsoleJson.string(overview['partnerSpotInviteeCommissionRate']),
      ),
      overview: MSXDashboardOverview(
        commission: MSXConsoleJson.decimal(overview['commission']),
        selfCommission:
            MSXConsoleJson.decimal(overview['selfCommissionAmountU']),
        fee: MSXConsoleJson.decimal(overview['fee']),
        directUsers: MSXConsoleJson.decimal(overview['directSubUser']),
        directVolume: MSXConsoleJson.decimal(overview['directSubTradeAmount']),
        indirectVolume:
            MSXConsoleJson.decimal(overview['indirectSubTradeAmount']),
        directClients: MSXConsoleJson.decimal(overview['directSubDirectUser']),
        subPartners: MSXConsoleJson.decimal(overview['directSubPartnerUser']),
      ),
      invite: MSXDashboardInvite(
        code: code,
        link: code.isEmpty ? '' : _inviteLink(code),
      ),
      registrations: results[2] as List<MSXDashboardRegistration>,
    );
  }

  /// 最近注册与概览分开加载：失败时只清空这一块，不影响看板其余数据。
  Future<List<MSXDashboardRegistration>> _fetchRegistrations() async {
    try {
      final json = await _repository.dataBoardRecentRegister(
        limit: registrationLimit,
      );
      return MSXConsoleJson.list(MSXConsoleJson.map(json)['items'])
          .map(_registration)
          .whereType<MSXDashboardRegistration>()
          .toList();
    } catch (error) {
      logger.e('partner console recent register failed: '
          'errorType=${error.runtimeType}');
      return const [];
    }
  }

  MSXDashboardRegistration? _registration(Map<String, dynamic> item) {
    final registeredAt = MSXConsoleJson.time(item['registerTime']);
    if (registeredAt == null) {
      return null;
    }
    final role = MSXConsoleJson.string(item['role']);
    return MSXDashboardRegistration(
      uid: MSXConsoleJson.string(item['userId']),
      role: role == 'PARTNER' || role == 'CHANNEL'
          ? MSXDashboardInviteeRole.partner
          : MSXDashboardInviteeRole.directClient,
      registeredAt: registeredAt,
      contractTraded: MSXConsoleJson.flag(item['isFutureTrade']),
      spotTraded: MSXConsoleJson.flag(item['isSpotTrade']),
    );
  }

  @override
  Future<MSXDashboardTrend> fetchTrend(
    MSXDashboardTrendKind kind,
    int days, {
    required DateTime now,
  }) async {
    final json = await _repository.dataBoardDailyData(
      days: days,
      type: _trendTypes[kind]!,
    );
    final data = MSXConsoleJson.map(MSXConsoleJson.map(json)[_trendKeys[kind]]);
    final infos = MSXConsoleJson.list(data['dateInfos']);
    // 新增用户与 Web 一致只画注册人数（first）和首次交易人数（third）两条曲线，
    // second 不展示；其余三张图为总计 / 合伙人 / 直客
    final lines = kind == MSXDashboardTrendKind.newUsers
        ? const ['first', 'third']
        : const ['first', 'second', 'third'];
    final today = MSXConsoleDateRange.dateOnly(now);
    return MSXDashboardTrend(
      dates: [
        for (var i = 0; i < infos.length; i++)
          _trendDate(infos[i]['date'], today) ??
              DateTime(
                  today.year, today.month, today.day - (infos.length - 1 - i)),
      ],
      totals: [
        for (final line in lines) MSXConsoleJson.decimal(data['${line}Sum']),
      ],
      values: [
        for (final line in lines)
          [
            for (final info in infos)
              MSXConsoleJson.decimal(info['${line}Value']),
          ],
      ],
    );
  }

  /// 每日数据的日期：兼容毫秒时间戳、yyyy-MM-dd 和不带年份的 MM-dd。
  static DateTime? _trendDate(dynamic raw, DateTime today) {
    final text = MSXConsoleJson.string(raw);
    if (text.isEmpty) {
      return null;
    }
    final millis = int.tryParse(text);
    if (millis != null && text.length >= 10) {
      return MSXConsoleDateRange.dateOnly(
        DateTime.fromMillisecondsSinceEpoch(millis),
      );
    }
    final full = DateTime.tryParse(text.replaceAll('/', '-'));
    if (full != null) {
      return MSXConsoleDateRange.dateOnly(full);
    }
    final parts = text.split(RegExp('[-/]'));
    if (parts.length == 2) {
      final month = int.tryParse(parts[0]);
      final day = int.tryParse(parts[1]);
      if (month != null && day != null && month >= 1 && month <= 12) {
        // 不带年份时取不晚于今天的那一年，跨年的 12 月数据归到去年
        final year = month > today.month ? today.year - 1 : today.year;
        return DateTime(year, month, day);
      }
    }
    return null;
  }
}
