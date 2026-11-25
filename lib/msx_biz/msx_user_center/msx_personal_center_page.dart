import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:async';

import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_builder.dart';
import 'package:msx/msx_biz/msx_security_center/msx_state/msx_security_level_state.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_text_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_user_center_unlogin_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_personal_center_header_cards.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_center_config.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_center_launcher.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_agent_center/msx_agent_sso_repository.dart';
import 'package:msx/msx_common/msx_cache/msx_local_data_store_strategy.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_qr_login_authorize.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_user_center/msx_data/msx_user_center_prefs.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';
import 'package:msx/msx_user_center/msx_ui/msx_user_account_info_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_about_jc_page.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_routers.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_routers.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_routers.dart';
import 'package:msx/msx_uri_routers.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';
import 'package:msx/main.dart';

/// 个人中心页面
class MSXPersonalCenterPage extends ConsumerStatefulWidget {
  const MSXPersonalCenterPage({
    super.key,
    this.securityState,
    this.accountTabContentBuilder,
    this.corporateActionRepository,
  });

  final MSXSecurityLevelState? securityState;
  final Widget Function(int index, MSXUserInfoModel? user)?
      accountTabContentBuilder;

  /// 公司行动入口角标使用的仓库；为空时走真实 C-3 接口，测试可注入假仓库隔离网络
  final MSXCorporateActionRepository? corporateActionRepository;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXPersonalCenterPageState();
}

enum MSXUserCenterRowType {
  rwa_spot,
  rwa_futures,
  celebrity_holdings,
  msx_privileges,
  //JU合伙人 2号所暂时去掉
  jc_partner,
  // 安全中心
  safe_center,
  // 分享应用
  share_app,
  // 帮助中心
  help_center,
  // 冲币
  coin_deposit,
  // 提币
  coin_withdraw,
  //现货交易
  spot_trade,
  //合约交易
  future_trade,
  // 链上交易
  onChain_trade,
  //pre-IPO
  pre_ipo,
  // 麦点资讯
  news_point,
  // 卡券中心
  coupon_center,
  // 代理商中心
  xcard_agentCenter,

  xcardApplication,
  // AI 量化（开放平台 H5，需登录）
  ai_quant,
  // 公司行动（拆股、合股、派息记录；入口常驻，点击时未登录先登录）
  company_action;

  String getTitle(BuildContext context) {
    switch (this) {
      case MSXUserCenterRowType.rwa_spot:
        return context.l10n().personal_center_rwa_spot;
      case MSXUserCenterRowType.rwa_futures:
        return context.l10n().personal_center_rwa_futures;
      case MSXUserCenterRowType.celebrity_holdings:
        return context.l10n().personal_center_celebrity_holdings;
      case MSXUserCenterRowType.msx_privileges:
        return context.l10n().personal_center_msx;

      case MSXUserCenterRowType.jc_partner:
        return context.l10n().msx_partner;
      case MSXUserCenterRowType.safe_center:
        return context.l10n().security_center;
      case MSXUserCenterRowType.share_app:
        return context.l10n().center_share_app;
      case MSXUserCenterRowType.help_center:
        return context.l10n().jc_help_center;

      case MSXUserCenterRowType.coin_deposit:
        return context.l10n().personal_center_deposit;
      case MSXUserCenterRowType.coin_withdraw:
        return context.l10n().personal_center_withdraw;
      case MSXUserCenterRowType.spot_trade:
        return context.l10n().personal_center_crypto_spot;
      case MSXUserCenterRowType.future_trade:
        return context.l10n().personal_center_crypto_futures;
      case MSXUserCenterRowType.onChain_trade:
        return context.l10n().user_center_onChain_trade;
      case MSXUserCenterRowType.pre_ipo:
        return context.l10n().personal_center_pre_ipo;
      case MSXUserCenterRowType.news_point:
        return context.l10n().personal_center_maipoint;
      case MSXUserCenterRowType.coupon_center:
        return context.l10n().coupon_center_title;
      case MSXUserCenterRowType.xcard_agentCenter:
        return context.l10n().personal_center_xcard_backend;
      case MSXUserCenterRowType.xcardApplication:
        return context.l10n().personal_center_xcard;
      case MSXUserCenterRowType.ai_quant:
        return context.l10n().user_center_ai_quant;
      case MSXUserCenterRowType.company_action:
        return context.l10n().wallet_new_funding_tab_corporate_action;
    }
  }

