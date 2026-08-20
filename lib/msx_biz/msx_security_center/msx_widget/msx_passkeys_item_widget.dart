import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXPasskeysItemWidgetModel {
  int? id;
  String? displayName;
  int? createdTime;
  int? lastUseTime;
  MSXAuthenticatorAttachment? authenticatorAttachment;

  MSXPasskeysItemWidgetModel({
    this.id,
    this.displayName,
    this.createdTime,
    this.lastUseTime,
    this.authenticatorAttachment,
  });

  MSXPasskeysItemWidgetModel.fromPasskeys(MSXPasskeysVO data) {
    id = data.id;
    displayName = data.displayName;
    createdTime = data.createdTime;
    lastUseTime = data.lastUseTime;
    authenticatorAttachment = data.authenticatorAttachment;
  }
}

class MSXPasskeysItemWidget extends StatelessWidget {
  const MSXPasskeysItemWidget(
      {super.key, required this.model, this.onEdit, this.onDelete});

  final MSXPasskeysItemWidgetModel model;

  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxSecurityPasskeysIco),
            width: 25,
            height: 25,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1),
                              child: Text(
                                model.displayName ??
                                    context.l10n().passkey_fido_title,
                                style: context
                                    .font16()
                                    .copyWith(fontWeight: FontWeight.w500),
                              ),
                            ),
                          ),
                          Visibility(
                            visible: model.authenticatorAttachment ==
                                MSXAuthenticatorAttachment.crossPlatform,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: context.cvColors().mainA10,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text(
                                  context.l10n().cross_device,
                                  style: context
                                      .h4()
                                      .copyWith(color: context.cvColors().main),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: onEdit,
                          child: Padding(
                            padding: const EdgeInsets.only(
                                top: 4, bottom: 4, right: 9),
                            child: SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxSecurityEdit),
                              width: 16,
                              height: 16,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: onDelete,
                          child: Padding(
                            padding: const EdgeInsets.only(
                                top: 4, bottom: 4, left: 9),
                            child: SvgPicture.asset(
                              context
                                  .asset(MsximageAsset.assetSvgMsxSecurityDelete),
                              width: 17,
                              height: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${context.l10n().finance_create_time}: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(model.createdTime ?? 0))}',
                  style: context.h4(),
                ),
                Visibility(
                  visible: model.lastUseTime != null,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${context.l10n().last_use_time}: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(model.lastUseTime ?? 0))}',
                      style: context.h4(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MSXPasskeysShimmerItemWidget extends StatelessWidget {
  const MSXPasskeysShimmerItemWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 25, height: 25).intoShimmer(context),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  alignment: Alignment.center,
                  height: 25,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n().passkey_fido_title,
                        style: context.h2(),
                      ).intoShimmer(context),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.l10n().finance_create_time,
                  style: context.h4(),
                ).intoShimmer(context),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    context.l10n().last_use_time,
                    style: context.h4(),
                  ).intoShimmer(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
