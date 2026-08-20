import 'dart:convert';

import 'package:on_chain/ethereum/src/models/block_tag.dart';
import 'package:on_chain/ethereum/src/rpc/core/core.dart';
import 'package:on_chain/ethereum/src/rpc/core/methods.dart';

/// Returns the balance of the account of given address.
/// [ethereum.org](https://ethereum.org/en/developers/docs/apis/json-rpc/#eth_getbalance)
class EthereumRequestCustom extends EthereumRequest<dynamic, Object> {
  EthereumRequestCustom({required this.ethMethod, required this.params});

  /// eth_getBalance
  @override
  String get method => ethMethod;

  ///  address to check for balance.
  final String ethMethod;
  final List<dynamic> params;

  @override
  List<dynamic> toJson() {
    return params;
  }

  @override
  dynamic onResonse(dynamic result) {
    // if (result is String) {
    //   return result;
    // }
    return json.encode(result);
  }

  @override
  String toString() {
    return 'EthereumRequestCustom{${toJson()}}';
  }
}
