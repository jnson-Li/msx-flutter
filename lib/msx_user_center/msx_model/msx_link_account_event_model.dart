
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';

/// 关联账号发送事件
class MSXLinkAccountEventModel {
  /// 事件类型
  MSXFaBizType? faBizType;

  /// 事件id
  String? faResultId;

  MSXLinkAccountEventModel({
    this.faBizType,
    this.faResultId,
  });

}