  String getIconPath(BuildContext context) {
    switch (this) {
      case MSXUserCenterRowType.jc_partner:
        return ImagesPersonalCenterAsset.assetSvgEntryPartner;
      case MSXUserCenterRowType.safe_center:
        return ImagesPersonalCenterAsset.assetSvgEntrySecurity;
      case MSXUserCenterRowType.share_app:
        return ImagesPersonalCenterAsset.assetSvgEntryShare;
      case MSXUserCenterRowType.help_center:
        return ImagesPersonalCenterAsset.assetSvgEntryHelp;
      case MSXUserCenterRowType.coin_deposit:
        return ImagesPersonalCenterAsset.assetSvgEntryDeposit;
      case MSXUserCenterRowType.coin_withdraw:
        return ImagesPersonalCenterAsset.assetSvgEntryWithdraw;
      case MSXUserCenterRowType.spot_trade:
        return ImagesPersonalCenterAsset.assetSvgEntryCryptoSpot;
      case MSXUserCenterRowType.future_trade:
        return ImagesPersonalCenterAsset.assetSvgEntryCryptoFutures;
      case MSXUserCenterRowType.pre_ipo:
        return ImagesPersonalCenterAsset.assetPngEntryPreIpo;
      case MSXUserCenterRowType.news_point:
        return ImagesPersonalCenterAsset.assetSvgEntryMpoint;
      case MSXUserCenterRowType.xcard_agentCenter:
        return ImagesPersonalCenterAsset.assetSvgEntryXcardBackend;
      case MSXUserCenterRowType.xcardApplication:
        return ImagesPersonalCenterAsset.assetSvgEntryXcard;
      case MSXUserCenterRowType.rwa_spot:
        return ImagesPersonalCenterAsset.assetSvgEntryRwaSpot;
      case MSXUserCenterRowType.rwa_futures:
        return ImagesPersonalCenterAsset.assetSvgEntryRwaFutures;
      case MSXUserCenterRowType.celebrity_holdings:
        return ImagesPersonalCenterAsset.assetSvgEntryCelebrityHoldings;
      case MSXUserCenterRowType.msx_privileges:
        return ImagesPersonalCenterAsset.assetSvgEntryMsx;
      case MSXUserCenterRowType.onChain_trade:
        return MsximageAsset.assetSvgMsxUserOnchainTrade;
      case MSXUserCenterRowType.coupon_center:
        return ImagesIconAsset.assetSvgCoupon;
      case MSXUserCenterRowType.ai_quant:
        // AI 量化沿用现有 PNG 明暗资源，其余 SVG 在展示时统一按主题着色。
        return ImagesPersonalCenterAsset.assetPngAiQuant;
      case MSXUserCenterRowType.company_action:
        return ImagesPersonalCenterAsset.assetSvgEntryCompanyAction;
    }
  }
}

