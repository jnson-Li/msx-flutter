import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_widgets/msx_edit_optional_list_widget.dart';

///编辑自选的页面
class MSXEditOptionalPage extends StatefulWidget {
  const MSXEditOptionalPage({super.key, required this.initIndex});


  //初始化的tab角标
  final int initIndex;

  @override
  State<MSXEditOptionalPage> createState() => MSXEditOptionalPageState();
}

class MSXEditOptionalPageState extends State<MSXEditOptionalPage>
    with SingleTickerProviderStateMixin {

  late TabController _tabController;
  late List<String> titleList;
  final List<Widget> _tabPages = [];

  late int tabIndex;

  late MSXQuotaRepo _quotaRepository;
  List<MSXSpotSymbolStar?>? spotLastList;
  List<MSXSpotSymbolStar?>? futuresLastList;
  List<MSXSpotSymbolStar?>? onChainLastList;


  @override
  void initState() {
    super.initState();
    _quotaRepository = MSXQuotaRepo();
    tabIndex = widget.initIndex;
    _tabController = TabController(length: 3, vsync: this);
    _tabController.index = tabIndex;
    _tabPages.addAll([
      ChildPageLifecycleWrapper(
        index: 0,
        wantKeepAlive: true,
        onLifecycleEvent: (event) {},
        child: MSXEditOptionalListWidget(
          bizType: MSXBizType.spot,
          lastSymbolCallback: (value) {
            spotLastList = value;
          },
        ),
      ),
      ChildPageLifecycleWrapper(
        index: 1,
        wantKeepAlive: true,
        onLifecycleEvent: (event) {},
        child: MSXEditOptionalListWidget(
          bizType: MSXBizType.futures,
          lastSymbolCallback: (value) {
            futuresLastList = value;
          },
        ),
      ),
      ChildPageLifecycleWrapper(
        index: 2,
        wantKeepAlive: true,
        onLifecycleEvent: (event) {},
        child: MSXEditOptionalListWidget(
          bizType: MSXBizType.onChain,
          lastSymbolCallback: (value) {
            onChainLastList = value;
          },
        ),
      )
    ]);
  }

  @override
  Widget build(BuildContext context) {
    titleList = [context.l10n().flutter_spot, context.l10n().flutter_futures, '链上'];
    return _obtainBody();
  }

  Widget _obtainBody() {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().edit_optional, //编辑自选
        isBackText: false,
        actions: [_obtainActionButton()],
      ),
      body: _obtainTab(),
    );
  }

  Widget _obtainActionButton() {
    return InkWell(
      onTap: () {
        //更新市场
        _quotaRepository
            .updateOptionalLists(spotLastList, futuresLastList, onChainLastList)
            .then((value) {
          eventBus.fire(MSXQuotaEvent());
          context.popHybrid();
        });
      },
      child: Text(
        context.l10n().finish, //完成
        style: context.font16().copyWith(
            color: context.cvColors().main, fontWeight: MSXFontWeightXT.medium),
      ),
    );
  }

  Widget _obtainTab() {
    return DefaultTabController(
        length: titleList.length,
        child: Column(
          children: [
            Container(
              alignment: Alignment.centerLeft,
              margin: const EdgeInsets.only(
                  left: MSXUIConstants.px_20,
                  right: MSXUIConstants.px_20,
                  top: MSXUIConstants.px_20),
              child: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                // padding: const EdgeInsets.only(right: 16),
                controller: _tabController,
                isScrollable: true,
                indicator: MSXJCCustomIndicator(),
                labelColor: context.cvColors().textFirst,
                labelPadding:
                    const EdgeInsets.fromLTRB(0, 0, MSXUIConstants.px_20, 0),
                labelStyle: context.font16().copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                unselectedLabelStyle: context.font16().copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                // tabs: widget.tabs
                tabs: titleList
                    .map((item) => Tab(
                          text: item,
                          height: 25,
                        ))
                    .toList(),
              ),
            ),
            // Container(
            //   height: 1,
            //   color: context.cvColors().divideFirstLine,
            // ),
            const MSXCommonDividerLine(),
            Expanded(
                child: PageViewLifecycleWrapper(
              child: TabBarView(
                controller: _tabController,
                children: _tabPages,
              ),
            )),
          ],
        ));
  }

}
