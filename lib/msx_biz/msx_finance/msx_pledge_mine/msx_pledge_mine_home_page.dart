import 'package:auto_size_text/auto_size_text.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flick_video_player/flick_video_player.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_play_guid_urls.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_new_coin_mine_list_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:video_player/video_player.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCPledgeMineHomePage extends ConsumerStatefulWidget {
  const MSXJCPledgeMineHomePage({
    super.key,
    required this.index,
  });

  final int? index;

  @override
  ConsumerState<MSXJCPledgeMineHomePage> createState() => MSX_JCPledgeMineHomePageState();
}

class MSX_JCPledgeMineHomePageState extends ConsumerState<MSXJCPledgeMineHomePage> with SingleTickerProviderStateMixin {
  ///
  late TabController _tabController;

  //
  late Map? _currencyConvertMap = {};

  final double _tabHeight = 30;

  //
  final double _topBannerHeight = 8 + 120 + 8;

  // 顶部banner
  FlickManager? flickManager;

  @override
  void initState() {
    super.initState();
    _initUI();
    _getCurrencyConvert();
  }

  @override
  void dispose() {
    flickManager?.dispose();
    kGlobalRef.read(LaunchpoolListNumProvider.notifier).update((state) => 0);
    super.dispose();
  }

  FlickManager initPlayManager() {
    return FlickManager(
      videoPlayerController: VideoPlayerController.networkUrl(
        Uri.parse(getStakeLanguagePlayUrl()),
      ),
    );
  }

  void _initUI() {
    late int index = widget.index ?? 0;
    if (index < 0 || index > 2) {
      index = 0;
    }
    _tabController = TabController(length: 2, vsync: this);
    _tabController.index = index;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(LaunchpoolListNumProvider, (previous, next) {
      if (previous == null) {
        return;
      }
      if (next == 0) {
        _tabController.index = 1;
      } else {
        _tabController.index = 0;
      }
    });
    return _getBody();
  }

  Widget _getBody() {
    // double indicatorWeight = 2;
    // double sizedBoxHeight = _isVisible ? MSXJCScreenUtil.getKeyboardH(context) : 0;
    // double contentHeight = kJCScreenUtil.screenHeight - _tabHeight - kJCScreenUtil.navBarHeight - sizedBoxHeight - indicatorWeight - 120;
    return ExtendedNestedScrollView(
      clipBehavior: Clip.none,
      onlyOneScrollInBody: true,
      pinnedHeaderSliverHeightBuilder: () {
        return 44;
      },
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverPersistentHeader(
            delegate: MSXStickyWidgetDelegate(
              child: PreferredSize(
                preferredSize: Size.fromHeight(_topBannerHeight),
                child: _topBannerWidget(),
              ),
            ),
          ),
          SliverPersistentHeader(
            delegate: MSXStickyWidgetDelegate(
              child: _tabBarView(),
            ),
          ),
        ];
      },
      body: Container(
        color: context.cvColors().bgFirst,
        child: PageViewLifecycleWrapper(
          child: TabBarView(
            controller: _tabController,
            children: [
              //进行中
              MSXJCNewCoinMineListPage(
                currencyConvertMap: _currencyConvertMap,
                isClosed: false,
              ),
              //已结束
              MSXJCNewCoinMineListPage(
                currencyConvertMap: _currencyConvertMap,
                isClosed: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBannerWidget() {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return Container(
      width: kJCScreenUtil.screenWidth - 32,
      height: 97,
      padding: const EdgeInsets.only(bottom: 1, right: 6, left: 16),
      margin: const EdgeInsets.only(top: 24, right: 16, left: 16, bottom: 0),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.cvColors().borderSubtle, width: 0.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: kJCScreenUtil.screenWidth - 175,
                child: AutoSizeText(context.l10n().finance_launchpool_banner_title, // "质押赚币，安全可靠",
                    maxLines: 2,
                    style: context.size16Color1D1D1F().copyWith(
                          height: 1,
                          fontWeight: FontWeight.w600,
                        ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )),
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      final lan = mapToZendeskLang(MSXAppInfoManager().appInfo?.lang ?? 'en');
                      final url = "https://support.jucoin.blog//hc/$lan/articles/48096649660057";
                      pushToWebView(url: url);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.only(left: 6, right: 6, top: 2, bottom: 2),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgThird,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(context.l10n().finance_product_introduction, // "产品介绍",
                          style: context.h4().copyWith(
                                height: 1,
                                color: context.cvColors().textFirst,
                              ),
                          strutStyle: const StrutStyle(
                            forceStrutHeight: true,
                          )),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Container(
            height: double.infinity,
            alignment: Alignment.centerRight,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxFinanceLaunchpoolBannerIcon),
              width: 110,
              height: 79,
            ),
          )
        ],
      ),
    );
  }

  PreferredSize _tabBarView() {
    final counter = ref.watch(LaunchpoolListNumProvider) ?? 0;
    return PreferredSize(
        preferredSize: const Size.fromHeight(44),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorWeight: 2,
            labelPadding: const EdgeInsets.symmetric(horizontal: 16),
            indicator: const MSXJCCustomIndicator(),
            labelStyle: context
                .cvColors()
                .textFirst
                .s16W600,
            unselectedLabelStyle: context
                .cvColors()
                .textThird
                .s16W600,
            unselectedLabelColor: context.cvColors().textThird,
            onTap: (index) {
              _hideKeyShowUnfocus();
            },
            tabs: [
              Tab(
                text: context.l10n().in_progress + '($counter)',
              ),
              Tab(
                text: context.l10n().ended,
              ),
            ],
          ),
        ));
  }

  /// 关闭键盘并失去焦点
  void _hideKeyShowUnfocus() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  // 获取所有币种折算价格
  void _getCurrencyConvert() {
    MSXFinanceRepository().getCurrencyConvert().then((value) {
      setState(() {
        _currencyConvertMap = value;
      });
    });
  }
}
