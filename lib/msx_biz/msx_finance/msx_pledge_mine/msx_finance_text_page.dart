import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_smh_hash_rate_page.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_color_utils.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';

class MSXJCFinanceTextPage extends StatefulWidget {
  const MSXJCFinanceTextPage({super.key});

  @override
  State<MSXJCFinanceTextPage> createState() => MSX_JCFinanceTextPageState();
}

class MSX_JCFinanceTextPageState extends State<MSXJCFinanceTextPage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: const MSXJCAppBar(
          title: "快捷测试入口",
        ),
        body: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.only(left: 20, right: 20, top: 20),
          color: context.cvColors().bgFirst,
          child: Column(
            children: [
              _oneButtonWidget(
                  title: "还款",
                  onTap: (){
                    // Navigator.push(
                    //   context,
                    //   MaterialPageRoute(
                    //       builder: (context) => const CVStakingLendingRepaymentPage()
                    //   ),
                    // );
                  }
              ),
              _oneButtonWidget(
                  title: "调整质押率",
                  onTap: (){
                    // Navigator.push(
                    //   context,
                    //   MaterialPageRoute(
                    //       builder: (context) =>
                    //       const CVStakingLendingAdjustRatePage()),
                    // );
                  }
              ),
              _oneButtonWidget(
                  title: "KAS 算力挖矿",
                  onTap: (){
                    Navigator.push(
                      context,
                      MSXPerformancePageRoute(builder: (context) => const MSXJCFinanceSmhRateCyclicalPage(
                        productId: "998",
                      )),
                    );
                  }
              ),
              _oneButtonWidget(
                  title: "推荐的理财列表界面",
                  onTap: (){
                    final path = MSXFinanceRouters.financeRecommendList(currencyId: 11);
                    context.push(path);
                  }
              ),
              _oneButtonWidget(
                  title: "成功弹窗",
                  onTap: (){
                    XCMToast.success("订单修改成功", subtitle: "BTCUSDT订单的数量已从0.900修改至0.810。");
                  }
              ),
              _oneButtonWidget(
                  title: "警告弹窗",
                  onTap: (){
                    XCMToast.warning("警告弹窗");
                  }
              ),
              _oneButtonWidget(
                  title: "文本消息",
                  onTap: (){
                    XCMToast.message("文本消息", subtitle: "BTCUSDT订单的数量已从0.900修改至0.810。");
                  }
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _oneButtonWidget({
    required String title,
    GestureTapCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: MSXJCColorUtils.randomColor(),
        height: 40,
        width: kJCScreenUtil.screenWidth - 40,
        alignment: Alignment.center,
        margin: const EdgeInsets.only(bottom: 20),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: context.h3().copyWith(
            color: context.cvColors().white,
          ),
        ),
      ),
    );
  }
}
