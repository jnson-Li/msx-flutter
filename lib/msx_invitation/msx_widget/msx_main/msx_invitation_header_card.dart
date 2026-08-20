import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_theme/msx_Colors.dart';

/// 邀请页面头部卡片组件
class MSXInvitationHeaderCard extends StatelessWidget {
  final String title;
  final Widget description;
  final String buttonText;
  final VoidCallback onButtonTap;
  final String imageAsset;
  final double imageWidth;
  final double imageHeight;
  final bool isLogin;
  final bool isPartner;

  const MSXInvitationHeaderCard({
    super.key,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onButtonTap,
    required this.imageAsset,
    this.imageWidth = 240,
    this.imageHeight = 240,
    this.isLogin = false,
    this.isPartner = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column(
        children: [
          Center(
            child: Image.asset(imageAsset,
              width: imageWidth,
              height: imageHeight,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_28),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              style: context.cvColors().textFirst.s28W600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_28),
          child: Align(
            alignment: Alignment.centerLeft,
            child: description,
          )
        ),
        const SizedBox(height: 24),
        // 当 isPartner 为 true 时不显示规则按钮
        if (!isPartner)
          Center(
            child: InkWell(
              onTap: onButtonTap,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: MSXColors.light().bgInput,
                ),
                child: AutoSizeText(
                  buttonText,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: MSXUIConstants.fontWeight500,
                    color: MSXColors.light().textFirst,
                  ),
                ),
              ).intoSizedBox(width: 140, height: 40),
            ),
          ),
        const SizedBox(height: 40),
        ],
      ),
    );
  }
}
