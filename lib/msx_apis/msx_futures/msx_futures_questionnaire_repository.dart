
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXFuturesQuestionnaireTagModel {
  final String code;
  final String desc;
  MSXFuturesQuestionnaireTagModel({
    required this.code,
    required this.desc,
  });

  factory MSXFuturesQuestionnaireTagModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesQuestionnaireTagModel(
      code: map['code'] ?? '',
      desc: map['desc'] ?? '',
    );
  }
}

class MSXFuturesQuestionnaireRepository {
  /// api 路径
  String get _userPath => '/ex/future-u/user/user';
  // 提交反馈状态
  String get _feedbackStatus => '$_userPath/satisfaction-feedback';
  // 反馈功能标签列表
  String get _feedbackList => '$_userPath/satisfaction-feedback/feedbacks';
  // 提交反馈
  String get _feedback => '$_userPath/satisfaction-feedback';

  /// 用户中心的上传文件
  String get _uploadFileUserCenter => '/ex/user/file/upload';

  Future feedbackStatus() async {
    final result = await MSXRequest().get(
      path: _feedbackStatus,
    );
    if (result is bool) {
      return result;
    }
    return null;
  }

  Future<List<MSXFuturesQuestionnaireTagModel>> feedbackList() async {
    final result = await MSXRequest().get(
      path: _feedbackList,
    );
    try {
      final list = (result as List).map((e) => MSXFuturesQuestionnaireTagModel.fromMap(e)).toList();
      return list;
    } catch (e) {
      return [];
    }
  }

    ///用户中心的上传文件
  Future<String?> uploadImage(XFile image) async {
    FormData formData =
        FormData.fromMap({"file": await MultipartFile.fromFile(image.path)});
    try {
      final response = await MSXRequest().post(path: _uploadFileUserCenter, formData: formData);
      return response[0] as String?;
    } catch (e) {
      return null;
    }
  }

  // 入参：@ApiModelProperty("满意度code")
  // @NotNull(message = "invalid_params")
  // private Integer satisfaction;
  // @ApiModelProperty("反馈功能标签code(多个逗号分隔)")
  // private String labels;
  // @ApiModelProperty("上传图片url(多个逗号分隔)")
  // private String imageUrls;
  // @ApiModelProperty("备注")
  // private String remark;
  Future feedback({
    required int satisfaction,
    required String labels,
    required String remark,
    required String imageUrls,
  }) async {
    var params = {
      "satisfaction": satisfaction,
      "labels": labels,
      "remark": remark,
      "imageUrls": imageUrls,
    };
    final result = await MSXRequest().post(
      path: _feedback,
      data: params,
    );
    if (result is bool) {
      return result;
    }
    return null;
  }
}
