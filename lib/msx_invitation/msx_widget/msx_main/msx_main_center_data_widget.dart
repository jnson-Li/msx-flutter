import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_invitation/msx_invitation_routers.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';


import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/generated/jc_assets.dart';

///数据总览组件
class MSXMainCenterDataWidget extends StatefulWidget {
  final bool? isPartner;

  const MSXMainCenterDataWidget({super.key, required this.isPartner});

  @override
  State<StatefulWidget> createState() {
    return MSX_MainCenterDataWidgetState();
  }
}

class MSX_MainCenterDataWidgetState extends State<MSXMainCenterDataWidget> with TickerProviderStateMixin {
  int mCurrentIndex = 0;
  late TabController _tabController;

  final _invitationRepository = MSXInvitationRepository();

  MSXDataSummary? _dataSummary;

  MSXTradeSummary? _tradeSummary;
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          mCurrentIndex = _tabController.index;
          getDataSummary();
        });
      }
    });
    getDataSummary();
    getTradeSummary();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void getTradeSummary() async {
    try {
      final result = await _invitationRepository.getTradeSummary();
      setState(() {
        _tradeSummary = result;
      });
    } catch (e) {}
  }

  void getDataSummary() {
    int? days;
    switch (mCurrentIndex) {
      case 1:
        days = 1;
        break;
      case 2:
        days = 7;
        break;
      case 3:
        days = 30;
        break;
    }
    _invitationRepository.getDataSummary(days).then((value) {
      setState(() {
        _dataSummary = value;
      });
    }).onError((error, stackTrace) {});
  }

  @override
  Widget build(BuildContext context) {
    return _centerDataWidget(context, widget.isPartner);
  }

  Widget _centerDataWidget(BuildContext context, bool? isPartner) {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              context.l10n().data_screening,
              style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 18,
                  color: context.cvColors().textFirst),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () {
                showBasicDialog(
                    context: context,
                    title: context.l10n().info,
                    content: context.l10n().data_tips,
                    positiveText: context.l10n().i_know);
              },
              child:
              SvgPicture.asset(
                MsximageAsset.assetSvgMsxInvitationInviteTips,
                height: 18,
                width: 18,
              )
            )
          ],
        ),
        const SizedBox(height: 17),
        _buildTabs(context),
        const SizedBox(height: 16),
        _getTabView(context, isPartner)
      ],
    ).intoContainer(
        margin:
            const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 0));
  }

  Widget _getTabView(BuildContext context, bool? isPartner) {
    var columnList = <Widget>[];
    var dataLayout = Container(
      child: Column(
        children: [
          _rowWidget(context, 0, context.l10n().my_commission,
              "${_dataSummary?.rebateAmount ?? "--"} USDT"),
          _rowWidget(context, 1, context.l10n().my_cashback,
              "${_dataSummary?.rebateBackAmount ?? "--"} USDT"),
          _rowWidget(context, 2, context.l10n().trade_friend_num,
              "${_dataSummary?.tradeUserNum ?? "--"}"),
          _rowWidget(context, 3, context.l10n().reg_friend_num,
              "${_dataSummary?.inviteesNum ?? "--"}")
        ],
      ),
    );
    columnList.add(dataLayout);
    if (isPartner != true) {
      var userAmount = double.parse(_tradeSummary?.inviteesTradeAmount ?? "0");
      var limitAmount =
          double.parse(_tradeSummary?.applyChannelTradeLimit ?? "0");
      var btnCanClick = userAmount >= limitAmount;

      var applyLayout = Column(
        children: [
          Container(
              color: context.cvColors().inputBackground,
              width: double.infinity,
              height: 1),
          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(context.l10n().apply_jc_agent,
                        style: TextStyle(
                            color: context.cvColors().textFirst,
                            fontSize: 17,
                            fontWeight: FontWeight.w600))
                    .intoAlign(alignment: Alignment.centerLeft),
                const SizedBox(
                  height: 10,
                ),
                Row(
                  children: [
                    Text(context.l10n().invitee_volume,
                        style: TextStyle(
                            color: context.cvColors().textSecond,
                            fontSize: 13,
                            fontWeight: FontWeight.w400)),
                    Text("${_tradeSummary?.inviteesTradeAmount} USDT",
                        style: TextStyle(
                            color: context.cvColors().textFirst,
                            fontSize: 13,
                            fontWeight: FontWeight.w600))
                  ],
                ),
                const SizedBox(
                  height: 20,
                ),
                InkWell(
                  onTap: btnCanClick
                      ? () {
                          MSXInvitationRouters.startPartnerApplyPage(context);
                        }
                      : null,
                  child: Container(
                    height: 32,
                    alignment: Alignment.center,
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      color: btnCanClick
                          ? context.cvColors().main
                          : context.cvColors().mainA40,
                    ),
                    child: Text(
                      context.l10n().one_click_apply,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      softWrap: true,
                      style: TextStyle(
                          fontSize: 14,
                          color: btnCanClick
                              ? context.cvColors().textBlack
                              : context.cvColors().textBlackA40,
                          fontWeight: MSXFontWeightXT.medium),
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      );
      columnList.add(applyLayout);
    }
    return Column(children: columnList);
  }

  Widget _rowWidget(
      BuildContext context, int index, String title, String value) {
    var text = Text(
        title,
        style:context.h4().copyWith(
          color: context.cvColors().textSecond,));
    return Row(
      children: [
        InkWell(
            onTap: () {
              String content = "";
              switch (index) {
                case 0:
                case 1:
                  content = context.l10n().total_profit;
                  break;
                case 2:
                case 3:
                  content = context.l10n().num_friend;
                  break;
              }
              showBasicDialog(
                  context: context,
                  title: context.l10n().info,
                  content: content,
                  positiveText: context.l10n().i_know);
            },
              child: Stack(
                children: [
                  Text(
                    title,
                    style:context.h4().copyWith(
                        color: context.cvColors().textSecond)),
              Positioned(
                left: 0,
                right: 0,
                bottom: -1,
                child: CustomPaint(
                  painter: MSXDashedUnderlinePainter(
                    color: context.cvColors().textDisable,
                    strokeWidth: 2,
                    dashWidth: 3,
                    dashSpace: 2,
                  ),
                  size: const Size(double.infinity, 1),
                ),)
                ],
              ),
            ),
        Expanded(
            child: Text(value,
                    style: context.h4().copyWith(
                      fontWeight: MSXUIConstants.fontWeight500,
                    color: context.cvColors().textFirst,) )
                    .intoAlign(alignment: Alignment.centerRight))
      ],
    ).intoContainer(margin: const EdgeInsets.only(bottom: 20));
  }

  // 自定义 tab 行：完全控制左边距，与下方内容严格左对齐
  Widget _buildTabs(BuildContext context) {
    final labels = [
      context.l10n().all_time,
      context.l10n().yesterday,
      context.l10n().last_7_days,
      context.l10n().last_30_days,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // tab 文字行，不设 mainAxisSize 以占满全宽，确保左对齐
        Row(
          children: labels.asMap().entries.map((entry) {
            final isSelected = entry.key == mCurrentIndex;
            return GestureDetector(
              onTap: () {
                setState(() {
                  mCurrentIndex = entry.key;
                  _tabController.animateTo(entry.key);
                  getDataSummary();
                });
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                // 各 tab 右侧间距，最后一项不加
                padding: EdgeInsets.only(
                    right: entry.key < labels.length - 1 ? 20 : 0),
                child: Text(
                  entry.value,
                  style: isSelected
                      ? context.cvColors().textFirst.s12W400
                      : context.cvColors().textThird.s12W400,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 6),
        // 选中指示线：与选中 tab 文字左对齐
        _buildIndicator(context, labels),
      ],
    );
  }

  // 计算选中项左边偏移，绘制 16px 宽指示线
  Widget _buildIndicator(BuildContext context, List<String> labels) {
    return LayoutBuilder(builder: (context, constraints) {
      // 通过 TextPainter 测量各 tab 文字宽度，计算指示线的 left offset
      double leftOffset = 0;
      const tabSpacing = 20.0;
      final style = context.cvColors().textFirst.s12W400;
      for (int i = 0; i < mCurrentIndex; i++) {
        final tp = TextPainter(
          text: TextSpan(text: labels[i], style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        leftOffset += tp.width + tabSpacing;
      }
      // 当前选中 tab 的文字宽度，用于指示线居中
      final selectedTp = TextPainter(
        text: TextSpan(text: labels[mCurrentIndex], style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final tabWidth = selectedTp.width;
      // 指示线在 tab 文字内居中
      final indLeft = leftOffset + (tabWidth - 16) / 2;
      return Stack(
        children: [
          SizedBox(width: constraints.maxWidth, height: 3),
          Positioned(
            left: indLeft,
            child: Container(
              width: 16,
              height: 3,
              decoration: BoxDecoration(
                color: context.cvColors().textFirst,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _getTabTextView(
    BuildContext context,
    int currentIndex,
    int tabIndex,
    String tabContent,
  ) {
    var pad = const EdgeInsets.symmetric(vertical: 7, horizontal: 12);
    var tabText = Text(tabContent,
        style: context.h3().copyWith(
            fontSize: 14,
            fontWeight: MSXUIConstants.fontWeight500,
            color: currentIndex == tabIndex
                ? context.cvColors().textFirst
                : context.cvColors().textThird),
        overflow: TextOverflow.ellipsis,
        softWrap: false);
    return currentIndex == tabIndex
        ? Container(
            decoration: BoxDecoration(
                color: context.cvColors().bgThird,
                borderRadius: const BorderRadius.all(Radius.circular(8))),
            padding: pad,
            child: tabText,
          )
        : InkWell(
            child: Container(
              padding: pad,
              child: tabText,
            ),
            onTap: () {
              setState(() {
                mCurrentIndex = tabIndex;
                getDataSummary();
              });
            },
          );
  }
}
