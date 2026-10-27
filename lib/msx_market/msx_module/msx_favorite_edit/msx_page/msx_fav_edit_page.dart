import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_quota/msx_widgets/msx_edit_optional_page.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 编辑页要打开的自选列表。RWA 单独标记，避免下标落到现货或链上。
class MSXFavEditTarget {
  const MSXFavEditTarget(this.bizType, {this.rwaMarket});

  final MSXBizType bizType;
  final MSXRwaOptionalMarket? rwaMarket;
}

/// 自选列表编辑入口 index：0 现货、1 合约、3 链上、4 RWA现货、5 RWA合约。
MSXFavEditTarget msxFavEditTargetFromIndex(int index) {
  switch (index) {
    case 1:
      return const MSXFavEditTarget(MSXBizType.futures);
    case 3:
      return const MSXFavEditTarget(MSXBizType.onChain);
    case MSXEditOptionalTabIndex.rwaSpot:
      return const MSXFavEditTarget(
        MSXBizType.spot,
        rwaMarket: MSXRwaOptionalMarket.spot,
      );
    case MSXEditOptionalTabIndex.rwaFutures:
      return const MSXFavEditTarget(
        MSXBizType.futures,
        rwaMarket: MSXRwaOptionalMarket.futures,
      );
    default:
      return const MSXFavEditTarget(MSXBizType.spot);
  }
}

///编辑自选的页面
class MSXFavEditPage extends StatefulWidget {
  const MSXFavEditPage({super.key, required this.initIndex});

  /// 初始索引
  final int initIndex;

  @override
  State<MSXFavEditPage> createState() => MSX_FavEditPageState();
}

class MSX_FavEditPageState extends State<MSXFavEditPage> {
  late final MSXFavEditTarget _target;

  @override
  void initState() {
    super.initState();
    _target = msxFavEditTargetFromIndex(widget.initIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Navbar：标题 + 右侧「完成」，按来源 tab 打开对应业务列表，不展示二级 Tab
      appBar: MSXJCAppBar(
        title: context.l10n().edit_optional,
        actions: [
          GestureDetector(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            child: Text(
              context.l10n().finish,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
        ],
      ),
      body: MSXFavEditList(
        bizType: _target.bizType,
        rwaMarket: _target.rwaMarket,
      ),
    );
  }
}
