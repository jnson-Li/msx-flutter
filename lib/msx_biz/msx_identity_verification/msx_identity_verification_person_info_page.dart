import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';

/// 实名认证成功-个人信息
class MSXIdentityVerificationPersonInfoPage extends StatefulWidget {
  final MSXUserAuthInfoVo userAuthInfo;

  const MSXIdentityVerificationPersonInfoPage(
      {super.key, required this.userAuthInfo});

  @override
  State<MSXIdentityVerificationPersonInfoPage> createState() =>
      MSX_IdentityVerificationPersonInfoPageState();
}

class MSX_IdentityVerificationPersonInfoPageState
    extends State<MSXIdentityVerificationPersonInfoPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().identity_verification_person_info),
      body: Column(
        children: [
          _itemWidget(context.l10n().identity_verification_name, widget.userAuthInfo.realName ?? ''),
          _itemWidget(context.l10n().identity_verification_issuing_country, widget.userAuthInfo.countryName ?? ''),
          _itemWidget(context.l10n().primary_card_name, widget.userAuthInfo.cardType?.title(context) ?? ''),
          _itemWidget(context.l10n().primary_card_number, encryptionStr(widget.userAuthInfo.cardId ?? '')),
        ],
      ),
    );
  }

  Widget _itemWidget(String title, String content) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      height: 56,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(title, style: context.cvColors().textFirst.s16W400),
          Text(content, style: context.cvColors().textFirst.s14W400),
        ],
      ),
    );
  }

  /// 证件id加密规则
  // 长度大于10 展示前2+后2 中间多少位展示多少颗*
  // 长度小于等于10 大于3 展示前 展示前1+后1中间多少位展示多少颗*
  // 长度小于3等于3 根据多少位全部展示*
  String encryptionStr(String? str) {
    // 如果字符串为空，直接返回空字符串
    if (str == null || str.isEmpty) {
      return '';
    }

    final int length = str.length;

    if (length > 10) {
      // 长度大于10：展示前2+后2，中间多少位展示多少颗*
      final String prefix = str.substring(0, 2);
      final String suffix = str.substring(length - 2);
      final String stars = '*' * (length - 4);
      return '$prefix$stars$suffix';
    } else if (length > 3) {
      // 长度小于等于10且大于3：展示前1+后1，中间多少位展示多少颗*
      final String prefix = str.substring(0, 1);
      final String suffix = str.substring(length - 1);
      final String stars = '*' * (length - 2);
      return '$prefix$stars$suffix';
    } else {
      // 长度小于等于3：根据多少位全部展示*
      return '*' * length;
    }
  }
}
