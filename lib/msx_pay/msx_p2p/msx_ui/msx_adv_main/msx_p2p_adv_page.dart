import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_data_store.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_p2p_currency_select_alert.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_type_page.dart';

class MSXP2pAdvPage extends StatefulWidget {
  const MSXP2pAdvPage(
      {super.key,
      required this.index,
      required this.thirdPartyTap,
      required this.closeScreenController});

  final int index;

  final VoidCallback thirdPartyTap;



  final MSXCloseScreenController closeScreenController;

  @override
  MSXP2pAdvPageState createState() => MSXP2pAdvPageState();
}

class MSXP2pAdvPageState extends State<MSXP2pAdvPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _p2pRepository = MSXP2pRepository();

  List<MSXCurrencyListModel>? _allCurrencyList; //法币总列表
  List<MSXCurrencyListModel>? _userCurrencyList; //用户可用法币列表

  String? _currentFait; //当前法币

  List<MSXP2pMarketConfigModel> _pageList = []; //交易币种类型列表

  final _advPageController = MSXAdvPageController();

  @override
  void initState() {
    super.initState();
    MSXP2pMarketConfigRepository().updateMarketConfig();
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: widget.index);
    _tabController.addListener(() {
      widget.closeScreenController.toCloseScreen();
    });
    _getCurrency();
    // _getP2pUserInfo();
  }

  void _getCurrency() {
    _p2pRepository.getCurrencyList().then((value) {
      _allCurrencyList = value;
      setShowFait();
      _p2pRepository.getUserCurrencyList().then((value) {
        //需要排除总的列表里没有的
        var filterList = value
            ?.filter((element) =>
                _allCurrencyList
                    ?.firstWhereOrNull((e) => e.enName == element.enName) !=
                null)
            .toList();
        _userCurrencyList = filterList;
      }).onError((error, stackTrace) {
        setState(() {});
      });
    });
  }

  //刚打开页面，取用户选择法币的缓存里的法币，如果没有，则取用户可用的里的
  void setShowFait() {
    if (_allCurrencyList != null && _allCurrencyList?.isNotEmpty == true) {
      getChooseP2pFait().then((value) {
        setState(() {
          if (value.isNotNullOrEmpty) {
            if (_allCurrencyList?.any((element) => element.enName == value) ==
                true) {
              _currentFait = value;
            } else {
              _currentFait=_allCurrencyList?.firstWhereOrNull((element) => element.enName == 'CNY')?.enName;
              if(_currentFait==null) {
                _currentFait = _allCurrencyList?[0].enName;
              }
            }
          } else {
            _currentFait=_allCurrencyList?.firstWhereOrNull((element) => element.enName == 'CNY')?.enName;
            if(_currentFait==null) {
              _currentFait = _allCurrencyList?[0].enName;
            }

          }
        });
        _getFaitPage(fait: _currentFait);
      });
    } else {
      var usdM = _allCurrencyList
          ?.firstWhereOrNull((element) => element.enName == 'USD');
      setState(() {
        if (usdM != null) {
          _currentFait = usdM.enName;
        } else {
          if (_allCurrencyList != null &&
              _allCurrencyList?.isNotEmpty == true) {
            _currentFait = _allCurrencyList?[0].enName;
          } else {
            _currentFait = 'USD';
          }
        }
      });
      _getFaitPage(fait: _currentFait);
    }
  }

  // void _getP2pUserInfo() {
  //   _p2pRepository.getP2pUserInfo().then((value) {
  //     _p2pUserInfoModel = value;
  //   });
  // }

  void _getFaitPage({String? fait}) {
    var faitPageList = MSXP2pMarketConfigRepository()
        .getAllMarketConfig()
        .filter((element) => element.currency == fait?.toLowerCase())
        .toList();
    _pageList = faitPageList;
    _advPageController.changePageList(pageList: _pageList);
  }

  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (MSXUserInfoManager().isLogin()) {
          MSXUserInfoManager().getUserInfoFromApi().then((value) {});
        }
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LifecycleWrapper(
      onLifecycleEvent: onLifecycleEvent,
      child: Padding(
        padding: const EdgeInsets.only(top: MSXUIConstants.px_8),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom:MSXUIConstants.px_8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    height: MSXUIConstants.px_32,
                    margin: const EdgeInsets.only(left: MSXUIConstants.px_20),
                    padding: const EdgeInsets.all(MSXUIConstants.px_3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: context.cvColors().bgSecond,
                    ),
                    child: TabBar(
                        padding: EdgeInsets.zero,
                        labelStyle: TextStyle(
                            color: context.cvColors().textFirst,
                            fontSize: MSXUIConstants.textSize13,
                            fontWeight: FontWeight.w600),
                        unselectedLabelStyle: TextStyle(
                            color: context.cvColors().textThird,
                            fontSize: MSXUIConstants.textSize13,
                            fontWeight: FontWeight.w700),
                        indicatorWeight: 2,
                        isScrollable: true,
                        labelColor: context.cvColors().textFirst,
                        unselectedLabelColor: context.cvColors().textThird,
                        controller: _tabController,
                        indicator: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: context.cvColors().bgFirst),
                        labelPadding: EdgeInsets.zero,
                        tabs: [
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6)),
                            child: Tab(
                                height: 28,
                                child: Text(context.l10n().asset_seed_buy)),
                          ),
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6)),
                            child: Tab(
                                height: 28,
                                child: Text(context.l10n().asset_seed_sell)),
                          )
                        ]),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () {
                          widget.closeScreenController.toCloseScreen();
                          p2pCurrencySelect(context,
                              selectedFait: _currentFait,
                              allCurrencyList: _allCurrencyList,
                              userCurrencyList: _userCurrencyList,
                              tapBack: (value) {
                            setState(() {
                              _currentFait = value?.enName;
                            });
                            _getFaitPage(fait: _currentFait);
                            _currentFait
                                ?.let((self) => setChooseP2pFait(fait: self));
                          });
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _currentFait ?? '',
                              style: context.font14().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: MSXFontWeightXT.medium),
                            ),
                            const SizedBox(
                              width: 4,
                            ),
                            context.walletDropDownImage()
                          ],
                        ),
                      ),
                      // InkWell(
                      //   onTap: () {
                      //     widget.closeScreenController.toCloseScreen();
                      //     showP2pMenuWidget(
                      //         context: context,
                      //         onTapChanged: (value) {
                      //           _popItemClick(value);
                      //         });
                      //   },
                      //   child: Padding(
                      //     padding: EdgeInsets.only(
                      //         left: MSXUIConstants.px_16,
                      //         top: MSXUIConstants.px_4,
                      //         bottom: MSXUIConstants.px_4),
                      //     child: SvgPicture.asset(
                      //         context.asset(MsximageAsset.assetSvgMsxP2pMoreIcon),
                      //         colorFilter: ColorFilter.mode(
                      //             context.cvColors().iconFillColor,
                      //             BlendMode.srcIn)),
                      //   ),
                      // ),
                      const SizedBox(
                        width: MSXUIConstants.px_18,
                      ),
                    ],
                  )
                ],
              ),
            ),
            Expanded(
                child: PageViewLifecycleWrapper(
              child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    MSXP2pAdvTypePage(
                      side: MSXP2pSide.buy,
                      advPageController: _advPageController,
                      currentFait: _currentFait,
                      thirdPartyTap: widget.thirdPartyTap,
                      closeScreenController: widget.closeScreenController,
                    ),
                    MSXP2pAdvTypePage(
                      side: MSXP2pSide.sell,
                      advPageController: _advPageController,
                      currentFait: _currentFait,
                      thirdPartyTap: widget.thirdPartyTap,
                      closeScreenController: widget.closeScreenController,
                    ),
                  ]),
            )),
          ],
        ),
      ),
    );
  }

}