class MSXPersonalCenterPageState extends ConsumerState<MSXPersonalCenterPage>
    with LifecycleAware, LifecycleMixin {
  StreamSubscription<MSXUserInfoUpdateEvent>? _userInfoSubscription;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;
  GlobalKey _duoAccountKey = GlobalKey();
  int _duoSelectedTab = 0;
  bool _duoAccountVisible = false;
  bool _wide = false;
  bool _openingWide = false;
  bool _wasLoggedIn = false;
  String? _accountOwner;

  // 退出事件可能早于全局异步清理完成；本页立即关闭私有内容，避免重排时重新挂载。
  bool get _isLoggedIn => _wasLoggedIn && MSXUserInfoManager().isLogin();

  String? get _currentOwner {
    final user = MSXUserInfoManager().getUserInfo();
    return user == null ? null : '${user.userId}:${user.accountId}';
  }

  // 网络请求
  final _repository = MSXHomeRepository();

  /// 代理商中心入口：每次点击申请新的一次性免登票据后打开 XCard H5。
  late final MSXAgentCenterLauncher _agentCenterLauncher =
      MSXAgentCenterLauncher(
    repository: MSXAgentSsoRepository(),
    isLogin: () => MSXUserInfoManager().isLogin(),
    toLogin: pushToLogin,
    // 第三方 H5 不注入平台 token，平台 JWT 不得发往第三方。
    openSsoPage: (url) => pushToWebView(
      url: url,
      title: context.l10n().user_center_xcard_agent_center,
      injectPlatformCredential: false,
    ),
    onFailure: (failure) => XCMToast.error(_agentSsoFailureText(failure)),
    showLoading: () => MSXLoading.show(),
    hideLoading: MSXLoading.dismiss,
  );

  // 三组入口严格沿用功能清单顺序；代理商资格和合约开关在展示边界过滤。
  final generalList = [
    MSXUserCenterRowType.coin_deposit,
    MSXUserCenterRowType.coin_withdraw,
  ];
  final tradingList = [
    MSXUserCenterRowType.rwa_spot,
    MSXUserCenterRowType.rwa_futures,
    MSXUserCenterRowType.spot_trade,
    MSXUserCenterRowType.future_trade,
    MSXUserCenterRowType.celebrity_holdings,
    MSXUserCenterRowType.pre_ipo,
  ];
  final supportList = [
    MSXUserCenterRowType.help_center,
    MSXUserCenterRowType.news_point,
    MSXUserCenterRowType.msx_privileges,
    MSXUserCenterRowType.jc_partner,
    MSXUserCenterRowType.safe_center,
    MSXUserCenterRowType.share_app,
    MSXUserCenterRowType.xcardApplication,
    MSXUserCenterRowType.xcard_agentCenter,
    MSXUserCenterRowType.ai_quant,
    MSXUserCenterRowType.company_action,
  ];

  bool isShowUpgradeRed = false; //小红点
  String? bottomVersionTip;

  /// 公司行动入口角标：C-3 返回 hasOngoing 为 true 时展示橙色小圆点。
  /// 只用 ValueNotifier 驱动角标本身，避免为一个小圆点重建整页。
  final ValueNotifier<bool> _corporateActionBadge = ValueNotifier<bool>(false);
  late final MSXCorporateActionRepository _corporateActionRepository =
      widget.corporateActionRepository ?? MSXCorporateActionRepository();

  /// C-3 请求序号：登录状态切换或重复进入页面时，旧请求晚到不能覆盖新结果
  int _corporateActionBadgeRequestId = 0;

  @override
  void initState() {
    super.initState();
    _wasLoggedIn = MSXUserInfoManager().isLogin();
    _accountOwner = _currentOwner;
    _userInfoSubscription = eventBus.on<MSXUserInfoUpdateEvent>().listen((event) {
      if (mounted) setState(() {});
    });
    // 退出或切换账户时清除私有面板和角标；同一账户刷新时保留当前栏目。
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!mounted) return;
      final owner = _currentOwner;
      final resetAccount =
          !event.isLogin || !_wasLoggedIn || _accountOwner != owner;
      setState(() {
        if (resetAccount) {
          _duoAccountKey = GlobalKey();
          _duoSelectedTab = 0;
          _duoAccountVisible = false;
        }
        _wasLoggedIn = event.isLogin;
        _accountOwner = owner;
      });
      if (resetAccount) _corporateActionBadge.value = false;
      _refreshCorporateActionBadge();
    });
    MSXEventsTrackUtil.track(MSXCommonEvent.pageEnter.name,
        properties: {MSXCommonEvent.pageId.name: 'my_account'});
  }

  @override
  void dispose() {
    _userInfoSubscription?.cancel();
    _loginSubscription?.cancel();
    // 让在途的 C-3 请求返回后被丢弃，再释放角标通知器
    _corporateActionBadgeRequestId++;
    _corporateActionBadge.dispose();
    super.dispose();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _checkVersion();
      // 每次进入或从其他页面返回时刷新角标（例如在公司行动页处理完后回来）
      _refreshCorporateActionBadge();
    }
  }

  /// 刷新公司行动入口角标：只在已登录时请求 C-3，未登录或退出登录直接清掉角标。
  /// 请求失败时保留上一次的结果，不误清也不误展示；旧请求晚到会被丢弃。
  @visibleForTesting
  Future<void> refreshCorporateActionBadgeForTest() =>
      _refreshCorporateActionBadge();

  Future<void> _refreshCorporateActionBadge() async {
    final requestId = ++_corporateActionBadgeRequestId;
    if (!_isLoggedIn) {
      _corporateActionBadge.value = false;
      return;
    }
    try {
      final summary = await _corporateActionRepository.getSummary();
      if (!mounted || requestId != _corporateActionBadgeRequestId) return;
      // 请求期间用户可能已退出登录，此时不能再展示上一个账号的角标
      _corporateActionBadge.value = _isLoggedIn && summary.hasOngoing;
    } catch (error) {
      if (!mounted || requestId != _corporateActionBadgeRequestId) return;
      // 角标只是辅助提示，失败时保留上一次状态，不影响入口进入
      logger.w('公司行动入口角标加载失败 异常类型: ${error.runtimeType}');
    }
  }

  Future<void> _checkVersion() async {
    // PackageInfo packageInfo = await PackageInfo.fromPlatform();
    // currentVersion = 'V${packageInfo.version}';
    MSXUserCenterRepository().getAppVersion().then((value) {
      setState(() {
        // currentVersion = 'V${MSXAppInfoManager().appInfo?.versionName}';
        int versionCode =
            (MSXAppInfoManager().appInfo?.versionCode ?? "0").toInt();
        isShowUpgradeRed = (value?.build ?? 0) > versionCode;
        if (isShowUpgradeRed) {
          bottomVersionTip = context.l10n().new_version_tip;
        } else {
          /// 最新版本：直接显示版本号
          bottomVersionTip = 'V${MSXAppInfoManager().appInfo?.versionName}';
        }
      });
    }).onError((error, stackTrace) {
      /// 接口异常时也显示版本号
      bottomVersionTip = 'V${MSXAppInfoManager().appInfo?.versionName}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // 分栏按系统安全区内的实际宽度计算；左栏承载两张卡片和四列入口，
      // 不再固定为 300。空间不足时恢复单屏，避免挤占右侧资料区。
      final availableWidth = (constraints.maxWidth -
              MediaQuery.of(context).padding.horizontal)
          .clamp(0.0, constraints.maxWidth);
      _wide = MSXDuoLayout.twoPane(
        context,
        BoxConstraints(
            maxWidth: availableWidth, maxHeight: constraints.maxHeight),
      );
      final navigationWidth = (availableWidth * .42).clamp(380.0, 460.0);
      final loggedIn = _isLoggedIn;
      // 首次展开默认展示个人资料。延后记录当前面板，折叠后保持详情及其 State。
      if (_wide && loggedIn && !_duoAccountVisible && !_openingWide) {
        _openingWide = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openingWide = false;
          if (mounted && _wide && _isLoggedIn) {
            setState(() => _duoAccountVisible = true);
          }
        });
      }
      final compactDetail = !_wide && loggedIn && _duoAccountVisible;
      return PopScope(
        canPop: !compactDetail,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && compactDetail) {
            setState(() => _duoAccountVisible = false);
          }
        },
        child: Scaffold(
          appBar: MSXJCAppBar(
            title: _wide || _duoAccountVisible
                ? context.l10n().user_center_title
                : '  ',
            onWillPop: () {
              if (!_wide && _duoAccountVisible) {
                setState(() => _duoAccountVisible = false);
                return false;
              }
              return true;
            },
            actions: [
              InkWell(
                  onTap: () {
                    _onScan();
                    MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                        properties: {
                          MSXCommonEvent.pageId.name: 'my_account',
                          MSXCommonEvent.objId.name: 'scanQRcode',
                        });
                  },
                  child: Visibility(
                    visible: _isLoggedIn,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: SvgPicture.asset(MsximageAsset.assetSvgMsxUserScan,
                          width: 20,
                          height: 20,
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst, BlendMode.srcATop)),
                    ),
                  )),
              InkWell(
                onTap: () {
                  context.push(MSXRouterManifest.preferenceSetting);
                  MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                      properties: {
                        MSXCommonEvent.pageId.name: 'my_account',
                        MSXCommonEvent.objId.name: 'settings',
                      });
                },
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxUserSettings,
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcATop),
                ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: _wide && loggedIn
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                        width: navigationWidth, child: _buildDuoNavigation()),
                    const VerticalDivider(width: 1),
                    Expanded(child: _buildDuoAccount()),
                  ])
                : compactDetail
                    ? _buildDuoAccount()
                    : _wide
                        ? Center(
                            child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 560),
                                child: _buildCompactMenu()))
                        : _buildCompactMenu(),
          ),
        ),
      );
    });
  }

  Widget _buildCompactMenu() => Stack(children: [
        Positioned.fill(
          bottom: 68,
          child: SingleChildScrollView(child: _body()),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildAboutUs(context),
        ),
      ]);

  void _openAccount({int pageIndex = 0, bool showLoginOutBtn = true}) {
    if (_wide && _isLoggedIn) {
      setState(() {
        _duoSelectedTab = pageIndex;
        _duoAccountVisible = true;
      });
      return;
    }
    MSXUserCenterRouters.toAccountInfoPage(context,
        pageIndex: pageIndex, showLoginOutBtn: showLoginOutBtn);
  }

  Widget _buildDuoAccount() => KeyedSubtree(
        key: _duoAccountKey,
        child: MSXDuoPane(
          child: MSXUserAccountInfoPage(
            embedded: true,
            pageIndex: _duoSelectedTab,
            userInfo: MSXUserInfoManager().getUserInfo(),
            tabContentBuilder: widget.accountTabContentBuilder,
          ),
        ),
      );

  Widget _buildDuoNavigation() {
    final titles = [
      context.l10n().personal_data,
      context.l10n().center_security_center,
      context.l10n().message_center
    ];
    final user = MSXUserInfoManager().getUserInfo();
    // 账户摘要和栏目导航独立滚动；功能入口仍使用原路由/鉴权，避免复制交易流程。
    return MSXDuoPane(
        child: Column(children: [
      Expanded(
          child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          ListTile(
            leading: MSXUserHeadWidget(imageUrl: user?.headImgUrl, size: 40),
            title: Text(user?.nickName ?? '',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(context.l10n().user_center_title),
          ),
          for (var index = 0; index < titles.length; index++)
            ListTile(
              key: ValueKey('personal_duo_nav_$index'),
              selected: _duoSelectedTab == index,
              selectedColor: context.cvColors().main,
              title: Text(titles[index]),
              onTap: () => _openAccount(pageIndex: index),
            ),
          const Divider(),
          ..._buildFeatureSections(),
        ],
      )),
      _buildAboutUs(context),
    ]));
  }

  MSXSecurityLevelState get _securityState =>
      widget.securityState ?? MSXSecurityLevelState.instance;

  Widget _body() => MSXSecurityLevelBuilder(
    state: _securityState,
    builder: (context, snapshot) => _securityBody(),
  );

  Widget _securityBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _isLoggedIn
            ? _userInfoWidget()
            : MSXUserCenterUnloginWidget(
                onLogin: () {
                  pushToLogin();
                  MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                      properties: {
                        MSXCommonEvent.pageId.name: 'my_account',
                        MSXCommonEvent.objId.name: 'guided_tasts_signup',
                        MSXCommonEvent.buttonName.name: 'LogIn',
                      });
                },
                onRegister: () {
                  pushToRegister();
                  MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                      properties: {
                        MSXCommonEvent.pageId.name: 'my_account',
                        MSXCommonEvent.objId.name: 'guided_tasts_signup',
                        MSXCommonEvent.buttonName.name: 'SignUp',
                      });
                },
              ),
        _enhanceSecurityTipWidget(),
        SizedBox(height: _isLoggedIn ? 24 : 0),
        MSXCommonDividerLine(color: context.cvColors().borderSubtle),
        ..._buildFeatureSections(),
        const SizedBox(height: MSXUIConstants.px_20),
      ],
    );
  }

  List<Widget> _buildFeatureSections() => [
        _headerWidget(),
        _buildSectionTitle(context.l10n().personal_center_common_features),
        _buildListWidget(generalList),
        _buildSectionTitle(context.l10n().personal_center_trading_tools),
        _tradingListWidget(),
        _buildSectionTitle(context.l10n().personal_center_main_features),
        _supportListWidget(),
      ];

  /// 福利中心和邀请好友顶部卡片区域
  Widget _headerWidget() {
    return MSXPersonalCenterHeaderCards(
      onTapRewardsHub: _onTapRewardsHub,
      onTapInvitation: _onTapInvitation,
    );
  }

  /// 点击福利中心：未登录先跳转登录，已登录打开福利中心并上报点击埋点
  void _onTapRewardsHub() {
    if (!_isLoggedIn) {
      pushToLogin();
      return;
    }
    _onTapWealCenter();
    MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name, properties: {
      MSXCommonEvent.pageId.name: 'my_account',
      MSXCommonEvent.objId.name: 'rewards_hub_entrance',
    });
  }

  // 根据本地化和系统字号预留最长等级的宽度，未知占位和刷新均不挤动相邻徽标。
  double _securityBadgeWidth(BuildContext context) {
    var width = 40.0;
    for (final label in [
      context.l10n().tfa_low_safety,
      context.l10n().tfa_middle_safety,
      context.l10n().tfa_high_safety,
    ]) {
      final painter = TextPainter(
        text: TextSpan(
            text: label,
            style: DefaultTextStyle.of(context).style
                .merge(context.cvColors().textSecond.s12W400)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final badgeWidth = painter.width.ceilToDouble() + 14;
      if (badgeWidth > width) width = badgeWidth;
      painter.dispose();
    }
    return width;
  }

  /// 用户信息
  Widget _userInfoWidget() {
    String userName = MSXUserInfoManager().getUserInfo()?.nickName ?? '';
    return Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
        child: Row(
          children: [
            Stack(
              children: [
                Visibility(
                  visible:
                      MSXUserInfoManager().getUserInfo()?.headImgUrl != null,
                  child: MSXUserHeadWidget(
                    imageUrl: MSXUserInfoManager().getUserInfo()?.headImgUrl,
                    placeholder: SvgPicture.asset(context
                        .asset(MsximageAsset.assetSvgMsxUserHeadDefault)),
                    size: 56,
                  ),
                ),
                Visibility(
                  visible:
                      MSXUserInfoManager().getUserInfo()?.headImgUrl == null,
                  child: SizedBox(
                    width: MSXUIConstants.px_56,
                    height: MSXUIConstants.px_56,
                    child: SvgPicture.asset(context
                        .asset(MsximageAsset.assetSvgMsxUserHeadDefault)),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () {
                  if (_isLoggedIn) {
                    _openAccount(showLoginOutBtn: true);
                    MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name,
                        properties: {
                          MSXCommonEvent.pageId.name: 'my_account',
                          MSXCommonEvent.objId.name: 'user_center_entrance',
                        });
                  } else {
                    MSXLoginRouters.startLoginPage(context);
                  }
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 45),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isLoggedIn
                            ? '${context.l10n().user_center_hi},$userName'
                            : context.l10n().home_login_regiser,
                        style: context.cvColors().textFirst.s18W500,
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () {
                          MSXUserInfoManager()
                              .getUserInfo()
                              ?.getUID()
                              ?.let((self) {
                            Clipboard.setData(ClipboardData(text: self));
                            XCMToast.success(context.l10n().copy_success);
                          });
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                "UID:${MSXUserInfoManager().getUserInfo()?.getUID()}",
                                style: context.cvColors().textSecond.s14W400),
                            Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: SvgPicture.asset(
                                  context.assetNoDark(
                                      MsximageAsset.assetSvgMsxUserCopyIcon),
                                  width: 16,
                                  height: 16,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcATop,
                                  )),
                            ),
                          ],
                        ),
                      ),
                      Visibility(
                          visible: _isLoggedIn,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.start,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _buildAuthStatusBadge(context),
                                // const SizedBox(width: 8),
                                IntrinsicWidth(
                                  child: Container(
                                    width: _securityBadgeWidth(context),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                    height: 24,
                                    decoration: BoxDecoration(
                                        border: Border.all(
                                            width: 0.5,
                                            color: getSecurityLevelColor(
                                                context, state: _securityState)),
                                        borderRadius: BorderRadius.circular(4)),
                                    alignment: Alignment.center,
                                    child: buildSecurityLevelText(context,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        isLabel: true,
                                        state: _securityState),
                                  ),
                                ),
                              ],
                            ),
                          ))
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _isLoggedIn
                ? InkWell(
                    onTap: () {
                      _openAccount(showLoginOutBtn: true);
                    },
                    child: SvgPicture.asset(
                      context
                          .assetNoDark(MsximageAsset.assetSvgMsxUserArrowRight),
                      width: 20,
                      height: 20,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textSecond, BlendMode.srcATop),
                    ),
                  )
                : Container(),
          ],
        ));
  }

  /// 构建身份认证状态标签
  Widget _buildAuthStatusBadge(BuildContext context) {
    final isVerified =
        MSXUserInfoManager().getUserInfo()?.realName?.isNotEmpty == true;
    final statusText = isVerified
        ? context.l10n().center_certified
        : context.l10n().user_center_noverified;
    final statusColor =
        isVerified ? context.cvColors().green : context.cvColors().textThird;
    final bgColor =
        isVerified ? context.cvColors().greenA10 : context.cvColors().bgSecond;
    final iconPath = isVerified
        ? MsximageAsset.assetSvgMsxIdentityAuthenticationBadgeVerified
        : MsximageAsset.assetSvgMsxIdentityAuthenticationBadgeUnverified;

    return IntrinsicWidth(
      child: Container(
        constraints: const BoxConstraints(minWidth: 40),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        height: 24,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              context.assetNoDark(iconPath),
              width: 12,
              height: 12,
            ),
            const SizedBox(width: 2),
            Text(
              statusText,
              style: statusColor.s12W400,
            ),
          ],
        ),
      ),
    );
  }

  /// 提升安全等级
  Widget _enhanceSecurityTipWidget() {
    final securityLevel = _securityState.snapshot?.score;
    return StatefulBuilder(
      builder: (context, setState) {
        return FutureBuilder<bool>(
          future: MSXUserCenterPrefs.getSecurityTipVisible(),
          builder: (context, snapshot) {
            // 如果数据还未加载完成或者用户设置为显示提示，则显示提示
            bool isVisible = snapshot.data ?? true;

            return Visibility(
              visible: MSXUserInfoManager().isLogin() &&
                  securityLevel != null && securityLevel < 5 &&
                  isVisible,
              child: InkWell(
                onTap: () {
                  _openAccount(pageIndex: 1);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.only(top: 16, left: 16, right: 16),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                              context.l10n().user_center_enhance_security_level,
                              style: context.cvColors().textFirst.s14W600),
                          const SizedBox(width: 4),
                          buildSecurityLevelText(context,
                              fontSize: 14, fontWeight: FontWeight.w600),
                          const Spacer(),
                          InkWell(
                            onTap: () {
                              // 保存状态，设置为不显示
                              MSXUserCenterPrefs.setSecurityTipVisible(
                                  isVisible: false);
                              // 更新UI
                              setState(() {});
                            },
                            child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxUserSecurityClose,
                                width: 20,
                                height: 20,
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textThird,
                                    BlendMode.srcATop)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                          context.l10n().user_center_enhance_security_level_tip,
                          style: context.cvColors().textSecond.s12W400),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildListWidget(List<MSXUserCenterRowType> list) {
    const crossAxisCount = 4;

    // 将列表按4个一组分组
    List<List<MSXUserCenterRowType>> rows = [];
    for (int i = 0; i < list.length; i += crossAxisCount) {
      rows.add(list.sublist(i,
          i + crossAxisCount > list.length ? list.length : i + crossAxisCount));
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        children: rows.asMap().entries.map((entry) {
          List<MSXUserCenterRowType> row = entry.value;

          return Container(
            margin: const EdgeInsets.only(bottom: 16, left: 8, right: 8),
            child: IntrinsicHeight(
              // 所有item高度一致
              child: Row(
                children: [
                  ...row.map((type) {
                    final iconPath = context.asset(
                      type.getIconPath(context),
                    );
                    final title = type.getTitle(context);
                    final isFutureTrade =
                        type == MSXUserCenterRowType.future_trade;
                    final isCompanyAction =
                        type == MSXUserCenterRowType.company_action;

                    return Expanded(
                      child: InkWell(
                        key: ValueKey('personal_center_${type.name}'),
                        onTap: () {
                          _onTapListRow(type: type);
                        },
                        child: _rowWidget(context,
                            iconPath: iconPath,
                            title: title,
                            isFutureTrade: isFutureTrade,
                            isCompanyAction: isCompanyAction),
                      ),
                    );
                  }).toList(),
                  // 填充空白
                  ...List.generate(crossAxisCount - row.length,
                      (index) => Expanded(child: Container())),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _rowWidget(
    BuildContext context, {
    required String iconPath,
    required String title,
    bool isFutureTrade = false,
    bool isCompanyAction = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(left: 8, right: 8),
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              // 图标：SVG 按文字色着色；PNG（如 AI 量化）自带明暗两套颜色，按原色展示。
              // PNG 保留原始分辨率和透明背景，统一按 26x26 逻辑尺寸展示。
              if (iconPath.endsWith('.png'))
                Image.asset(iconPath, width: 26, height: 26)
              else
                SvgPicture.asset(
                  iconPath,
                  width: 26,
                  height: 26,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcIn),
                ),
              // 合约交易入口红点
              // 未注册角标服务时不创建 Obx；游客也必须读取响应式开关以建立监听。
              if (isFutureTrade && Get.isRegistered<MSXFutureCouponBadgeService>())
                Obx(() {
                  final service = Get.find<MSXFutureCouponBadgeService>();
                  // 监听响应式变量，和首页气泡相同的逻辑

                  // 使用和首页气泡相同的逻辑判断是否显示红点
                  if (!service.shouldShowTipRx.value || !service.hasBadge) {
                    return const SizedBox.shrink();
                  }

                  return Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 1.5,
                        ),
                      ),
                    ),
                  );
                }),
              // 公司行动入口角标：已登录且 C-3 返回 hasOngoing 为 true 时，
              // 在图标右上角展示橙色小圆点；退出登录或请求前不展示
              if (isCompanyAction)
                ValueListenableBuilder<bool>(
                  valueListenable: _corporateActionBadge,
                  builder: (context, show, _) {
                    if (!show) return const SizedBox.shrink();
                    return Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        key: const ValueKey('personal_center_company_action_badge'),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: context.cvColors().textWarning,
                          shape: BoxShape.circle,
                          // 描边取页面背景色，让圆点在亮色、暗色下都和背景「抠开」；
                          // 写死白色会在暗色背景上露出一圈白边
                          border: Border.all(
                            color: context.cvColors().bgFirst,
                            width: 1.5,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: context.cvColors().textFirst.s12W400,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          )
        ],
      ),
    );
  }

  Widget _tradingListWidget() {
    final list = List<MSXUserCenterRowType>.from(tradingList);
    // 渠道开关仅控制币币合约；RWA 合约与交易页一致，始终保留入口。
    if (Global.channelConfigModel?.appConfig?.showFutures != true) {
      list.remove(MSXUserCenterRowType.future_trade);
    }
    return _buildListWidget(list);
  }

  Widget _supportListWidget() {
    List<MSXUserCenterRowType> list = List.from(supportList);
    // 游客可点击后台入口进入登录；登录后仍按资格过滤，未配置 H5 的环境不展示。
    final isLogin = MSXUserInfoManager().isLogin();
    final h5BaseUrl = MSXAgentCenterConfig.h5BaseUrl();
    final showAgentCenter = isLogin
        ? shouldShowAgentCenterEntry(
            isLogin: isLogin,
            agentStatus: MSXUserInfoManager().getUserInfo()?.xcardAgentStatus,
            h5BaseUrl: h5BaseUrl,
          )
        : h5BaseUrl != null && h5BaseUrl.isNotEmpty;
    if (!showAgentCenter) {
      list.remove(MSXUserCenterRowType.xcard_agentCenter);
    }
    return _buildListWidget(list);
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      margin: const EdgeInsets.only(left: 16),
      child: Text(title, style: context.cvColors().textFirst.s16W600),
    );
  }

  Widget _buildAboutUs(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MSXPerformancePageRoute(builder: (context) => const MSXAboutJCPage()),
        );
      },
      child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(
                      color: context.cvColors().borderSubtle, width: 0.5))),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsTips,
                      noDark: true),
                  width: MSXUIConstants.px_18,
                  height: MSXUIConstants.px_18,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcATop)),
              const SizedBox(width: 6),
              Text(
                context.l10n().about_us,
                style: context.cvColors().textFirst.s15W400,
              ),

              const SizedBox(width: 26),
              //右边
              Flexible(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 红点
                    if (isShowUpgradeRed)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: context.cvColors().textError,
                          shape: BoxShape.circle,
                        ),
                      ),
                    // 文字
                    Flexible(
                      child: Text(
                        bottomVersionTip ?? "",
                        style: isShowUpgradeRed
                            ? context
                                .cvColors()
                                .textFirst
                                .s14W400
                                .copyWith(height: 18 / 14)
                            : context
                                .cvColors()
                                .textSecond
                                .s14W400
                                .copyWith(height: 18 / 14),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(width: 6),
                    SvgPicture.asset(
                        context.assetNoDark(
                            MsximageAsset.assetSvgMsxUserArrowRight),
                        width: MSXUIConstants.px_15,
                        height: MSXUIConstants.px_15,
                        colorFilter: ColorFilter.mode(
                            isShowUpgradeRed
                                ? context.cvColors().textFirst
                                : context.cvColors().textSecond,
                            BlendMode.srcATop))
                  ],
                ),
              ),
            ],
          )).marginOnly(bottom: 20),
    );
  }
}

