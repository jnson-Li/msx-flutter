import 'package:decimal/decimal.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';

/// 推广工具数据源：邀请码、短链接和我的注册页。
///
/// 创建成功后由 Controller 重新拉取列表，与 Web 端一致以服务端数据为准。
abstract class MSXConsolePromotionDataSource {
  Future<List<MSXInviteCodeItem>> fetchInviteCodes();

  /// 我可分配的合约 / 现货返佣比例上限
  Future<MSXRebateAllowance> fetchRebateAllowance();

  /// 创建邀请码；[split] 为合约和现货各自的上限与我的占比
  Future<void> createInviteCode({
    required String code,
    required String remark,
    required MSXInviteCodeSplit split,
  });

  Future<void> updateRemark(String id, String remark);

  Future<List<MSXShortLinkItem>> fetchShortLinks();

  /// 可选的短链接前缀，例如 https://www.example.com/pro/
  Future<List<String>> fetchShortLinkDomains();

  Future<void> createShortLink(MSXShortLinkDraft draft);

  Future<void> setDefaultInviteCode(String id);

  Future<void> deleteInviteCode(String id);

  /// 编辑短链接：只允许修改名称和备注，其余字段原样提交
  Future<void> updateShortLink(
    MSXShortLinkItem item, {
    required String name,
    required String remark,
  });

  Future<void> deleteShortLink(String id);

  Future<MSXRegisterProfile> fetchRegisterProfile();

  Future<void> saveRegisterProfile(MSXRegisterProfile profile);

  Future<void> submitRegisterProfile(MSXRegisterProfile profile);
}

/// 内存中的示例数据：创建和修改会在本次进入后台期间保留，便于预览完整交互。
class MSXConsolePromotionMockDataSource
    implements MSXConsolePromotionDataSource {
  MSXConsolePromotionMockDataSource({
    this.scenario = MSXConsoleMockScenario.normal,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    if (scenario == MSXConsoleMockScenario.empty) {
      _codes.clear();
    }
  }

  final MSXConsoleMockScenario scenario;
  final DateTime Function() _now;

  static const _linkBase =
      'https://test.msxzcun.click/zh-CN/accounts/register?ref=';

  final List<MSXInviteCodeItem> _codes = [
    const MSXInviteCodeItem(
      id: '1',
      code: 'JW1SDU',
      myRate: '0.3',
      friendRate: '0',
      // 示例数据合约、现货比例不同，便于预览「合约/现货」拆分展示
      myFutureRate: '0.3',
      mySpotRate: '0.5',
      friendFutureRate: '0',
      friendSpotRate: '0.2',
      link: '${_linkBase}JW1SDU',
      isDefault: true,
    ),
  ];
  final List<MSXShortLinkItem> _links = [];
  MSXRegisterProfile _profile = const MSXRegisterProfile(
    languages: [MSXRegisterLanguage.en, MSXRegisterLanguage.zhCN],
  );

  /// 写操作在 error 场景下同样失败，便于查看失败提示
  Future<T> _respond<T>(T Function() builder) =>
      MSXConsoleMock.respond(builder, scenario: scenario);

  @override
  Future<List<MSXInviteCodeItem>> fetchInviteCodes() =>
      _respond(() => List.of(_codes));

  @override
  Future<MSXRebateAllowance> fetchRebateAllowance() => _respond(
        () => const MSXRebateAllowance(contract: '0.45', spot: '0.45'),
      );

  @override
  Future<void> createInviteCode({
    required String code,
    required String remark,
    required MSXInviteCodeSplit split,
  }) {
    return _respond(() {
      // 示例数据：总比例按合约，合约 / 现货拆分比例各自按所选份额计算
      final self = Decimal.parse(split.contract.selfCommissionRate);
      final max = Decimal.parse(split.contract.maxRate);
      final spotSelf = Decimal.parse(split.spot.selfCommissionRate);
      final spotMax = Decimal.parse(split.spot.maxRate);
      _codes.insert(
        0,
        MSXInviteCodeItem(
          id: '${_codes.length + 1}',
          code: code.toUpperCase(),
          myRate: self.toString(),
          friendRate: (max - self).toString(),
          myFutureRate: self.toString(),
          mySpotRate: spotSelf.toString(),
          friendFutureRate: (max - self).toString(),
          friendSpotRate: (spotMax - spotSelf).toString(),
          link: '$_linkBase${code.toUpperCase()}',
          remark: remark,
        ),
      );
    });
  }

  @override
  Future<void> updateRemark(String id, String remark) {
    return _respond(() {
      final index = _codes.indexWhere((item) => item.id == id);
      if (index >= 0) {
        _codes[index] = _codes[index].copyWith(remark: remark);
      }
    });
  }

  @override
  Future<List<MSXShortLinkItem>> fetchShortLinks() =>
      _respond(() => List.of(_links));

  @override
  Future<List<String>> fetchShortLinkDomains() =>
      _respond(() => const ['https://test.msxzcun.click/pro/']);

  @override
  Future<void> setDefaultInviteCode(String id) => _respond(() {
        for (var i = 0; i < _codes.length; i++) {
          _codes[i] = _codes[i].copyWith(isDefault: _codes[i].id == id);
        }
      });

  @override
  Future<void> deleteInviteCode(String id) =>
      _respond(() => _codes.removeWhere((item) => item.id == id));

  @override
  Future<void> updateShortLink(
    MSXShortLinkItem item, {
    required String name,
    required String remark,
  }) =>
      _respond(() {
        final index = _links.indexWhere((link) => link.id == item.id);
        if (index >= 0) {
          _links[index] = MSXShortLinkItem(
            id: item.id,
            name: name.trim(),
            shortUrl: item.shortUrl,
            targetUrl: item.targetUrl,
            inviteCode: item.inviteCode,
            createdAt: item.createdAt,
            remark: remark.trim(),
          );
        }
      });

  @override
  Future<void> deleteShortLink(String id) =>
      _respond(() => _links.removeWhere((link) => link.id == id));

  @override
  Future<void> createShortLink(MSXShortLinkDraft draft) {
    return _respond(() {
      _links.insert(
        0,
        MSXShortLinkItem(
          id: '${_links.length + 1}',
          name: draft.name.trim(),
          shortUrl: '${draft.domain}${draft.suffix.trim().toUpperCase()}',
          targetUrl: draft.targetUrl.trim(),
          inviteCode: draft.inviteCode ?? '',
          createdAt: _now(),
          remark: draft.remark.trim(),
        ),
      );
    });
  }

  @override
  Future<MSXRegisterProfile> fetchRegisterProfile() => _respond(() => _profile);

  @override
  Future<void> saveRegisterProfile(MSXRegisterProfile profile) =>
      _respond(() => _profile = profile);

  @override
  Future<void> submitRegisterProfile(MSXRegisterProfile profile) =>
      _respond(() => _profile = profile);
}
