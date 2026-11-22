import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';

///仅仅展示图片dialog
Future<String?> showImgDialog(
    {required BuildContext context, String? filePath, bool isNetPath = false}) {
  return showDialog(
    barrierColor: Colors.black.withOpacity(0.8),
    context: context,
    builder: (context) {
      return Center(
        child: MSXShowImgWidget(filePath: filePath, isNetPath: isNetPath),
      );
    },
  );
}

class MSXShowImgWidget extends StatelessWidget {
  const MSXShowImgWidget({super.key, this.filePath, required this.isNetPath});

  final String? filePath;

  final bool isNetPath;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: (value) {
        context.popHybrid();
      },
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 16, top: 20),
            child: InkWell(
              onTap: () {
                context.popHybrid();
              },
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsColoseIcon,
                    noDark: true),
                width: MSXUIConstants.px_24,
                height: MSXUIConstants.px_24,
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcIn),
              ),
            ),
          ),
          Expanded(
              child: isNetPath
                  ? filePath != null
                      ? Image.network(
                          filePath!,
                        )
                      : Container()
                  : filePath != null
                      ? Image.file(File(filePath!))
                      : Container()),
        ],
      ),
    );
  }
}
