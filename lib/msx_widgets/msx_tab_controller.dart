import 'package:msx/msx_widgets/msx_horizontal_safe_area.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXJCTabControl extends ChangeNotifier {
  int index = 0;

  void animateTo(int index) {
    this.index = index;
    notifyListeners();
  }
}

class MSXJCTabController extends StatefulWidget {
  const MSXJCTabController(
      {super.key,
      required this.titles,
      required this.tabPages,
      this.canScroll = false,
      this.duoSidebar = false,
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
  final bool duoSidebar;
  final Function(int) callback;
  final Function(int)? normalCallback; //正常情况返回的index
  final MSXJCTabControl? control;
  final double? tabPadding; //两个tab之间的间距
  final double? marginTop;

  final double? marginLeft;

  final FontWeight? fontWeiget;

  ///字体
  final bool? isShowLine;
  @override
  MSX_JCTabControllerState createState() => MSX_JCTabControllerState();
}

class MSX_JCTabControllerState extends State<MSXJCTabController> with SingleTickerProviderStateMixin {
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

  /// Tab 文字。用固定 Strut 统一基线：Switzer 与回退字体 PingFang 的行度量不同，
  /// 纯中文和中英混排的标签不加 Strut 会出现几像素的上下错位。
  Widget _buildTabLabel(String text) {
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      strutStyle: const StrutStyle(
        fontFamily: 'Switzer',
        fontFamilyFallback: ['PingFang SC', 'Roboto'],
        fontSize: 18,
        height: 24 / 18,
        forceStrutHeight: true,
        leadingDistribution: TextLeadingDistribution.even,
      ),
    );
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

    // 账户页可选择侧栏，其他调用方保持横向 Tab；正文使用相同的 State 重排。
    return DefaultTabController(
      length: widget.titles.length,
      child: Container(
        color: context.cvColors().bgFirst,
        margin: EdgeInsets.only(
          top: widget.marginTop ?? MediaQuery.of(context).padding.top,
        ),
        // 资产账户导航与正文共同避让系统侧边区域，并用安全区内宽度判断分栏；
        // 非资产调用方保留原有横向布局，不改变账户选择或页面数据生命周期。
        child: MSXHorizontalSafeArea(
          enabled: widget.duoSidebar,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  widget.duoSidebar && MSXDuoLayout.twoPane(context, constraints);
              final navigation = wide
                  ? AnimatedBuilder(
                      animation: _tabController,
                      builder: (context, _) => ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: widget.titles.length,
                        itemBuilder: (context, index) => ListTile(
                          selected: _tabController.index == index,
                          selectedColor: context.cvColors().main,
                          // 侧栏不复用横向 Tab 的固定单行 Strut，长名称/大字号允许自然换行。
                          title: Text(widget.titles[index],
                              softWrap: true,
                              style: const TextStyle(fontSize: 16, height: 1.4)),
                          onTap: () => _tabController.animateTo(index),
                        ),
                      ),
                    )
                  : _buildHorizontalTabs(context);
              final pages = TabBarView(
                controller: _tabController,
                physics: widget.canScroll
                    ? const BouncingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                children: thisTabPages,
              );
              if (!widget.duoSidebar) {
                return Column(
                  children: [
                    navigation,
                    if (widget.isShowLine ?? false)
                      MSXCommonDividerLine(
                        lineHeight: .5,
                        color: context.cvColors().borderSubtle,
                      ),
                    Expanded(child: pages),
                  ],
                );
              }
              return MSXDuoSplitView(
                active: widget.duoSidebar,
                // 只扩大资产内屏导航；单屏仍使用原横向标签栏。
                primaryWidth: 200 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5),
                primary: navigation,
                secondary: pages,
                compactBuilder: (context, tabs, pages) => Column(
                  children: [
                    tabs,
                    if (widget.isShowLine ?? false)
                      MSXCommonDividerLine(
                        lineHeight: .5,
                        color: context.cvColors().borderSubtle,
                      ),
                    Expanded(child: pages),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalTabs(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 48,
    child: TabBar(
      dividerHeight: 0,
      tabAlignment: TabAlignment.start,
      padding: EdgeInsets.symmetric(
        horizontal: widget.marginLeft ?? MSXUIConstants.px_16,
      ),
      controller: _tabController,
      isScrollable: true,
      indicatorWeight: 2,
      labelColor: context.cvColors().textFirst,
      unselectedLabelColor: context.cvColors().textThird,
      indicator: const BoxDecoration(border: Border()),
      labelPadding: EdgeInsets.fromLTRB(
        0,
        0,
        widget.tabPadding ?? MSXUIConstants.px_16,
        0,
      ),
      labelStyle: context.cvColors().textFirst.s18W700,
      unselectedLabelStyle: context.cvColors().textThird.s18W700,
      tabs: widget.titles.map((item) {
        if (item == context.l10n().home_stocks) {
          return Tab(
            height: 28,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(child: _buildTabLabel(item)),
                Positioned(
                  top: -8,
                  right: -12,
                  child: ClipRect(
                    clipBehavior: Clip.none,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.only(left: 4, right: 4, top: 1),
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3ED),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'New',
                        style: context.cvColors().main.s10W500.copyWith(
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return Tab(height: 28, child: _buildTabLabel(item));
      }).toList(),
    ),
  );
}
