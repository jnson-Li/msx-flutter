import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_welfare_center/msx_widget/msx_welfare_center_task_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWelfareCenterMyTaskPage extends StatefulWidget {
  const MSXWelfareCenterMyTaskPage({super.key});

  @override
  State<MSXWelfareCenterMyTaskPage> createState() =>
      MSX_WelfareCenterMyTaskPageState();
}

class MSX_WelfareCenterMyTaskPageState extends State<MSXWelfareCenterMyTaskPage> {
  late List _list = [];

  /// 等待加载数据
  bool _isWaitingLoad = true;

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  @override
  void initState() {
    super.initState();
    _getData();
  }

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(
      child: _isWaitingLoad
          ? _shimmerWidget()
          : Container(
              color: context.cvColors().bgFirst,
              child: SmartRefresher(
                enablePullDown: true,
                onRefresh: _onRefresh,
                controller: _refreshController,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: _list.isEmpty ? 5 : _list.length,
                  itemBuilder: _itemBuilder,
                ),
              ),
            ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_list.isEmpty) {
      // return MSXWelfareCenterTaskWidget();
      return const MSXEmptyDataWidget();
    }
    return MSXWelfareCenterTaskWidget(
      taskAction: () {},
    );
  }

  Widget _shimmerWidget() {
    return Container();
  }

  /// 数据请求
  void _getData() {
    Future.delayed(const Duration(seconds: 1), () {
      _refreshController.refreshCompleted();
      _refreshController.loadNoData();
      setState(() {
        _list = [];
        _isWaitingLoad = false;
      });
    });
  }

  /// 刷新
  void _onRefresh() {
    _getData();
  }
}

class MSXFilterWidget extends StatelessWidget {
  final String title;

  final VoidCallback? tapAction;

  const MSXFilterWidget({super.key, required this.title, this.tapAction});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              width: 1,
              color: context.cvColors().inputBackground,
              style: BorderStyle.solid),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        child: Row(
          children: [
            InkWell(
              onTap: tapAction,
              child: Row(
                children: [
                  Text(
                    title,
                    style: context.h4(),
                  ),
                  const SizedBox(width: 3),
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsArrowDown, noDark: true),
                    width: 8,
                    height: 4,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textDisable, BlendMode.srcATop),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
