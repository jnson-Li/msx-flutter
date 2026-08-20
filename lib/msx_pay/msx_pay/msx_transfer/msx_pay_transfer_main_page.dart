import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_event/msx_cexpay_move_event.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_pay_transfer_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_home.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_pay/msx_event/msx_cexpay_clean_event.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_pay_enter_amount_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

class MSXPayTransferMainPage extends StatefulWidget {
  final index;

  MSXPayTransferMainPage(this.index,{super.key});

  @override
  State<StatefulWidget> createState() => MSXPayTransferMainPageState();
}

class MSXPayTransferMainPageState extends State<MSXPayTransferMainPage>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _tabIndex=0;
  @override
  void initState() {
    _tabController = TabController(length: 2, vsync: this);
    _tabController?.index=widget.index;
    _tabIndex=widget.index;
    _tabController?.addListener((){
      setState(() {
        _tabIndex=_tabController?.index??0;
      });
    });
    eventBus.on<MSXpayMoveEvent>().listen((event) {
        if(event.type==JUPAY_HOME_TRANSFER){
          _tabController?.index=0;
        }else if(event.type==JUPAY_HOME_REMITTANCE){
          _tabController?.index=1;
        }
    });

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      body: Container(
        height: double.infinity,
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(width: MSXUIConstants.commonPageMarginPro,),
                TabBar(
                  tabAlignment: TabAlignment.start,
                  labelPadding:
                      EdgeInsetsDirectional.only(end: MSXUIConstants.px_16),
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: context.cvColors().textThird.s18W600,
                  labelStyle: context.cvColors().textFirst.s18W600,
                  indicatorSize: TabBarIndicatorSize.label,
                  indicator: MSXJCCustomIndicator(indHeight: 3,radius: 1),
                  dividerHeight: 0,
                  tabs: [
                    Tab(
                      text: context.l10n().jupay_transfer,
                    ),
                    Tab(
                      text: context.l10n().jupay_remiitance,
                    ),
                  ],
                  controller: _tabController,
                  isScrollable: true,
                ),
                Expanded(child: SizedBox()),
                Visibility(
                  visible: _tabIndex==1,
                  child: InkWell(
                      onTap: () {
                        context.push(
                            "${MSXPayRouterManifest.MSXPayOrderRecordPage}?index=2");
                      },
                      child: SvgPicture.asset(
                        context.assetNoDark(
                            MsximageAsset.assetSvgMsxJupaySavoDepositRecord),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcIn),
                      )),
                ),
                SizedBox(width: MSXUIConstants.commonPageMarginPro,),
              ],
            ),
            Expanded(
                child: TabBarView(controller: _tabController, children: [
              Container(
                width: double.infinity,
                height: double.infinity,
                child: MSXPayEnterAmountPage(
                    enterAmoutPageArgs: MSXPayEnterAmountPageArgs(
                        fromType: MSXPayEnterAmountFromType.home)),
              ),
              Container(
                width: double.infinity,
                height: double.infinity,
                child: MSXJpRemittanceHome(isTab: true,),
              )
            ])),
          ],
        ),
        width: double.infinity,
      ),
    ));
  }
}
