import 'package:msx/msx_common/msx_common_export.dart';

/// 简单的底部按钮组件
class MSXBottomBtnWidget extends StatelessWidget {
  const MSXBottomBtnWidget({
    super.key,
    required this.isEnable,
    required this.onTap,
    this.title = 'Confirm',
  });

  /// 是否可用
  final bool isEnable;

  /// 点击回调
  final VoidCallback onTap;

  /// 按钮标题
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.cvColors().bgFirst,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: InkWell(
              onTap: isEnable ? onTap : null,
              child: Container(
                width: double.infinity,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isEnable ? context.cvColors().textFirst : context.cvColors().textDisable,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: context.font16().copyWith(
                        color: context.cvColors().textInverseMain,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: MediaQuery.of(context).padding.bottom > 0 ? MediaQuery.of(context).padding.bottom : 32,
          ),
        ],
      ),
    );
  }
}
