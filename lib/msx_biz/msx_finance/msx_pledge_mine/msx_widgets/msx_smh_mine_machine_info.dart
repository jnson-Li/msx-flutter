
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';

class MSXJCSMHMineMachineInfoView extends ConsumerStatefulWidget {
  const MSXJCSMHMineMachineInfoView({
    super.key,
    required this.productsItem,
  });

  //
  final MSXJCFinancialProductsItem? productsItem;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSMHMineMachineInfoViewState();
  }
}

class MSX_JCSMHMineMachineInfoViewState extends ConsumerState<MSXJCSMHMineMachineInfoView> {

  //
  MSXJCFinanceProductType? get _productType {
    return MSXJCFinanceProductType.fromValue(widget.productsItem?.productType) ?? MSXJCFinanceProductType.HASH_RATE;
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    return _buildContextWidget();
  }

  void _initBuildData() {
    setState(() {
    });
  }

  Widget _buildContextWidget() {
    List<Widget> columnChildren = [
      rowTwoTitleWidget(
        context: context,
        leftTitle: context.l10n().mine_machine_info,
      ),
      //
      const SizedBox(height: 20,),
      //
      _machineInfoView(),
      //
      const SizedBox(height: 24,),
    ];
    return Column(
      children: columnChildren,
    );
  }

  Widget _machineInfoView() {
    List<Widget> columnChildren = [
      _machineImageView(),
      //
      const SizedBox(height: 20,),
    ];
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      columnChildren.add(
        // 矿机参考配置
        rowTwoTitleWidget(
          context: context,
          leftTitle: context.l10n().mine_machine_config,
        ),
      );
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      columnChildren.add(
        // 蚂蚁矿机 KAS Miner KS3
        rowTwoTitleWidget(
          context: context,
          leftTitle: context.l10n().kas_machine_config_title,
        ),
      );
    }
    columnChildren.add(
      //
      const SizedBox(height: 15,),
    );
    columnChildren.add(
      //
      _gridView(),
    );
    return Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1),
          border: Border.all(
              color: context.cvColors().bgInputBoxBg,
              width: 1
          )
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _gridView() {
    List<String> items = [];
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      items = [
        context.l10n().smh_machine_config_0, // "2U8盘服务器",
        context.l10n().smh_machine_config_1, // "16G ECC DDR4内存*4",
        context.l10n().smh_machine_config_2, // "460W*2 双电源",
        context.l10n().smh_machine_config_3, // "1TB江波龙SSD*1",
        context.l10n().smh_machine_config_4, // "华为1288V3主板",
        context.l10n().smh_machine_config_5, // "2308 SAS卡*1",
        context.l10n().smh_machine_config_6, // "E52680V4*2",
        context.l10n().smh_machine_config_7, // "6/8T SAS 3.5寸 HDD*8",
      ];
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      items = [
        context.l10n().kas_machine_config_0, // 算力：8.2T
        context.l10n().kas_machine_config_1, // 工作温度：0~40°C
        context.l10n().kas_machine_config_2, // 功耗：3500W
        context.l10n().kas_machine_config_3, // 链接方式：RJ45 Ethernet
        context.l10n().kas_machine_config_4, // 效能：372J/T
        context.l10n().kas_machine_config_5, // 尺寸：430*195.5*290(mm)
        context.l10n().kas_machine_config_6, // 电压输入：200~240V AC
        context.l10n().kas_machine_config_7, // 重量：15.2KG
      ];
    }

    // 计算有多少行
    int rowCount = (items.length / 2.0).ceil();
    const childAspectRatio = 143 / 18;
    final cellWidth = (kJCScreenUtil.screenWidth - 16 * 2 - 14 * 2)/2;
    final cellHeight = cellWidth / childAspectRatio;
    final height = cellHeight * rowCount + 10 * (rowCount - 1);

    List<Widget> getData() {
      List<Widget> childrens = [];
      for (int index = 0; index < items.length; index++) {
        childrens.add(
          _gridViewCell(title: items[index], cellWidth: cellWidth),
        );
      }
      return childrens;
    }

    return SizedBox(
      height: height,
      child: GridView.count(
        scrollDirection: Axis.vertical,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        padding: const EdgeInsets.all(0),
        // 水平子 Widget 之间的间距
        crossAxisSpacing: 0,
        // 垂直子 Widget 之间的间距
        mainAxisSpacing: 10,
        // 宽高比
        childAspectRatio: childAspectRatio,
        //
        children: getData(),
      ),
    );
  }

  Widget _gridViewCell({
    required String title,
    required double cellWidth
  }) {
    final textStyle = context.h5().copyWith(
      color: context.cvColors().textFirst,
      fontWeight: FontWeight.w500,
      height: 0.1,
    );
    return SizedBox(
      width: cellWidth,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 8,
            child: Text(
                "·",
                textAlign: TextAlign.center,
                style: textStyle,
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )
            ),
          ),
          const SizedBox(width: 4,),
          SizedBox(
            width: cellWidth - 14,
            child: Text(
              title,
              textAlign: TextAlign.left,
              style: textStyle,
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              ),
              overflow: TextOverflow.ellipsis, // 设置尾部省略
              maxLines: 1, // 设置最大显示行数
            ),
          ),
        ],
      ),
    );
  }

  Widget _machineImageView() {
    final height = ((kJCScreenUtil.screenWidth - 16 * 2 - 14 * 2) * 160) / 317;
    // bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    Image? imageWidget;
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      imageWidget = Image.asset(
          "assets/finance/smh_machine_big_img.png",
          width: 124,
          height: 139
      );
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      imageWidget = Image.asset(
          "assets/finance/kas_machine_big_img.png",
          width: 138,
          height: 138
      );
    }
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: context.cvColors().bgInputBoxBg,
        borderRadius: BorderRadius.circular(8),
      ),
      margin: const EdgeInsets.only(top: 8),
      alignment: Alignment.center,
      child: imageWidget,
    );
  }


}
