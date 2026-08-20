import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_new_coin_mine_page_view_cell.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_header.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';

const double kProgressWidth = 15;
const double kProgressHeight = 2;

class MSXJCNewCoinMineCell extends ConsumerStatefulWidget {
  const MSXJCNewCoinMineCell({
    super.key,
    required this.currencyConvertMap,
    this.item,
    this.top = 0,
    this.bottom = 16,
    this.isLeadingStyle = false,
  });

  //
  final double top;

  //
  final double bottom;

  //
  final MSXJCFinanceProductItem? item;

  //
  final Map? currencyConvertMap;

  final bool isLeadingStyle;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCNewCoinMineCellState();
  }
}

class MSX_JCNewCoinMineCellState extends ConsumerState<MSXJCNewCoinMineCell> {
  /// 初始化控制器
  late PageController _pageController;

  /// 卡片总数量
  late int _pageViewItemCount = 0;

  ///
  late double _pageViewPage = 0;

  // 当前处于第几页
  late int _currentPage = 0;

  // 是否有手势操作
  late bool _isManualScroll = false;

  ///
  late String _iconPath = "";

  ///
  late String _priceText = "--";

  ///
  late List<MSXJCNewCoinMineHeaderModel> _headerItems = [];

  /// 总奖励
  late String _totalReward = "--";

  /// 进程/期限
  late String _processDeadline = "-/-";

  ///
  late String _interestCurrency = "--";

  /// 定时器
  Timer? _timer;

  /// 轮播的定时器
  Timer? _carouselTimer;

  /// 倒计时的总时间
  late int _seconds;

  /// 倒计时的标题
  late String _countDownTitle = context.l10n().start_pre_subscription;

  /// 产品状态
  late MSXJCNewCoinMineType _financeProductStatus = MSXJCNewCoinMineType.NONE;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _initUI();
    _startTimer();
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer();
    _cancelCarouselTimer();
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      setState(() {
        _seconds--;
      });
      if (_seconds <= 0) {
        _cancelTimer();
      }
    });
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// 开始轮播的定时器
  void _startCarouselTimer() {
    _cancelCarouselTimer();
    const period = Duration(seconds: 3);
    _carouselTimer = Timer.periodic(period, (timer) {
      if (_isManualScroll == false) {
        _currentPage++;
        if (_currentPage >= _pageViewItemCount) {
          _currentPage = 0;
        }
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _cancelCarouselTimer() {
    if (_carouselTimer != null) {
      _carouselTimer?.cancel();
      _carouselTimer = null;
    }
  }

  void _initUI() {
    _pageController = PageController(
      initialPage: 0,
      keepPage: true,
    );
    //
    _pageController.addListener(() {
      setState(() {
        _pageViewPage = _pageController.page ?? 0;
        _currentPage = _pageViewPage.toInt();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    return _buildContextWidget();
  }

  void _initBuildData() {
    final List<MSXJCFinancialProductsItem>? financialProducts = widget.item?.productCollections?.first.financialProducts;
    final item = financialProducts?.first;
    if (item == null) {
      return;
    }
    final currency = item.currency?.toUpperCase() ?? "";
    //
    final precision = item.currencyPrecision ?? 0;
    //
    MSXJCNewCoinMineType financeProductStatus =
        MSXJCNewCoinMineType.fromValue(item.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    //
    final logoUrl = MSXCurrencyConfigRepository().getCurrencyConfig(currency: item.interestCurrency ?? '')?.logo;
    //
    final maxPrecision = MSXCurrencyConfigRepository().getCurrencyConfig(currency: currency)?.maxPrecision ?? 0;
    final productPrice = MSXJCPledgeMineMath.getInterestCurrencyPrice(
      productsItem: item,
      currencyConvertMap: widget.currencyConvertMap,
    ).toString().toDecimalString(scale: maxPrecision) ?? '--';
    //
    List<MSXJCNewCoinMineHeaderModel> headerItems = [];
    if (item.officialSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(siteType: MSXJCSiteType.officialSite, url: item.officialSite ?? ""),
      );
    }
    if (item.whitePaperSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(siteType: MSXJCSiteType.whitePaperSite, url: item.whitePaperSite ?? ""),
      );
    }
    if (item.regulationSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(siteType: MSXJCSiteType.regulationSite, url: item.regulationSite ?? ""),
      );
    }
    // 总奖励
    String totalReward = item.totalReward ?? "--";
    totalReward = "$totalReward ${item.interestCurrency?.toUpperCase()}";
    // 进程/期限
    int process = MSXJCPledgeMineMath.getProcess(
      productsItem: item,
      financeProductStatus: financeProductStatus,
    );
    String processDeadline = "$process/${item.duration} ${context.l10n().day}";
    // 倒计时的时间
    int seconds = MSXJCPledgeMineMath.getSeconds(
      productsItem: item,
    );
    // 倒计时的title
    String countDownTitle = MSXJCPledgeMineMath.getCountDownTitle(
      context: context,
      productsItem: item,
    );
    setState(() {
      _pageViewItemCount = financialProducts?.length ?? 0;
      _iconPath = logoUrl ?? "";
      _interestCurrency = item.interestCurrency?.toUpperCase() ?? "--";
      _priceText = "$productPrice USDT";
      _headerItems = headerItems;
      _totalReward = totalReward;
      _processDeadline = processDeadline;
      _financeProductStatus = financeProductStatus;
      _seconds = seconds;
      _countDownTitle = countDownTitle;
    });
    if (_pageViewItemCount >= 2) {
      _startCarouselTimer();
    }
  }

  Widget _buildContextWidget() {
    return Container(
      margin: EdgeInsets.only(left: 16, right: 16, bottom: widget.bottom, top: widget.top),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 0, bottom: 16),
      decoration: BoxDecoration(
        border: Border.all(
          color: context.cvColors().divideSecondLine, // 设置边框颜色
          width: 1, // 设置边框宽度
        ),
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // 卡片的头部
          MSXJCNewCoinMineHeader(
            iconPath: _iconPath,
            priceText: _priceText,
            items: _headerItems,
            interestCurrency: _interestCurrency,
            financeProductStatus: _financeProductStatus,
            isLeadingStyle: widget.isLeadingStyle,
          ),
          // 总奖励
          cellTitleValueWidget(context: context, title: context.l10n().total_rewards, value: _totalReward, top: 16),
          // 进程/期限
          cellTitleValueWidget(
            context: context,
            title: context.l10n().process_deadline,
            value: _processDeadline,
            top: 8,
          ),
          // 倒计时
          _titleTimeWidget(title: _countDownTitle, top: 8),
          // 卡片
          _pageViewWidget(),
          // 卡片进度条
          _progressView(),
        ],
      ),
    );
  }

  Widget _titleTimeWidget({
    required String title,
    double top = 14,
  }) {
    List<int> dhmsList = MSXJCPledgeMineMath.second2DHMS(_seconds);
    if (_financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
      return Container();
    }
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Row(
        children: [
          Expanded(
              child: Text(title,
                  style: cellTitleStyle(context: context),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ))),
          MSXJCCountdownWidget(values: dhmsList),
        ],
      ),
    );
  }

  /// 奖池的左右滑动进度条 15
  Widget _progressView() {
    return Container(
      width: kProgressWidth * _pageViewItemCount,
      height: kProgressHeight,
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: context.cvColors().borderSubtle,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        children: [
          Container(
            width: kProgressWidth,
            height: kProgressHeight,
            margin: EdgeInsets.only(left: kProgressWidth * _pageViewPage),
            decoration: BoxDecoration(
              color: context.cvColors().textFirst,
              borderRadius: BorderRadius.circular(2),
            ),
          )
        ],
      ),
    );
  }

  /// 奖池
  Widget _pageViewWidget() {
    return Container(
      height: 248,
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Listener(
          onPointerDown: (details) {
            if (!_isManualScroll) {
              _isManualScroll = true;
              _cancelCarouselTimer();
            }
          },
          onPointerUp: (details) {
            if (_isManualScroll) {
              _isManualScroll = false;
              if (_pageViewItemCount >= 2) {
                _startCarouselTimer();
              }
            }
          },
          child: PageView.builder(
            onPageChanged: (int index) {},
            itemCount: _pageViewItemCount,
            reverse: false,
            physics: const BouncingScrollPhysics(),
            scrollDirection: Axis.horizontal,
            controller: _pageController,
            itemBuilder: (BuildContext context, int index) {
              return MSXJCNewCoinMinePageViewCell(
                index: index,
                productItem: widget.item,
                currencyConvertMap: widget.currencyConvertMap,
              );
            },
          ),
        ),
      ),
    );
  }
}

