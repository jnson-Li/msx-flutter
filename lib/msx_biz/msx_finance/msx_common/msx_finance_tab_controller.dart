import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

class MSXFinanceTabControl extends ChangeNotifier {
  int index = 0;

  void animateTo(int index) {
    this.index = index;
    notifyListeners();
  }
}

class MSXFinanceTabController extends StatefulWidget {
  const MSXFinanceTabController(
      {super.key,
      required this.titles,
      required this.tabPages,
      this.canScroll = false,
      this.tabPadding,
      required this.callback,
      this.normalCallback,
      this.control,
      this.marginTop,
      this.isShowLine = false,
      this.marginLeft,
      this.fontWeiget});

  final List<String> titles;
  final List<Widget> tabPages;
  final bool canScroll;
  final Function(int) callback;
  final Function(int)? normalCallback; //正常情况返回的index
  final MSXFinanceTabControl? control;
  final double? tabPadding; //两个tab之间的间距
  final double? marginTop;

  final double? marginLeft;

  final FontWeight? fontWeiget;

  ///字体
  final bool? isShowLine;
  @override
  MSX_FinanceTabControllerState createState() => MSX_FinanceTabControllerState();
}

class MSX_FinanceTabControllerState extends State<MSXFinanceTabController>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _lastSelectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.titles.length, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index >= widget.tabPages.length) {
        widget.callback(_tabController.index);
        _tabController.index = _lastSelectedIndex;
      } else {
        widget.normalCallback?.call(_tabController.index);
        _lastSelectedIndex = _tabController.index;
      }
    });

    widget.control?.addListener(() {
      if (widget.control!.index != _tabController.index) {
        _tabController.animateTo(widget.control!.index);
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    widget.control?.dispose();
    _tabController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(widget.titles.length >= widget.tabPages.length);
    List<Widget> thisTabPages = [];
    thisTabPages.addAll(widget.tabPages);
    if (widget.tabPages.length != widget.titles.length) {
      int count = widget.titles.length - widget.tabPages.length;
      for (var i = 0; i < count; i++) {
        thisTabPages.add(Expanded(child: Container()));
      }
    }

    return DefaultTabController(
        length: widget.titles.length,
        child: Container(
          color: context.cvColors().bgFirst,
          margin: EdgeInsets.only(
              top: widget.marginTop ?? MediaQuery.of(context).padding.top),
          alignment: Alignment.centerLeft,
          child: Column(
            children: [
              SizedBox(
                width: MediaQuery.of(context).size.width,
                height: 46,
                child: TabBar(
                  dividerHeight: 0,
                  tabAlignment: TabAlignment.start,
                  padding: EdgeInsets.symmetric(
                      horizontal: widget.marginLeft ?? MSXUIConstants.px_16),
                  controller: _tabController,
                  isScrollable: true,
                  indicatorWeight: 2,
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor: context.cvColors().textThird,
                  indicator: const MSXJCCustomIndicator(),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 16),
                  labelStyle: context.cvColors().textFirst.s16W600,
                  unselectedLabelStyle: context.cvColors().textThird.s16W600,
                  tabs: widget.titles.map((item) {
                    return Tab(
                      text: item,
                      height: 28,
                    );
                  }).toList(),
                ),
              ),
              if (widget.isShowLine ?? false)
                MSXCommonDividerLine(
                  lineHeight: 0.5,
                  color: context.cvColors().borderSubtle,
                ),
              Expanded(
                  child: TabBarView(
                controller: _tabController,
                physics: widget.canScroll
                    ? const BouncingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                children: thisTabPages,
              )),
            ],
          ),
        ));
  }
}
