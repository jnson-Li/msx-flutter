import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_main_v2_page.dart';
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

  /// 证件id加密规则（复用前3后4脱敏规则）
  String encryptionStr(String? str) =>
      (str == null || str.isEmpty) ? '' : maskKycCardId(str);
}
