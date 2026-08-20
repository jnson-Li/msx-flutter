import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_adv_manage_list_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_adv_publish_alert.dart';

class MSXP2pAdvManageMainPage extends StatefulWidget {
  const MSXP2pAdvManageMainPage({super.key, this.index = 0});

  final int index;

  @override
  State<MSXP2pAdvManageMainPage> createState() => MSX_P2pAdvManageMainPageState();
}

class MSX_P2pAdvManageMainPageState extends State<MSXP2pAdvManageMainPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _repository = MSXP2pRepository();

  MSXP2pSide _side = MSXP2pSide.buy;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(initialIndex: widget.index, length: 2, vsync: this);
    _tabController.addListener(() {
      // 切换
      _side = _tabController.index == 0 ? MSXP2pSide.buy : MSXP2pSide.sell;
    });
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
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
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().otc_adv_management,
        actions: [
          InkWell(
            onTap: _onPublish,
            child: Text(
              context.l10n().otc_issue,
              style: context.h3().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.medium),
            ),
          ),
        ],
      ),
      body: LifecycleWrapper(
        onLifecycleEvent: _onLifecycleEvent,
        child: Column(
          children: [
            SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                height: 30,
                margin: EdgeInsets.only(left: 20),
                padding: EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: context.cvColors().bgSecond,
                ),
                child: TabBar(
                    padding: EdgeInsets.zero,
                    labelStyle: TextStyle(
                        color: context.cvColors().textFirst,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                    unselectedLabelStyle: TextStyle(
                        color: context.cvColors().textSecond,
                        fontSize: 13,
                        fontWeight: FontWeight.w400),
                    indicatorWeight: 2,
                    isScrollable: true,
                    controller: _tabController,
                    indicator: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: context.cvColors().bgFirst),
                    labelPadding: EdgeInsets.zero,
                    tabs: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6)),
                        child: Tab(
                            height: 26,
                            child: Text(context.l10n().asset_seed_buy)),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6)),
                        child: Tab(
                            height: 26,
                            child: Text(context.l10n().asset_seed_sell)),
                      )
                    ]),
              ),
            ),
            SizedBox(height: 8),
            MSXCommonDividerLine(color: context.cvColors().divideSecondLine),
            Expanded(
              child: PageViewLifecycleWrapper(
                child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: const [
                    MSXP2pAdvManageListPage(
                      side: MSXP2pSide.buy,
                    ),
                    MSXP2pAdvManageListPage(
                      side: MSXP2pSide.sell,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 发布/编辑
  void _onPublish() {
    MSXLoading.show();
    _repository.getUserPayList().then((value) {
      MSXLoading.dismiss();
      final activePays = value?.filter((element) => element.status == 1) ?? [];
      final havePays = activePays.isNotEmpty;
      final isBind =
          MSXUserInfoManager().getUserInfo()?.mobile.isNotNullOrEmpty ?? false;
      if (havePays & isBind) {
        _repository.getUserCurrencyList().then((value) {
          final configList = MSXP2pMarketConfigRepository().getAllMarketConfig();
          final list = configList
              .filter((mConfig) =>
                  value?.firstWhereOrNull((element) =>
                          element.enName?.toLowerCase() ==
                          mConfig.currency?.toLowerCase()) !=
                      null &&
                  mConfig.merchantEnabled == true)
              .toList();

          if (list.isEmpty) {
            showBasicDialog(
              context: context,
              title: context.l10n().jc_reminder,
              content: context.l10n().no_market_tip,
              positiveText: context.l10n().jc_sure,
            );
          } else {
            // 编辑
            MSXP2pRouters.goAdvPublishIssuePage(context,
                side: _side, callBack: (value) {});
          }
        });
      } else {
        showAdvPublicSheet(context, havePays: havePays);
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }
}

class MSXP2pAdvManageListPage extends StatefulWidget {
  const MSXP2pAdvManageListPage({
    super.key,
    required this.side,
  });

  final MSXP2pSide side;

  @override
  State<MSXP2pAdvManageListPage> createState() => MSX_P2pAdvManageListPageState();
}

class MSX_P2pAdvManageListPageState extends State<MSXP2pAdvManageListPage> {
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  final _repository = MSXP2pRepository();

  int _pageNo = 1;
  List<MSXAdvModel>? _list;

  /// p2p用户信息
  MSXP2pUserInfoModel? p2pUserInfoModel;

  @override
  void initState() {
    super.initState();
    _getP2PUserInfo();
    _refreshController.loadNoData();
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _onRefresh();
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
    final list = _list;
    return ChildPageLifecycleWrapper(
      index: widget.side == MSXP2pSide.buy ? 0 : 1,
      onLifecycleEvent: _onLifecycleEvent,
      wantKeepAlive: true,
      child: Column(
        children: [
          Expanded(
            child: SmartRefresher(
              controller: _refreshController,
              enablePullUp: true,
              onRefresh: _onRefresh,
              onLoading: _onLoading,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: list == null
                    ? 10
                    : list.isEmpty
                        ? 1
                        : list.length,
                itemBuilder: _itemBuilder,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    final list = _list;
    if (list == null) {
      return const MSXAdvManageListShimmerWidget();
    } else if (list.isEmpty) {
      return const MSXEmptyDataWidget();
    } else {
      final model = list[index];
      return MSXAdvManageListWidget(
        model: MSXAdvManageListWidgetModel.fromModel(model),
        p2pUserInfoModel: p2pUserInfoModel,
        onEdit: () {
          // 编辑
          _onEdit(model);
        },
        onList: () {
          // 上架
          _onList(model);
        },
        onCancel: () {
          // 下架
          _onCancel(model);
        },
        onShare: () {
          Clipboard.setData(ClipboardData(text: model.shareCode ?? ''));
          XCMToast.success(context.l10n().copy_success);

        },
      );
    }
  }

  /// 获取p2p用户信息
  void _getP2PUserInfo() {
    MSXP2pRepository().getP2pUserInfo().then((value) {
      if (mounted) {
        setState(() {
          p2pUserInfoModel = value;
        });
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  void _onRefresh() {
    _pageNo = 1;
    _getData();
  }

  void _onLoading() {
    _pageNo++;
    _getData();
  }

  /// 数据请求
  void _getData() {
    final pageNo = _pageNo;
    _repository
        .getAdvList(
      isMyself: true,
      types: widget.side == MSXP2pSide.buy ? 1 : 0,
      pageNo: pageNo,
    )
        .then((value) {
      if (pageNo == 1) {
        _refreshController.refreshCompleted(
            resetFooterState: value?.length == 10);
        setState(() {
          _list = value ?? [];
        });
      } else {
        if (value?.length != 10) {
          _refreshController.loadNoData();
        } else {
          _refreshController.loadComplete();
        }
        setState(() {
          _list?.addAll(value ?? []);
        });
      }
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
      setState(() {
        _list ??= [];
      });
    });
  }

  // 编辑
  void _onEdit(MSXAdvModel model) {
    MSXLoading.show();
    _repository.getUserPayList().then((value) {
      if (value == null || value.isEmpty) {
        MSXLoading.dismiss();
        showBasicDialog(
          context: context,
          title: context.l10n().jc_reminder,
          content: context.l10n().otc_add_payment_tip,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().leave,
          positiveOnPressed: () {
            context.popHybrid();
            // 支付方式
            MSXP2pRouters.startPayoutMethods(context);
          },
        );
      } else {
        final activePays = value.filter((element) => element.status == 1);
        if (activePays.isEmpty) {
          MSXLoading.dismiss();
          showBasicDialog(
            context: context,
            title: context.l10n().jc_reminder,
            content: context.l10n().otc_payee_way2,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().leave,
            positiveOnPressed: () {
              context.popHybrid();
              // 支付方式
              MSXP2pRouters.startPayoutMethods(context);
            },
          );
        } else {
          MSXLoading.dismiss();
          // 编辑
          MSXP2pRouters.goAdvPublishIssuePage(context,
              side: widget.side, id: model.id, callBack: (value) {
            if (value) {
              _onRefresh();
            }
          });
        }
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
      MSXLoading.dismiss();
    });
  }

  // 上架
  void _onList(MSXAdvModel model) {
    if (model.pays?.isEmpty ?? true) {
      showBasicDialog(
        context: context,
        title: context.l10n().jc_reminder,
        content: context.l10n().ads_up_content,
        negativeText: context.l10n().cancel,
        positiveText: context.l10n().re_edit,
        positiveOnPressed: () {
          context.popHybrid();
          _onEdit(model);
        },
      );
    } else {
      final id = model.id;
      if (id != null) {
        _changeStatus(id: id, status: '1');
      }
    }
  }

  // 下架
  void _onCancel(MSXAdvModel model) {
    final id = model.id;
    if (id != null) {
      _changeStatus(id: id, status: '0');
    }
  }

  void _changeStatus({required String id, required String status}) {
    MSXLoading.show();
    _repository.doChangeEntrustStatus(id: id, status: status).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jc_operation_successful);
      _onRefresh();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
