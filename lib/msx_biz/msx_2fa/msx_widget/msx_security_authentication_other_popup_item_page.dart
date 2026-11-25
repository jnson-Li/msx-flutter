import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';

class MSXSecurityAuthenticationOtherPopupItemPage extends StatelessWidget {
  final MSXFaItemModel? bean;
  final VoidCallback itemTap;

  const MSXSecurityAuthenticationOtherPopupItemPage(
      {super.key, required this.bean, required this.itemTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: () {
          //跳转详情页面
          itemTap.call();
        },
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            height: 51,
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond, // 容器背景色
              borderRadius: BorderRadius.circular(8), // 圆角半径
            ),
            child: Row(
              children: [
                const SizedBox(width: 15),
                SvgPicture.asset(
                  bean?.validateItemType?.asset(context) ?? '',
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcIn),
                  width: 27,
                  height: 27,
                ),
                const SizedBox(width: 10),
                Text(bean?.validateItemType?.title(context) ?? '',
                    style: context.font16()),
              ],
            ),
          ),
        ),
    );
  }
}
