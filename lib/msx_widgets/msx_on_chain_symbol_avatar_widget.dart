import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

class MSXOnChainSymbolAvatarWidget extends StatelessWidget {
  MSXOnChainSymbolAvatarWidget({
    super.key,
    required this.name,
    required this.chainName,
    this.symbolImage,
    this.chainImage,
    this.width = 28,
    this.height = 28,
    this.chainWidth = 12,
    this.chainHeight = 12,
  });

  String name;
  String chainName;
  String? symbolImage;
  String? chainImage;
  double width;
  double height;
  double chainWidth;
  double chainHeight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Container(
            height: width,
            width: height,
            decoration: BoxDecoration(
              color: context.cvColors().bgDisable,
              borderRadius: BorderRadius.all(
                Radius.circular(width / 2),
              ),
            ),
            child: symbolImage != null
                ? ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: symbolImage!,
                      width: width,
                      height: height,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(
                        child: Text(
                          name.isNotEmpty ? name[0] : '',
                          style: context.font12().copyWith(
                              height: 1,
                              fontWeight: MSXFontWeightXT.regular,
                              color: context.cvColors().textThird),
                        ),
                      ),
                      errorWidget: (context, url, error) => Center(
                        child: Text(
                          name.isNotEmpty ? name[0] : '',
                          style: context.font12().copyWith(
                              height: 1,
                              fontWeight: MSXFontWeightXT.regular,
                              color: context.cvColors().textThird),
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: Text(
                      name.isNotEmpty ? name[0] : '',
                      style: context.font12().copyWith(
                          height: 1,
                          fontWeight: MSXFontWeightXT.regular,
                          color: context.cvColors().textThird),
                    ),
                  ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: ClipRRect(
              child: Container(
                width: chainWidth + 1,
                height: chainHeight + 1,
                decoration: BoxDecoration(
                  color: context.cvColors().bgDisable,
                  border:
                      Border.all(color: context.cvColors().bgFirst, width: 1),
                  borderRadius: BorderRadius.all(
                    Radius.circular(chainHeight),
                  ),
                ),
                child: chainImage != null
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: chainImage!,
                          width: chainWidth,
                          height: chainHeight,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Center(
                            child: Text(
                              chainName.isNotEmpty ? chainName[0] : '',
                              style: context.font9().copyWith(
                                  fontWeight: MSXFontWeightXT.regular,
                                  color: context.cvColors().textThird),
                            ),
                          ),
                          errorWidget: (context, url, error) => Center(
                            child: Text(
                              chainName.isNotEmpty ? chainName[0] : '',
                              style: context.font9().copyWith(
                                  fontWeight: MSXFontWeightXT.regular,
                                  color: context.cvColors().textThird),
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          chainName.isNotEmpty ? chainName[0] : '',
                          style: context.font9().copyWith(
                              fontWeight: MSXFontWeightXT.regular,
                              color: context.cvColors().textThird),
                        ),
                      ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
