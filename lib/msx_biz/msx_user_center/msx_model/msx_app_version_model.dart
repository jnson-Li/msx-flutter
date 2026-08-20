class MSXAppVersionModel {
  String? url;
  String? description;
  int? build;
  String? version;

  ///提示类型0-强制升级,1-提醒下载,2-无任何提示
  int? alertType;

  MSXAppVersionModel({this.url, this.description, this.build, this.version, this.alertType});

  MSXAppVersionModel.fromMap(Map<String, dynamic> data) {
    url = data['url'];
    description = data['description'];
    build = data['build'];
    version = data['version'];
    alertType = data['alertType'];
  }
}
