import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_json.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_links.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 邀请码、短链接接口实现，参数与校验规则与 Web 合伙人后台一致。
///
/// 我的注册页暂未开放（页面隐藏），对应接口尚未接入。
class MSXConsolePromotionRemoteDataSource
    implements MSXConsolePromotionDataSource {
  MSXConsolePromotionRemoteDataSource({
    MSXPartnerConsoleRepository? repository,
    String Function(String code)? inviteLink,
    String Function()? shortLinkDomain,
  })  : _repository = repository ?? MSXPartnerConsoleRepository(),
        _inviteLink = inviteLink ?? MSXConsoleLinks.invite,
        _shortLinkDomain = shortLinkDomain ?? MSXConsoleLinks.shortLinkDomain;

  final MSXPartnerConsoleRepository _repository;
  final String Function(String code) _inviteLink;
  final String Function() _shortLinkDomain;

  /// 短链接每页条数与 Web 端一致；最多连续拉取的页数，避免异常数据导致无限请求
  static const shortLinkPageSize = 20;
  static const shortLinkMaxPages = 10;

  @override
  Future<List<MSXInviteCodeItem>> fetchInviteCodes() async {
    final json = await _repository.inviteCodeList();
    return [
      for (final item in MSXConsoleJson.list(MSXConsoleJson.map(json)['items']))
        _inviteCode(item),
    ];
  }

  MSXInviteCodeItem _inviteCode(Map<String, dynamic> item) {
    final code = MSXConsoleJson.string(item['inviteCode']);
    final myRate = MSXConsoleJson.decimal(item['selfCommissionRate']);
    final friendRate = MSXConsoleJson.decimal(item['inviteeCommissionRate']);
    return MSXInviteCodeItem(
      id: MSXConsoleJson.string(item['id']),
      code: code,
      myRate: myRate,
      friendRate: friendRate,
      // 合约 / 现货拆分比例：字段缺失（null 或空串）时回退到总比例，与 Web rateOrFallback 一致
      myFutureRate: _rateOrFallback(
        item['partnerFutureSelfCommissionRate'],
        myRate,
      ),
      mySpotRate: _rateOrFallback(
        item['partnerSpotSelfCommissionRate'],
        myRate,
      ),
      friendFutureRate: _rateOrFallback(
        item['partnerFutureInviteeCommissionRate'],
        friendRate,
      ),
      friendSpotRate: _rateOrFallback(
        item['partnerSpotInviteeCommissionRate'],
        friendRate,
      ),
      link: _inviteLink(code),
      remark: MSXConsoleJson.string(item['remark']),
      isDefault: MSXConsoleJson.flag(item['isDefault']),
    );
  }

  /// 拆分比例缺失或非法时使用 [fallback]（总比例），否则保留接口原始小数。
  static String _rateOrFallback(dynamic raw, String fallback) =>
      MSXConsoleJson.decimal(raw, fallback: fallback);

  /// 可分配给下级的合约 / 现货返佣比例上限，与 Web 创建邀请码的滑块上限同源。
  /// 上限缺失时按 0 处理，此时滑块不可用。
  @override
  Future<MSXRebateAllowance> fetchRebateAllowance() async {
    final json = MSXConsoleJson.map(await _repository.commissionLimit());
    return MSXRebateAllowance(
      contract: MSXConsoleJson.decimal(json['futureMaxCommissionRate']),
      spot: MSXConsoleJson.decimal(json['spotMaxCommissionRate']),
    );
  }

  @override
  Future<void> createInviteCode({
    required String code,
    required String remark,
    required MSXInviteCodeSplit split,
  }) async {
    await _repository.createCustomInviteCode(
      inviteCode: code.trim().toUpperCase(),
      remark: remark.trim(),
      futureCommissionRate: split.contract.maxRate,
      futureSelfCommissionRate: split.contract.selfCommissionRate,
      spotCommissionRate: split.spot.maxRate,
      spotSelfCommissionRate: split.spot.selfCommissionRate,
    );
  }

  @override
  Future<void> updateRemark(String id, String remark) async {
    await _repository.updateInviteCodeRemark(id, remark.trim());
  }

  /// Web 端分页展示短链接，App 一次展示全部：按游标连续拉取直到没有下一页。
  @override
  Future<List<MSXShortLinkItem>> fetchShortLinks() async {
    final all = <MSXShortLinkItem>[];
    String? cursor;
    for (var page = 0; page < shortLinkMaxPages; page++) {
      final json = await _repository.shortLinks(
        limit: shortLinkPageSize,
        fromId: cursor,
      );
      final result = MSXConsoleJson.cursorPage(json, _shortLink);
      all.addAll(result.items);
      if (!result.hasMore) {
        break;
      }
      cursor = result.nextCursor;
    }
    return all;
  }

  MSXShortLinkItem _shortLink(Map<String, dynamic> item) {
    return MSXShortLinkItem(
      id: MSXConsoleJson.string(item['id']),
      name: MSXConsoleJson.string(item['shortUrlName']),
      shortUrl: MSXConsoleJson.string(item['shortUrl']),
      targetUrl: MSXConsoleJson.string(item['targetUrl']),
      inviteCode: MSXConsoleJson.string(item['inviteCode']),
      createdAt: MSXConsoleJson.time(item['createdTime']) ??
          MSXConsoleJson.time(item['updatedTime']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      remark: MSXConsoleJson.string(item['remark']),
    );
  }

  @override
  Future<List<String>> fetchShortLinkDomains() async => [_shortLinkDomain()];

  /// 短链接后缀统一转大写后拼在前缀之后，与 Web 端一致。
  @override
  Future<void> createShortLink(MSXShortLinkDraft draft) async {
    await _repository.createShortLink(
      inviteCode: draft.inviteCode ?? '',
      shortUrlName: draft.name.trim(),
      shortUrl: '${draft.domain}${draft.suffix.trim().toUpperCase()}',
      targetUrl: draft.targetUrl.trim(),
      remark: draft.remark.trim(),
    );
  }

  @override
  Future<void> setDefaultInviteCode(String id) async {
    await _repository.setDefaultInviteCode(id);
  }

  @override
  Future<void> deleteInviteCode(String id) async {
    await _repository.deleteInviteCode(id);
  }

  @override
  Future<void> updateShortLink(
    MSXShortLinkItem item, {
    required String name,
    required String remark,
  }) async {
    await _repository.updateShortLink(
      item.id,
      inviteCode: item.inviteCode,
      shortUrlName: name.trim(),
      shortUrl: item.shortUrl,
      targetUrl: item.targetUrl,
      remark: remark.trim(),
    );
  }

  @override
  Future<void> deleteShortLink(String id) async {
    await _repository.deleteShortLink(id);
  }

  @override
  Future<MSXRegisterProfile> fetchRegisterProfile() async =>
      throw UnsupportedError('partner console register page');

  @override
  Future<void> saveRegisterProfile(MSXRegisterProfile profile) async =>
      throw UnsupportedError('partner console register page');

  @override
  Future<void> submitRegisterProfile(MSXRegisterProfile profile) async =>
      throw UnsupportedError('partner console register page');
}
