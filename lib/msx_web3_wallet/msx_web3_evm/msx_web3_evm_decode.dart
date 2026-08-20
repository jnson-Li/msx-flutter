import 'dart:convert';
import 'dart:typed_data';

import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:web3dart/contracts.dart';
import 'package:web3dart/credentials.dart';

const String zeroAddress = "0x0000000000000000000000000000000000000000";
const String baseChainGasFeeAddress = "0x420000000000000000000000000000000000000F";

BigInt get maxUint256 {
  return BigInt.parse("0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF");
}

/// 获取合约的函数签名，改签名相当于就是methodId
String getFuncSignature(ContractFunction function) {
  return bytesToHex(function.selector);
}

/// 判断是否是授权函数
/// abi：   {"type":"function","name":"approve","inputs":[{"name":"_spender","type":"address"},{"name":"_value","type":"uint256"}],"output":[{"name":"","type":"bool"}],"constant":false,"payable":false,"stateMutability":"nonPayable"},
/// 函数签名：approve(address,uint256)
bool isApproveMethod(String hexData) {
  try {
    String methodId = strip0x(hexData).substring(0, 8);
    return methodId == "095ea7b3";
  } catch (e) {
    return false;
  }
}

extension MSXContractFunctionExt on ContractFunction {
  /// func 函数签名id
  String get methodId => getFuncSignature(this);

  String toAbiJson() {
    return jsonEncode({
      "methodId": methodId,
      "type": type.name,
      "name": name,
      "inputs": parameters.map((e) => {"name": e.name, "type": e.type.name}).toList(),
      "output": outputs.map((e) => {"name": e.name, "type": e.type.name}).toList(),
      "constant": isConstant,
      "payable": isPayable,
      "stateMutability": mutability.name,
    });
  }

  String toDartFunc() {
    return """
    /// ${toAbiJson()}
    String $name() {
      return "";
    }
    """;
  }
}

extension MSXContractEventExt on ContractEvent {
  String toAbiJson() {
    return jsonEncode({
      "type": "event",
      "name": name,
      "anonymous": anonymous,
      "inputs": components
          .map((e) => {"indexed": e.indexed, "name": e.parameter.name, "type": e.parameter.type.name})
          .toList(),
    });
  }
}

class MSXAbiDecoder {
  ContractAbi contractAbi;
  late DeployedContract contract;

  Map<String, ContractFunction> methodIdFunc = {};

  MSXAbiDecoder({required this.contractAbi, String address = zeroAddress}) {
    contract = DeployedContract(contractAbi, EthereumAddress.fromHex(zeroAddress));
    for (var func in contract.functions) {
      methodIdFunc[getFuncSignature(func)] = func;
    }
  }

  List<String> abiDetail() {
    List<String> items = [];
    for (var func in contract.functions) {
      items.add(func.toAbiJson());
    }
    for (var event in contract.events) {
      items.add(event.toAbiJson());
    }
    return items;
  }

  List<ContractFunction> get functions {
    return contract.functions;
  }

  MSXDecodedContractFunction? decodeByHex(String hexData) {
    String methodId = strip0x(hexData).substring(0, 8);
    ContractFunction? func = methodIdFunc[methodId];
    ByteBuffer byteBuffer = hexToBytes(hexData).buffer;
    return func?.let((self) {
      int parserPointer = 4;
      List<dynamic> values = [];
      for (var p in self.parameters) {
        DecodingResult<dynamic> result = p.type.decode(byteBuffer, parserPointer);
        values.add(result.data);
        parserPointer += result.bytesRead;
      }
      return MSXDecodedContractFunction(func, values);
    });
  }

  MSXDecodedContractFunction? decodeByByte(Uint8List byteData) {
    return decodeByHex(bytesToHex(byteData, include0x: true));
  }
}

//  Decode 合约调用
class MSXDecodedContractFunction {
  ContractFunction func;
  List<dynamic> values;

  MSXDecodedContractFunction(this.func, this.values);

  Uint8List reEncodeCall() {
    return func.encodeCall(values);
  }

  bool isApprove() {
    return func.methodId == "095ea7b3";
  }

  @override
  String toString() {
    return 'MSXDecodedContractFunction{\n\tfunc: ${func.toAbiJson()}, \n\tvalues: ${values.map((e) => {
          "type": e.runtimeType,
          "value": e
        }).toList()}\n}';
  }
}
