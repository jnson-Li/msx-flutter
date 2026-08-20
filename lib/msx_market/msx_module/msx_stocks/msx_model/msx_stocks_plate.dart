
class MSXStocksPlate {
  final String id;
  final String plate;

  MSXStocksPlate({
    required this.id,
    required this.plate,
  });

  factory MSXStocksPlate.fromJson(Map<String, dynamic> json) {
    return MSXStocksPlate(
      id: json['id'] as String,
      plate: json['plate'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'plate': plate,
    };
  }
}