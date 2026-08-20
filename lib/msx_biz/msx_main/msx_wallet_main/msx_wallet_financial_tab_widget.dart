import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletTabWidget extends StatefulWidget {
  const MSXWalletTabWidget({
    super.key,
    required this.tabs,
    required this.tabController,
    this.height,
    this.unselectedLabelStyle,
    this.labelStyle
  });

  final TabController tabController;
  final List<String> tabs;
  final double? height;
  final TextStyle? unselectedLabelStyle;
  final TextStyle? labelStyle;

  @override
  State<StatefulWidget> createState() {
    return MSXWalletTabWidgetState();
  }
}

class MSXWalletTabWidgetState extends State<MSXWalletTabWidget> {
  @override
  Widget build(BuildContext context) {
    return  Row(
      children: [
        Expanded(
            child: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                isScrollable: true,
                indicatorWeight: 2,
                padding:  const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
                controller: widget.tabController,
                unselectedLabelColor: context.cvColors().textThird,
                unselectedLabelStyle:widget.unselectedLabelStyle?? context.cvColors().textThird.s16W700,
                labelColor: context.cvColors().textFirst,
                labelStyle:widget.labelStyle??context.cvColors().textFirst.s16W700,
                labelPadding: const EdgeInsets.fromLTRB(0, MSXUIConstants.px_8, MSXUIConstants.commonPageMarginPro,0),
                indicator: MSXJCCustomIndicator(indHeight: 3,radius: 1),
                tabs: widget.tabs.map((title)=>Tab(
                  text:title,
                  height:widget.height??MSXUIConstants.px_40,
                )).toList()
            )
        )
      ],
    );
  }
}