///MARK: ---------- MSXJCNewCoinMineCellShimmer ----------
class MSXJCNewCoinMineCellShimmer extends StatelessWidget {
  const MSXJCNewCoinMineCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16, top: 10),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 20, bottom: 16),
      decoration: BoxDecoration(
        color: context.cvColors().inputBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.cvColors().white,
                  borderRadius: BorderRadius.circular(22),
                ),
              ).intoShimmer(context),
              const SizedBox(
                width: 8,
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 200,
                    height: 16,
                    decoration: BoxDecoration(
                      color: context.cvColors().white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ).intoShimmer(context),
                  const SizedBox(
                    height: 5,
                  ),
                  Container(
                    width: 108,
                    height: 11,
                    decoration: BoxDecoration(
                      color: context.cvColors().white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ).intoShimmer(context),
                ],
              )
            ],
          ),
          const SizedBox(
            height: 16,
          ),
          _titleValue(context),
          const SizedBox(
            height: 14,
          ),
          _titleValue(context),
          const SizedBox(
            height: 14,
          ),
          _titleValue(context),
          const SizedBox(
            height: 14,
          ),
          Container(
            width: kJCScreenUtil.screenWidth - 32,
            height: 185,
            decoration: BoxDecoration(
              color: context.cvColors().white,
              borderRadius: BorderRadius.circular(22),
            ),
          ).intoShimmer(context),
          _progressView(context),
        ],
      ),
    );
  }

  Widget _titleValue(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 72,
          height: 12,
          decoration: BoxDecoration(
            color: context.cvColors().white,
            borderRadius: BorderRadius.circular(22),
          ),
        ).intoShimmer(context),
        Container(
          width: 100,
          height: 12,
          decoration: BoxDecoration(
            color: context.cvColors().white,
            borderRadius: BorderRadius.circular(22),
          ),
        ).intoShimmer(context),
      ],
    );
  }

  //
  Widget _progressView(BuildContext context) {
    return Container(
      width: kProgressWidth * 3,
      height: kProgressHeight,
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgTagGrey,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        children: [
          Container(
            width: kProgressWidth,
            height: kProgressHeight,
            margin: const EdgeInsets.only(left: 0),
            decoration: BoxDecoration(
              color: context.cvColors().textFirst,
              borderRadius: BorderRadius.circular(2),
            ),
          )
        ],
      ),
    );
  }
}
