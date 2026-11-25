import 'package:json_annotation/json_annotation.dart';
part 'msx_user_symbol_limit_model.g.dart';

///根据用户ip 获取的 城市code
@JsonSerializable()
class UserSymbolLimitModel{
  final int? symbolId;//这个不用
  final String? allowedDisallowed;//黑白名单
  final String? countryIds;//city code 逗号隔开的字符串，要自己做成集合
  final int? visibleStatus;//是否可见 0否 1是
  final String? symbol;//token


  UserSymbolLimitModel(
      this.symbolId,
      this.allowedDisallowed,
      this.countryIds,
      this.visibleStatus,
      this.symbol,
      );

  factory UserSymbolLimitModel.fromJson(Map<String, dynamic> json) => _$UserSymbolLimitModelFromJson(
    json,
  );

  Map<String, dynamic> toJson() => _$UserSymbolLimitModelToJson(this);
}