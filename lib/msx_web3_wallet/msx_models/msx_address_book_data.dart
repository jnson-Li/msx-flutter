import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';


class MSXAddressBook {
  final ChainInfo chainInfo;
  final String name;
  final String address;

  MSXAddressBook({
    required this.chainInfo,
    required this.name,
    required this.address,
  });

  Map<String, dynamic> toJson() => {
    'chainInfo': chainInfo.toJson(),
    'name': name,
    'address': address,
  };

  factory MSXAddressBook.fromJson(Map<String, dynamic> json) => MSXAddressBook(
    chainInfo: ChainInfo.fromJson(json['chainInfo']),
    name: json['name'],
    address: json['address'],
  );

  // 可选：添加相等性比较
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is MSXAddressBook &&
              runtimeType == other.runtimeType &&
              address == other.address;

  @override
  int get hashCode => address.hashCode;
}