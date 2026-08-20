import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWeb3Avatar extends StatelessWidget {
  final Map<String, String> _imgMap = {
    '0': MsximageAsset.assetPngMsxWeb3PicAvatarA,
    '1': MsximageAsset.assetPngMsxWeb3PicAvatarB,
    '2': MsximageAsset.assetPngMsxWeb3PicAvatarC,
    '3': MsximageAsset.assetPngMsxWeb3PicAvatarD,
    '4': MsximageAsset.assetPngMsxWeb3PicAvatarE,
    '5': MsximageAsset.assetPngMsxWeb3PicAvatarF,
    '6': MsximageAsset.assetPngMsxWeb3PicAvatarG,
    '7': MsximageAsset.assetPngMsxWeb3PicAvatarH,
    '8': MsximageAsset.assetPngMsxWeb3PicAvatarI,
    '9': MsximageAsset.assetPngMsxWeb3PicAvatarJ,
    'a': MsximageAsset.assetPngMsxWeb3PicAvatarK,
    'b': MsximageAsset.assetPngMsxWeb3PicAvatarL,
    'c': MsximageAsset.assetPngMsxWeb3PicAvatarM,
    'd': MsximageAsset.assetPngMsxWeb3PicAvatarN,
    'e': MsximageAsset.assetPngMsxWeb3PicAvatarO,
    'f': MsximageAsset.assetPngMsxWeb3PicAvatarP,
  };

  final String address;
  final double width;
  final double height;

  MSXWeb3Avatar({super.key, required this.address, this.width = 32, this.height = 32});

  @override
  Widget build(BuildContext context) {
    String img = _getCharacterAtPosition(address, 1);
    return Container(
      width: width,
      height: height,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(width / 2.0),
            child: Image.asset(_imgMap[img]!, width: width, height: height),
          )
        ],
      ),
    );
  }

  String _getCharacterAtPosition(String string, int position) {
    if (position < 1 || string.length < position) {
      return '0';
    }

    String character = string[string.length - position];

    if (_isValidCharacter(character)) {
      return character.toLowerCase();
    } else {
      return '0';
    }
  }

  bool _isValidCharacter(String char) {
    return RegExp(r'[0-9a-fA-F]').hasMatch(char);
  }
}
