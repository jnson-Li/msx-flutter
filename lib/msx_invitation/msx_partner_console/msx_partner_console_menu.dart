import 'package:msx/l10n/generated/l10n.dart';

/// 合伙人后台一级模块，顺序即顶部横滑 Tab 的顺序。
enum MSXConsoleModule {
  dashboard('dashboard'),
  promotion('promotion'),
  commission('commission'),
  performance('performance'),
  dataQuery('data_query'),
  riskRule('risk_rule');

  const MSXConsoleModule(this.id);

  /// 路由参数使用的稳定标识，不随枚举改名变化。
  final String id;

  /// 本模块下展示的二级页，顺序即二级 Tab 的顺序；不含 [MSXConsoleTab.hidden] 中的页面。
  List<MSXConsoleTab> get tabs => MSXConsoleTab.values
      .where((tab) => tab.module == this && !tab.isHidden)
      .toList(growable: false);

  /// 只有一个页面的模块（数据看板、风控规则）不展示二级 Tab；
  /// 推广工具虽然短链接暂时隐藏只剩邀请码，仍保留二级 Tab 栏，默认选中邀请码。
  bool get hasSubTabs => this == MSXConsoleModule.promotion || tabs.length > 1;

  MSXConsoleTab get defaultTab => tabs.first;

  String label(Lt l10n) {
    switch (this) {
      case MSXConsoleModule.dashboard:
        return l10n.partner_console_module_dashboard;
      case MSXConsoleModule.promotion:
        return l10n.partner_console_module_promotion;
      case MSXConsoleModule.commission:
        return l10n.partner_console_module_commission;
      case MSXConsoleModule.performance:
        return l10n.partner_console_module_performance;
      case MSXConsoleModule.dataQuery:
        return l10n.partner_console_module_data_query;
      case MSXConsoleModule.riskRule:
        return l10n.partner_console_module_risk_rule;
    }
  }

  static MSXConsoleModule? fromId(String? id) {
    for (final module in values) {
      if (module.id == id) {
        return module;
      }
    }
    return null;
  }
}

/// 合伙人后台二级页。每个值对应一个独立的页面和 Controller。
enum MSXConsoleTab {
  dashboard(MSXConsoleModule.dashboard, 'dashboard'),
  inviteCode(MSXConsoleModule.promotion, 'invite_code'),
  shortLink(MSXConsoleModule.promotion, 'short_link'),
  registerPage(MSXConsoleModule.promotion, 'register_page'),
  contractCommission(MSXConsoleModule.commission, 'contract_commission'),
  spotCommission(MSXConsoleModule.commission, 'spot_commission'),
  payoutRecord(MSXConsoleModule.commission, 'payout_record'),
  directClient(MSXConsoleModule.performance, 'direct_client'),
  partner(MSXConsoleModule.performance, 'partner'),
  performanceInviteCode(
      MSXConsoleModule.performance, 'performance_invite_code'),
  performanceShortLink(MSXConsoleModule.performance, 'performance_short_link'),
  position(MSXConsoleModule.dataQuery, 'position'),
  depositWithdraw(MSXConsoleModule.dataQuery, 'deposit_withdraw'),
  asset(MSXConsoleModule.dataQuery, 'asset'),
  contractOrder(MSXConsoleModule.dataQuery, 'contract_order'),
  spotOrder(MSXConsoleModule.dataQuery, 'spot_order'),
  riskRule(MSXConsoleModule.riskRule, 'risk_rule');

  const MSXConsoleTab(this.module, this.id);

  final MSXConsoleModule module;

  /// 路由参数使用的稳定标识。
  final String id;

  /// 暂时隐藏的二级页：不出现在二级 Tab 中，也不能通过路由或跳转打开，页面代码保留。
  /// 恢复展示时从这里移除即可。
  /// 短链接（推广工具、我的表现）按业务需求暂时下线。
  static const Set<MSXConsoleTab> hidden = {
    MSXConsoleTab.registerPage,
    MSXConsoleTab.shortLink,
    MSXConsoleTab.performanceShortLink,
  };

  bool get isHidden => hidden.contains(this);

  /// 实际可打开的二级页：隐藏页回落到所属模块的默认页。
  MSXConsoleTab get visible => isHidden ? module.defaultTab : this;

  /// 二级 Tab 上的短文案，例如佣金明细下的「合约」。
  String label(Lt l10n) {
    switch (this) {
      case MSXConsoleTab.dashboard:
        return l10n.partner_console_module_dashboard;
      case MSXConsoleTab.inviteCode:
      case MSXConsoleTab.performanceInviteCode:
        return l10n.partner_console_tab_invite_code;
      case MSXConsoleTab.shortLink:
      case MSXConsoleTab.performanceShortLink:
        return l10n.partner_console_tab_short_link;
      case MSXConsoleTab.registerPage:
        return l10n.partner_console_tab_register_page;
      case MSXConsoleTab.contractCommission:
        return l10n.partner_console_tab_contract;
      case MSXConsoleTab.spotCommission:
        return l10n.partner_console_tab_spot;
      case MSXConsoleTab.payoutRecord:
        return l10n.partner_console_tab_payout_record;
      case MSXConsoleTab.directClient:
        return l10n.partner_console_tab_direct_client;
      case MSXConsoleTab.partner:
        return l10n.partner_console_tab_partner;
      case MSXConsoleTab.position:
        return l10n.partner_console_tab_position;
      case MSXConsoleTab.depositWithdraw:
        return l10n.partner_console_tab_deposit_withdraw;
      case MSXConsoleTab.asset:
        return l10n.partner_console_tab_asset;
      case MSXConsoleTab.contractOrder:
        return l10n.partner_console_tab_contract_order;
      case MSXConsoleTab.spotOrder:
        return l10n.partner_console_tab_spot_order;
      case MSXConsoleTab.riskRule:
        return l10n.partner_console_module_risk_rule;
    }
  }

  static MSXConsoleTab? fromId(String? id) {
    for (final tab in values) {
      if (tab.id == id) {
        return tab;
      }
    }
    return null;
  }

  /// 解析外部传入的路由参数。
  ///
  /// 二级页合法且与模块一致时直接打开；只有模块合法时打开模块默认页；
  /// 指向隐藏页时打开所属模块的默认页；
  /// 其余缺失或非法的组合一律回落到数据看板，避免外部链接打开空白页。
  static MSXConsoleTab resolve({String? module, String? tab}) {
    final parsedModule = MSXConsoleModule.fromId(module);
    final parsedTab = fromId(tab);
    if (parsedTab != null &&
        (parsedModule == null || parsedTab.module == parsedModule)) {
      return parsedTab.visible;
    }
    if (parsedModule != null) {
      return parsedModule.defaultTab;
    }
    return MSXConsoleTab.dashboard;
  }
}