extension on MSXPersonalCenterPageState {
  /// 扫码
  void _onScan() {
    context.push(MSXRouterManifest.scanQrPage).then((value) async {
      // 扫码页关闭时当前页面可能已销毁，避免继续操作已失效的 context
      if (!mounted) return;
      if (value is String) {
        if (value.contains('qrLogin')) {
          /// 扫码登录
          _onQrLogin(value: value);
        } else if (value.contains('&&tokenLogin:')) {
          /// 测试使用进行手机端多设备登录
          _onMultiDeviceLogin(value: value);
        } else if (value.contains("accounts/register") &&
            MSXUserInfoManager().isLogin() == false) {
          /// kol链接邀请码, 仅未登录时处理
          final inviteCode = Uri.parse(value).queryParameters['ref'] ?? "";
          if (inviteCode.isEmpty) {
            return;
          }
          // 缓存邀请码，默认保存7天, 然后打开注册页面
          MSXLocalDataStoreStrategy.setString(
            MSXNativeEventNames.EVENT_APPLINKS_INVITE_CODE,
            inviteCode,
            const Duration(seconds: 7 * 24 * 3600),
          ).then((value) => pushToRegister());
        } else {
          /// 一般路由
          pushTo(context, uri: value);
        }
      }
    }).onError((error, stackTrace) {
      // do somthing
    });
  }

