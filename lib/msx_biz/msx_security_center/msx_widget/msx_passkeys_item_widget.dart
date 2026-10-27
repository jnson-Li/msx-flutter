import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ///图标、标题
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SvgPicture.asset(
                              context.asset(
                                  MsximageAsset.assetSvgMsxSecurityPasskeysIco),
                              width: 24,
                              height: 24,
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1),
                              child: Text(
                                model.displayName ??
                                    context.l10n().passkey_fido_title,
                                style: context.cvColors().textFirst.s14W500,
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
                                  style: context.cvColors().textBrand.s14W500,
                                ),
                              ),
                            ),
                          ),
                  ],
                ),
                const SizedBox(height: 5),
                ///使用时间、创建时间
                Row(
                  children: [
                    const SizedBox(
                      width: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${context.l10n().passkey_added_at}: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(model.createdTime ?? 0))}',
                          style: context.cvColors().textSecond.s12W400,
                        ),
                        Visibility(
                          visible: model.lastUseTime != null,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '${context.l10n().last_use_time}: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(model.lastUseTime ?? 0))}',
                              style: context.cvColors().textSecond.s12W400,
                            ),
                          ),
                        ),
                      ],
                    ))
                  ],
                )
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              InkWell(
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4, right: 9),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxSecurityEdit,
                        noDark: true),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textThird,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              const SizedBox(
                width: 20,
              ),
              InkWell(
                onTap: onDelete,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4, left: 9),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxSecurityDelete,
                        noDark: true),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textThird,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ],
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
                  context.l10n().passkey_added_at,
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
