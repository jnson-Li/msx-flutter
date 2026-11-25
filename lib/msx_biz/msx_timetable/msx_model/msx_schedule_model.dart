class MSXScheduleModel {
  int? id;
  String? name;
  DateTime? time;
  String? url;
  String? typeName;
  String? context;

  MSXScheduleModel({
    this.id,
    this.name,
    this.time,
    this.url,
    this.typeName,
    this.context,
  });

  MSXScheduleModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    time = DateTime.fromMillisecondsSinceEpoch(
      json['timeMs'],
    );
    url = json['url'];
    typeName = json['typeName'];
    context = json['context'];
  }
}
