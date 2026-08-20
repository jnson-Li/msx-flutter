import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_manage/msx_adv_publish_issue_widget.dart';

class MSXUpdateAdvModelNotifier extends ChangeNotifier {
  MSXAdvModel? advModel;
  MSXP2pSide? side;

  void updateAdv({required MSXP2pSide mSide, MSXAdvModel? mAdvModel}) {
    side = mSide;
    advModel = mAdvModel;
    notifyListeners();
    advModel = null;
    side = null;
  }
}

///p2p发布广告，信息填写页面
class MSXP2pPublishAdvIssuePage extends StatefulWidget {
  const MSXP2pPublishAdvIssuePage({super.key, required this.side, this.id});

  final MSXP2pSide side;

  final String? id;

  @override
  State<MSXP2pPublishAdvIssuePage> createState() => MSX_P2pPublishAdvIssuePageState();
}

class MSX_P2pPublishAdvIssuePageState extends State<MSXP2pPublishAdvIssuePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _p2pRepository = MSXP2pRepository();

  final MSXUpdateAdvModelNotifier _updateAdvModelNotifier =
      MSXUpdateAdvModelNotifier();

  @override
  void initState() {
    super.initState();
    getAdvDetail();
    _tabController = TabController(
        initialIndex: widget.side == MSXP2pSide.buy ? 0 : 1,
        length: 2,
        vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: _getBody(context));
  }

  void getAdvDetail() {
    if (widget.id != null) {
      _p2pRepository.getEntrustInfo(id: widget.id).then((value) {
        _updateAdvModelNotifier.updateAdv(
            mSide: value?.types == 0 ? MSXP2pSide.sell : MSXP2pSide.buy,
            mAdvModel: value);
      });
    }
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

  Widget _getBody(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().otc_advert_issue,
      ),
      body: LifecycleWrapper(
        onLifecycleEvent: _onLifecycleEvent,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(left: 7),
              height: 36,
              alignment: Alignment.centerLeft,
              child: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                controller: _tabController,
                isScrollable: true,
                indicatorWeight: 2,
                labelColor: context.cvColors().textFirst,
                unselectedLabelColor: context.cvColors().blackWhiteA40,
                labelPadding: const EdgeInsets.fromLTRB(9, 0, 9, 0),
                labelStyle: context.h3().copyWith(
                      fontWeight: MSXFontWeightXT.medium2,
                    ),
                unselectedLabelStyle: context.h3().copyWith(
                      fontWeight: MSXFontWeightXT.medium2,
                    ),
                tabs: [
                  Tab(
                    text: context.l10n().asset_seed_buy,
                    height: 36,
                  ),
                  Tab(
                    text: context.l10n().asset_seed_sell,
                    height: 36,
                  )
                ],
              ),
            ),
            Expanded(
              child: PageViewLifecycleWrapper(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    MSXAdvPublishIssueWidget(
                      side: MSXP2pSide.buy,
                      updateAdvModelNotifier: _updateAdvModelNotifier,
                      id: widget.id,
                      fromSide: widget.side,
                    ),
                    MSXAdvPublishIssueWidget(
                      side: MSXP2pSide.sell,
                      updateAdvModelNotifier: _updateAdvModelNotifier,
                      id: widget.id,
                      fromSide: widget.side,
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
}