  void _onTapWealCenter() {
    String wealCenterUrl =
        MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
    pushToWebView(
        url: wealCenterUrl, title: context.l10n().welfare_center_title);
  }

  void _onTapPreIPO() {
    String preIPOUrl = MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.preIPOUrl);
    pushToWebView(url: preIPOUrl, title: context.l10n().personal_center_pre_ipo);
  }

  void _onTapAgentCenter() {
    _agentCenterLauncher.launch(isActive: () => mounted);
  }

  /// 免登失败提示：按平台返回的拒绝原因展示对应本地化文案。
  String _agentSsoFailureText(MSXAgentSsoFailure failure) {
    final l10n = context.l10n();
    switch (failure) {
      case MSXAgentSsoFailure.notEligible:
        return l10n.user_center_xcard_agent_not_eligible;
      case MSXAgentSsoFailure.emailUnverified:
        return l10n.user_center_xcard_agent_email_unverified;
      case MSXAgentSsoFailure.accountRestricted:
        return l10n.user_center_xcard_agent_account_restricted;
      case MSXAgentSsoFailure.sessionInvalid:
      case MSXAgentSsoFailure.serviceUnavailable:
        return l10n.user_center_xcard_agent_unavailable;
    }
  }

  void _onTapInvitation() {
    context.push(MSXRouterManifest.invitationCommissionPath);
  }

  /// 扫码登录
  void _onQrLogin({required String value}) {
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }
    final qrKey = value.split('&');
    String? firstQrKey;
    if (qrKey.isNotEmpty) {
      firstQrKey = qrKey[0];
    }
    if (firstQrKey.isNotNullOrEmpty == true) {
      // 未返回私钥或请求失败时进入失败页；页面已销毁时不再跳转
      msxAuthorizeQrLogin(
        authorize: () =>
            _repository.authorizeQrLoginPrivateKey(qrKey: firstQrKey!),
        isActive: () => mounted,
        onAuthorized: (value) => _qrLogin(value: value),
        onFailed: () =>
            context.push(MSXRouterManifest.qrLoginPage(isSuccess: false)),
      );
    }
  }

  void _qrLogin({required MSXQrLoginPrivateKey value}) async {
    final qrKey = value.qrKey;
    final privateKey = value.privateKey;
    if (qrKey != null && privateKey != null) {
      //优化体验改造
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      try {
        MSXLoading.show();
        final sign = await sha1Encrypt(
          text: 'timestamp=$timestamp&qrKey=$qrKey',
          key: privateKey,
        );

        final loginResult = await _repository.qrLogin(
          qrKey: qrKey,
          sign: sign,
          scanStatus: '1',
          timestamp: timestamp,
        );

        MSXLoading.dismiss();

        if (mounted) {
          if (loginResult != null) {
            context.push(MSXRouterManifest.qrLoginPage(
              isSuccess: true,
              qrKey: qrKey,
              privateKey: privateKey,
              clientIp: loginResult.clientIp,
              clientIpAddr: loginResult.clientIpAddr,
              clientDeviceName: loginResult.clientDeviceName,
            ));
          } else {
            XCMToast.error("service error");
          }
        }
      } catch (e) {
        MSXLoading.dismiss();
        if (!mounted) return;
        context.push(MSXRouterManifest.qrLoginPage(isSuccess: false));
      }
    }
  }

  /// 多设备登录
  void _onMultiDeviceLogin({required String value}) {
    /// 设置flutter端token
    var token = value.replaceAll("&&tokenLogin:", "");
    MSXRequest().userInfo = MSXUserInfoModel(token: token);
    MSXUserInfoManager().getUserInfoFromApi(token: token).then((value) {
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      eventBus.fire(MSXUserInfoUpdateEvent(accessToken: value?.token));
      MSXHostAppRepository()
          .hostAppInfoApi
          .sendNotification(MSXNativeEventNames.LOGIN, {
        'token': MSXUserInfoManager().getUserInfo()?.token ?? "",
      });
    });
  }

  /// 点击列表行
  void _onTapListRow({
    required MSXUserCenterRowType type,
  }) {
    MSXEventsTrackUtil.track(MSXCommonEvent.clkEvent.name, properties: {
      MSXCommonEvent.pageId.name: 'my_account',
      MSXCommonEvent.objId.name:
          generalList.contains(type) ? 'general_features' : 'support_tools',
      MSXCommonEvent.objText.name: type.getTitle(context),
    });
    // 充提、Pre IPO 和账户功能统一拦截游客；其余五项交易工具保持公开。
    // AI 量化保留原有登录要求，登录成功后的业务权限仍由各目标页面校验。
    if ({
      MSXUserCenterRowType.coin_deposit,
      MSXUserCenterRowType.coin_withdraw,
      MSXUserCenterRowType.jc_partner,
      MSXUserCenterRowType.safe_center,
      MSXUserCenterRowType.pre_ipo,
      MSXUserCenterRowType.share_app,
      MSXUserCenterRowType.xcard_agentCenter,
      MSXUserCenterRowType.ai_quant,
      MSXUserCenterRowType.company_action,
    }.contains(type) && !MSXUserInfoManager().isLogin()) {
      MSXLoginRouters.startLoginPage(context);
      return;
    }
    switch (type) {
      case MSXUserCenterRowType.rwa_spot:
        MSXUriRouter().parse(context, '/trade/spot',
            queries: {'market': 'aapl_usdt', 'product': 'rwa'});
        break;
      case MSXUserCenterRowType.rwa_futures:
        MSXUriRouter().parse(context, '/futures/usd-m',
            queries: {'market': 'aapl_usdt', 'product': 'rwa'});
        break;
      case MSXUserCenterRowType.celebrity_holdings:
        // 名人持仓在行情页「美股 → 总览」，不再落到加密货币自选。
        MSXUriRouter().parse(context, '/market/spot',
            queries: {'index': 'us-stock'});
        break;
      case MSXUserCenterRowType.msx_privileges:
        pushToWebView(
            url: MSXAppInfoManager().getBaseH5('msx-privileges-page'),
            title: type.getTitle(context));
        break;
      case MSXUserCenterRowType.jc_partner:
        context.push(MSXRouterManifest.jcPlanPath);
        break;
      case MSXUserCenterRowType.safe_center:
        _openAccount(pageIndex: 1);
        break;
      case MSXUserCenterRowType.share_app:
        showJcAppShareWidget(context);
        break;
      case MSXUserCenterRowType.help_center:
        pushToHelpCenter();
        break;
      case MSXUserCenterRowType.coin_deposit:
        pushToDeposit();
        break;
      case MSXUserCenterRowType.coin_withdraw:
        pushToWithDraw();
        break;
      case MSXUserCenterRowType.spot_trade:
        MSXUriRouter().parse(context, '/trade/spot',
            queries: {'market': 'btc_usdt'});
        break;
      case MSXUserCenterRowType.future_trade:
        MSXUriRouter().parse(context, '/futures/usd-m',
            queries: {'market': 'eth_usdt'});
        break;
      case MSXUserCenterRowType.pre_ipo:
        _onTapPreIPO();
        break;
      case MSXUserCenterRowType.xcard_agentCenter:
        _onTapAgentCenter();
        break;
      case MSXUserCenterRowType.onChain_trade:
        pushToOnChainTrade();
        break;
      case MSXUserCenterRowType.coupon_center:
        MSXCouponCenterRouters.open(context);
        break;
      case MSXUserCenterRowType.news_point:
        MSXNewsPointRouters.open(context);
        break;
      case MSXUserCenterRowType.xcardApplication:
        context.push(MSXRouterManifest.xcardApplicationPath);
        break;
      case MSXUserCenterRowType.ai_quant:
        MSXWebGameRouters.openAiQuant(context);
        break;
      case MSXUserCenterRowType.company_action:
        MSXCorporateActionRouters.open(context);
        break;
    }
  }
}
