import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXJCTabControlWithIcon extends ChangeNotifier {
  int index = 0;
  void animateTo(int index) {
    this.index = index;
    notifyListeners();
  }
}

class MSXJCTabControllerWithIcon extends StatefulWidget {
  const MSXJCTabControllerWithIcon(
      {super.key,
      required this.titles,
      required this.tabPages,
      this.canScroll = false,
      this.tabPadding,
      this.callback,
      this.control});

  final List<Pair<String, Widget?>> titles;
  final List<Widget> tabPages;
  final bool canScroll;
  final Function(int)? callback;
  final MSXJCTabControlWithIcon? control;
  final double? tabPadding; //两个tab之间的间距
  @override
  MSX_JCTabControllerWithIconState createState() =>
      MSX_JCTabControllerWithIconState();
}

class MSX_JCTabControllerWithIconState extends State<MSXJCTabControllerWithIcon>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _lastSelectedIndex = 0;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.titles.length, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index >= widget.tabPages.length) {
        widget.callback!(_tabController.index);
        _tabController.index = _lastSelectedIndex;
      } else {
        _lastSelectedIndex = _tabController.index;
      }
      setState(() {});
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
          margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          child: Column(
            children: [
              SizedBox(
                width: MediaQuery.of(context).size.width,
                height: 44,
                child: TabBar(
                  dividerHeight: 0,
                  tabAlignment: TabAlignment.start,
                  // padding: EdgeInsets.symmetric(horizontal: MSXUIConstants.px_20),
                  controller: _tabController,
                  isScrollable: true,
                  indicatorWeight: 2,
                  indicator: const BoxDecoration(),
                  padding: EdgeInsets.only(left: 20),

                  /// this.left, this.top, this.right, this.bottom
                  labelPadding: EdgeInsets.fromLTRB(0, 0, 16, 0),
                  tabs: widget.titles
                      .mapIndexed((index, item) => Tab(
                            iconMargin: EdgeInsets.zero,
                            height: 25,
                            child: Stack(
                              children: [
                                Text(
                                  item.second != null
                                      ? '${item.first}  '
                                      : item.first,
                                  style: context.font18().copyWith(
                                        color: _tabController.index == index
                                            ? context
                                                .cvColors()
                                                .textFirst
                                            : context
                                                .cvColors()
                                                .textSecond,
                                        fontWeight: MSXUIConstants.fontWeight500,
                                      ),
                                ),
                                Positioned(
                                  right: 0,
                                  child: Visibility(
                                      visible: item.second != null,
                                      child: item.second ?? Container()),
                                )
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ),
              //
              Expanded(
                  child: TabBarView(
                controller: _tabController,
                physics: widget.canScroll
                    ? null
                    : const NeverScrollableScrollPhysics(),
                children: thisTabPages,
              )),
            ],
          ),
        ));
  }
}
