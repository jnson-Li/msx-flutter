import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:wallet_core/plugin/wallet_core.ext.dart';
import 'package:wallet_core/plugin/wallet_core.g.dart';
import 'dart:typed_data';
import 'package:convert/convert.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  var content = "";

  @override
  void initState() {
    //EVM
    content = "";
    WalletCoreApi()
        .importWalletByPrivateKey("evm",
            "0x12d648285778b1cffb53cd96be8f601e9cdd05f9b76a90d3ccd67c8089fc6ea6")
        .then((wallet) {
      bool success = false;
      if (wallet.address == "0xeaB40e990d93bDCFEfFfC7Bda790eFCde2e81250" &&
          wallet.publicKey ==
              "0300589d942fe605752ac00224c5d471cf2d9fb111c631796768ad597f88d29634") {
        success = true;
      }
      content += "Test EVM 导入私钥 ${success.toString()} \n";
    });

    WalletCoreApi()
        .createWalletByAccount(
            "evm",
            "symbol unlock series found obey plunge attack stadium ensure feel one monkey",
            1)
        .then((wallet) {
      bool success = false;
      if (wallet.address == "0xeA1C2e0d3034F3a4211d2BCC8FfCd8cdE8617642" &&
          wallet.publicKey ==
              "02ccd811019354059ecaf7a63c9f694d27fa0711be0c3975184885ae044c6741cf" &&
          wallet.privateKey ==
              "19596fc4635d8a07311a4e17a146e4ffe3f5ce8def37a5dfb4249592abf42f2d") {
        success = true;
      }
      content += "Test EVM 导入助记词 ${success.toString()} \n";
    });

    WalletCoreApi()
        .ethSignTransaction(
            privateKey:
                "0x608dcb1742bb3fb7aec002074e3420e4fab7d00cced79ccdac53ed5b27138151",
            chainId: "1",
            toAddress: "0x6b175474e89094c44da98b954eedeac495271d0f",
            gasLimit: "78009",
            gasPrice: "42000000000",
            data: hexToBytes(
                "0xa9059cbb0000000000000000000000005322b34c88ed0691971bf52a7047448f0f4efc840000000000000000000000000000000000000000000000001bc16d674ec80000"),
            nonce: "0")
        .then((tx) {
      bool success = false;
      if (tx ==
          "f8aa808509c7652400830130b9946b175474e89094c44da98b954eedeac495271d0f80b844a9059cbb0000000000000000000000005322b34c88ed0691971bf52a7047448f0f4efc840000000000000000000000000000000000000000000000001bc16d674ec8000025a0724c62ad4fbf47346b02de06e603e013f26f26b56fdc0be7ba3d6273401d98cea0032131cae15da7ddcda66963e8bef51ca0d9962bfef0547d3f02597a4a58c931") {
        success = true;
      }
      content += "Test EVM 交易签名 ${success.toString()} \n";
    });

    WalletCoreApi()
        .ethSignTransactionWithHash(
            privateKey:
                "0x608dcb1742bb3fb7aec002074e3420e4fab7d00cced79ccdac53ed5b27138151",
            chainId: "1",
            toAddress: "0x6b175474e89094c44da98b954eedeac495271d0f",
            gasLimit: "78009",
            gasPrice: "42000000000",
            data: hexToBytes(
                "0xa9059cbb0000000000000000000000005322b34c88ed0691971bf52a7047448f0f4efc840000000000000000000000000000000000000000000000001bc16d674ec80000"),
            nonce: "0")
        .then((tx) {
      bool success = false;
      if (tx.encodedTx ==
              "f8aa808509c7652400830130b9946b175474e89094c44da98b954eedeac495271d0f80b844a9059cbb0000000000000000000000005322b34c88ed0691971bf52a7047448f0f4efc840000000000000000000000000000000000000000000000001bc16d674ec8000025a0724c62ad4fbf47346b02de06e603e013f26f26b56fdc0be7ba3d6273401d98cea0032131cae15da7ddcda66963e8bef51ca0d9962bfef0547d3f02597a4a58c931" &&
          tx.txHash ==
              "199a7829fc5149e49b452c2cab76d8fa5a9682fee6e4891b8acb697ac142513e") {
        success = true;
      }
      print("ethSignTransactionWithHash:${tx.txHash}");
      content += "Test EVM 交易签名Hash ${success.toString()} \n";
    });

    WalletCoreApi()
        .ethSignMessage(
            privateKey:
                "0x3b0a61f46fdae924007146eacb6db6642de7a5603ad843ec58e10331d89d4b84",
            messageType: "personalMessage",
            chainId: "1",
            message:
                "Only sign this request if you’ve initiated an action with Immutable X.\n\nFor internal use:\nbd717ba31dca6e0f3f136f7c4197babce5f09a9f25176044c0b3112b1b6017a3")
        .then((v) {
      bool success = false;
      if (v ==
          "32cd5a58f3419fc5db672e3d57f76199b853eda0856d491b38f557b629b0a0814ace689412bf354a1af81126d2749207dffae8ae8845160f33948a6b787e17ee01") {
        success = true;
      }
      content += "Test EVM Sign PersonalMessage ${success.toString()} \n";
    });

    WalletCoreApi()
        .ethSignMessage(
            privateKey:
                "0x03a9ca895dca1623c7dfd69693f7b4111f5d819d2e145536e0b03c136025a25d",
            messageType: "message",
            chainId: "1",
            message: "Foo")
        .then((v) {
      bool success = false;
      if (v ==
          "21a779d499957e7fd39392d49a079679009e60e492d9654a148829be43d2490736ec72bc4a5644047d979c3cf4ebe2c1c514044cf436b063cb89fc6676be71101b") {
        success = true;
      }
      content += "Test EVM Sign Message ${success.toString()} \n";
    });

    var msg = """
         {
                        "types": {
                            "EIP712Domain": [
                                {"name": "name", "type": "string"},
                                {"name": "version", "type": "string"},
                                {"name": "chainId", "type": "uint256"},
                                {"name": "verifyingContract", "type": "address"}
                            ],
                            "Person": [
                                {"name": "name", "type": "string"},
                                {"name": "wallet", "type": "address"}
                            ]
                        },
                        "primaryType": "Person",
                        "domain": {
                            "name": "Ether Person",
                            "version": "1",
                            "chainId": 0,
                            "verifyingContract": "0xCcCCccccCCCCcCCCCCCcCcCccCcCCCcCcccccccC"
                        },
                        "message": {
                            "name": "Cow",
                            "wallet": "CD2a3d9F938E13CD947Ec05AbC7FE734Df8DD826"
                        }
                    }
        """;
    WalletCoreApi()
        .ethSignMessage(
            privateKey:
                "0x03a9ca895dca1623c7dfd69693f7b4111f5d819d2e145536e0b03c136025a25d",
            messageType: "typedMessage",
            chainId: "1",
            message: msg)
        .then((v) {
      bool success = false;
      if (v ==
          "446434e4c34d6b7456e5f07a1b994b88bf85c057234c68d1e10c936b1c85706c4e19147c0ac3a983bc2d56ebfd7146f8b62bcea6114900fe8e7d7351f44bf3761c") {
        success = true;
      }
      content += "Test EVM Sign TypedMessage ${success.toString()} \n";
    });

    //SOL
    WalletCoreApi()
        .importWalletByMnemonic("solana",
            "symbol unlock series found obey plunge attack stadium ensure feel one monkey")
        .then((wallet) {
      bool success = false;
      if (wallet.address ==
              "2AszZwxRDPXQwxBtEXhha5X5Xn8wczpWiaoFx3tu2tXd" &&
          wallet.privateKey ==
              "2saprTxdjQnxcXZN4t5Kd4oevF7wPhPKuo5Xc4v8acQGqSFCoRWN46E8kEe6azUXLLbq3KkeBeDYmKayUDoXDijV") {
        success = true;
      }
      content += "Test Solana 导入助记词 ${success.toString()} \n";
    });

    WalletCoreApi()
        .createWalletByAccount(
            "solana",
            "symbol unlock series found obey plunge attack stadium ensure feel one monkey",
            1)
        .then((wallet) {
      bool success = false;
      if (wallet.address ==
              "2zyDazGGiHeuCNY95q1E9rZyfi7KMHNwPtr9FAb51UU2" &&
          wallet.privateKey ==
              "65fRmydoh9cKmbiJTQYe5Brc4eTZNREgYJgwCrxWQk6YsPSBZVFTYU7fjhMHmFzbCGL4kdre65Zb3peH2hUiB8Ae") {
        success = true;
      }
      content += "Test Solana 导入助记词子账户1 ${success.toString()} \n";
    });

    WalletCoreApi()
        .importWalletByPrivateKey("solana",
            "2saprTxdjQnxcXZN4t5Kd4oevF7wPhPKuo5Xc4v8acQGqSFCoRWN46E8kEe6azUXLLbq3KkeBeDYmKayUDoXDijV")
        .then((wallet) {
      bool success = false;
      if (wallet.address ==
              "2AszZwxRDPXQwxBtEXhha5X5Xn8wczpWiaoFx3tu2tXd" &&
          wallet.privateKey ==
              "2saprTxdjQnxcXZN4t5Kd4oevF7wPhPKuo5Xc4v8acQGqSFCoRWN46E8kEe6azUXLLbq3KkeBeDYmKayUDoXDijV") {
        success = true;
      }
      content += "Test Solana 导入私钥 ${success.toString()} \n";
    });

    WalletCoreApi()
        .solSignTransfer(
            privateKey: "A7psj2GW7ZMdY4E5hJq14KMeYg7HFjULSsWSrTXZLvYr",
            recipient: "EN2sCsJ1WDV8UFqsiTXHcUPUxQ4juE71eCknHYYMifkd",
            amount: "42",
            blockHash: "11111111111111111111111111111111")
        .then((encodedTx) {
      bool success = false;
      const expectedString =
          "AQPWaOi7dMdmQpXi8HyQQKwiqIftrg1igGQxGtZeT50ksn4wAnyH4DtDrkkuE0fqgx80LTp4LwNN9a440SrmoA8BAAEDZsL1CMnFVcrMn7JtiOiN1U4hC7WovOVof2DX51xM0H/GizyJTHgrBanCf8bGbrFNTn0x3pCGq30hKbywSTr6AgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAgIAAQwCAAAAKgAAAAAAAAA=";
      if (encodedTx == expectedString) {
        success = true;
      }
      content += "Test Solana 主币交易签名 ${success.toString()} \n";
    });

    WalletCoreApi()
        .solSignTransferToken(
      privateKey: "9YtuoD4sH4h88CVM8DSnkfoAaLY7YeGC2TarDJ8eyMS5",
      recipientMainAddress: '',
      senderTokenAddress: 'EDNd1ycsydWYwVmrYZvqYazFqwk1QjBgAUKFjBoz1jKP',
      recipientTokenAddress:
          '3WUX9wASxyScbA7brDipioKfXS1XEYkQ4vo3Kej9bKei',
      tokenMintAddress: 'SRMuApVNdxXokk5GT7XD5cUUgXMBCoAz2LHeuAoKWRt',
      amount: "4000",
      decimals: "6",
      blockHash: "CNaHfvqePgGYMvtYi9RuUdVxDYttr1zs4TWrTXYabxZi",
    )
        .then((encodedTx) {
      bool success = false;
      final expectedString =
          "AZI3XiDACV0qWktbWQDkyBSYdqvXSTQGRvVpiqKBFiFN093I65SiMYQtwMpb8+rXlxSvw41lfcBSX1tStJ2EXgMBAAIFlMOJD6jUvASrKmdtLK/qXNyJns2Vqcvlk+nfJYdZaFrEU1i/c7LFlnOdAq/B+c0dp7h1X5H8SnqGCggQwEeU4iVEVYuwXCaY+IhSp5JcXA7l6ocR3bP+EmIVAoPu6BFjBoMQhhqYMn0FUFdNhEGKpuEMM1Ldqn/X9YFSzO6yOIcG3fbh12Whk9nL4UbO63msHLSF7V9bN5E6jPWFfv8Aqaj3ZDLum/evEGPqLYt+Wj7sKloBzWeroRpZeMGkA7BlAQQEAQMCAAoMoA8AAAAAAAAG";
      if (encodedTx == expectedString) {
        success = true;
      }
      content += "Test Solana Token交易(对方有账户)签名 ${success.toString()} \n";
    });

    WalletCoreApi()
        .solSignTransferToken(
      privateKey: "66ApBuKpo2uSzpjGBraHq7HP8UZMUJzp3um8FdEjkC9c",
      recipientMainAddress: '71e8mDsh3PR6gN64zL1HjwuxyKpgRXrPDUJT7XXojsVd',
      senderTokenAddress: 'ANVCrmRw7Ww7rTFfMbrjApSPXEEcZpBa6YEiBdf98pAf',
      tokenMintAddress: 'SRMuApVNdxXokk5GT7XD5cUUgXMBCoAz2LHeuAoKWRt',
      amount: "2900",
      decimals: "6",
      blockHash: "DMmDdJP41M9mw8Z4586VSvxqGCrqPy5uciF6HsKUVDja",
    )
        .then((encodedTx) {
      bool success = false;
      final expectedString =
          "AZjDrLGQe3tlEajUqsulWkH72q5aK822m23h6AS19OrCVUWQlkSP0nhauo2eGGbbgut75Jwv2QtC3O9H/cG36w4BAAYJyyrwibVqVXc3vBcY4MvyMs9bAuFO4Kp8ZnUjP19vm1fExBaFLgwIWCf/XFuGnfsvJD0ckCFhd16I1nX9UjTNu4s6RSvP1NiWpkS1A3TVFpj9He7tLZxRHvNKmb0scVokWVAb4ibWPMP+CLg3SkgZqbEmHaW0yPoY8auOPB4vnjQGgxCGGpgyfQVQV02EQYqm4QwzUt2qf9f1gVLM7rI4hwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABt324ddloZPZy+FGzut5rBy0he1fWzeROoz1hX7/AKkGp9UXGSxcUSGMyUw9SvF/WNruCJuh/UTj29mKAAAAAIyXJY9OJInxuz0QKRSODYMLWhOZ2v8QhASOe9jb6fhZt53bPMTghRE89mYmBH5hjBtszKHB4174IoGTKeH2dyUCCAcAAQMEBQYHAAYEAgQBAAoMVAsAAAAAAAAG";
      if (encodedTx == expectedString) {
        success = true;
      }
      content += "Test Solana Token交易(对方没有账户)签名 ${success.toString()} \n";
    });

    WalletCoreApi()
        .solSignTx(
      privateKey: "A7psj2GW7ZMdY4E5hJq14KMeYg7HFjULSsWSrTXZLvYr",
      encodedTx:
          'AQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAEDZsL1CMnFVcrMn7JtiOiN1U4hC7WovOVof2DX51xM0H/GizyJTHgrBanCf8bGbrFNTn0x3pCGq30hKbywSTr6AgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAgIAAQwCAAAAKgAAAAAAAAA=',
    )
        .then((encodedTx) {
      bool success = false;
      final expectedString =
          "5T6uZBHnHFd8uWErDBTFRVkbKuhbcm94K5MJ2beTYDruzqv4FjS7EMKvC94ZfxNAiWUXZ6bZxS3WXUbhJwYNPWn";
      if (encodedTx == expectedString) {
        success = true;
      }
      content += "Test Solana Tx签名 ${success.toString()} \n";
    });

    WalletCoreApi()
        .solSignJson(
      privateKey: "A7psj2GW7ZMdY4E5hJq14KMeYg7HFjULSsWSrTXZLvYr",
      json:
          '{"recentBlockhash":"11111111111111111111111111111111","transferTransaction":{"recipient":"EN2sCsJ1WDV8UFqsiTXHcUPUxQ4juE71eCknHYYMifkd","value":"42"}}',
    )
        .then((encodedTx) {
      bool success = false;
      final expectedString =
          "3p2kzZ1DvquqC6LApPuxpTg5CCDVPqJFokGSnGhnBHrta4uq7S2EyehV1XNUVXp51D69GxGzQZUjikfDzbWBG2aFtG3gHT1QfLzyFKHM4HQtMQMNXqay1NAeiiYZjNhx9UvMX4uAQZ4Q6rx6m2AYfQ7aoMUrejq298q1wBFdtS9XVB5QTiStnzC7zs97FUEK2T4XapjF1519EyFBViTfHpGpnf5bfizDzsW9kYUtRDW1UC2LgHr7npgq5W9TBmHf9hSmRgM9XXucjXLqubNWE7HUMhbKjuBqkirRM";
      if (encodedTx == expectedString) {
        success = true;
      }
      content += "Test Solana Json签名 ${success.toString()} \n";
    });

    //TRX
    WalletCoreApi()
        .importWalletByMnemonic("tron",
            "symbol unlock series found obey plunge attack stadium ensure feel one monkey")
        .then((wallet) {
      bool success = false;
      if (wallet.address == "TBsDsaT9DNtbHQKRXwdVzTXTDM4Neu1gn7" &&
          wallet.publicKey ==
              "0364ab6dee276eaac0579c562e3ceb167b3aeed83ab8d4be731bab2a4192a8bc24" &&
          wallet.privateKey ==
              "d7a448705e21315e40562fec286048018eeff74c249ba7ea06bffa951c7e31e5") {
        success = true;
      }
      content += "Test Tron 导入助记词 ${success.toString()} \n";
      setState(() {});
    });

    WalletCoreApi()
        .createWalletByAccount(
            "tron",
            "symbol unlock series found obey plunge attack stadium ensure feel one monkey",
            1)
        .then((wallet) {
      bool success = false;
      if (wallet.address == "TJLoZzNkwHWhxuF56n9134iBDUWuSwqHz6" &&
          wallet.privateKey ==
              "89dd45afaeeec505c71b10e713deb3e71b0a8bd65fefeeff6f5968540054d3d0" &&
          wallet.publicKey ==
              "03acf1c87c8b1b433df53eca650f23edbc9e06eda62e82f318e84eba4a127d9005") {
        success = true;
      }
      content += "Test Tron 导入助记词子账户1 ${success.toString()} \n";
      setState(() {});
    });

    WalletCoreApi()
        .importWalletByPrivateKey("tron",
            "2d8f68944bdbfbc0769542fba8fc2d2a3de67393334471624364c7006da2aa54")
        .then((wallet) {
      bool success = false;
      if (wallet.address == "TJRyWwFs9wTFGZg3JbrVriFbNfCug5tDeC") {
        success = true;
      }
      content += "Test Tron 导入私钥 ${success.toString()} \n";
      setState(() {});
    });

    WalletCoreApi()
        .tronSignMessage(
            privateKey:
                "75065f100e38d3f3b4c5c4235834ba8216de62272a4f03532c44b31a5734360a",
            message:
                "A much longer message to test the signing and verification process")
        .then((v) {
      bool success = false;
      if (v ==
          "93aee5f753cf889e0749c74dd0c5996cce889883ae079e09ede462e16d65d06a4f43d1ed2745e9f3c1690695628269bd58f057a4a93953cc50e66b4a05bc0f451b") {
        success = true;
      }
      content += "Test Tron Sign Message ${success.toString()} \n";
      setState(() {});
    });

    WalletCoreApi()
        .tronSignTxId(
            privateKey:
                "2d8f68944bdbfbc0769542fba8fc2d2a3de67393334471624364c7006da2aa54",
            txId:
                "546a3d07164c624809cf4e564a083a7a7974bb3c4eff6bb3e278b0ca21083fcb")
        .then((v) {
      bool success = false;
      if (v ==
          "77f5eabde31e739d34a66914540f1756981dc7d782c9656f5e14e53b59a15371603a183aa12124adeee7991bf55acc8e488a6ca04fb393b1a8ac16610eeafdfc00") {
        success = true;
      }
      content += "Test Tron Sign TxId ${success.toString()} \n";
      setState(() {});
    });

    WalletCoreApi()
        .tronSignTransfer(
            privateKey:
                "2d8f68944bdbfbc0769542fba8fc2d2a3de67393334471624364c7006da2aa54",
            from: 'TJRyWwFs9wTFGZg3JbrVriFbNfCug5tDeC',
            to: 'THTR75o8xXAgCTQqpiot2AFRAjvW1tSbVV',
            amount: '2000000',
            timestamp: '1539295479000',
            expiration: '1539331479000',
            blockHeader: JTronBlockHeader(
                timestamp: "1539295479000",
                txTrieRoot:
                    '64288c2db0641316762a99dbb02ef7c90f968b60f9f2e410835980614332f86d',
                parentHash:
                    '00000000002f7b3af4f5f8b9e23a30c530f719f165b742e7358536b280eead2d',
                number: '3111739',
                witnessAddress:
                    '415863f6091b8e71766da808b1dd3159790f61de7d',
                version: '3'))
        .then((v) {
      bool success = false;
      if (v ==
          "ede769f6df28aefe6a846be169958c155e23e7e5c9621d2e8dce1719b4d952b63e8a8bf9f00e41204ac1bf69b1a663dacdf764367e48e4a5afcd6b055a747fb200") {
        success = true;
      }
      content += "Test Tron Sign Transfer ${success.toString()} \n";
      setState(() {});
    });

    WalletCoreApi()
        .tronSignTransferToken(
            privateKey:
                "2d8f68944bdbfbc0769542fba8fc2d2a3de67393334471624364c7006da2aa54",
            from: 'TJRyWwFs9wTFGZg3JbrVriFbNfCug5tDeC',
            to: 'TW1dU4L3eNm7Lw8WvieLKEHpXWAussRG9Z',
            amount: '1000',
            timestamp: '1539295479000',
            expiration: '1539331479000',
            blockHeader: JTronBlockHeader(
                timestamp: "1539295479000",
                txTrieRoot:
                    '64288c2db0641316762a99dbb02ef7c90f968b60f9f2e410835980614332f86d',
                parentHash:
                    '00000000002f7b3af4f5f8b9e23a30c530f719f165b742e7358536b280eead2d',
                number: '3111739',
                witnessAddress:
                    '415863f6091b8e71766da808b1dd3159790f61de7d',
                version: '3'),
            contract: 'THTR75o8xXAgCTQqpiot2AFRAjvW1tSbVV')
        .then((v) {
      bool success = false;
      if (v ==
          "bec790877b3a008640781e3948b070740b1f6023c29ecb3f7b5835433c13fc5835e5cad3bd44360ff2ddad5ed7dc9d7dee6878f90e86a40355b7697f5954b88c01") {
        success = true;
      }
      content += "Test Tron Sign TransferToken ${success.toString()} \n";
      setState(() {});
    });

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Plugin example app'),
        ),
        body: Column(
          children: [Text(content)],
        ),
      ),
    );
  }

  Uint8List hexToBytes(String hexStr) {
    final bytes = hex.decode(strip0x(hexStr));
    if (bytes is Uint8List) return bytes;

    return Uint8List.fromList(bytes);
  }

  String strip0x(String hex) {
    if (hex.startsWith('0x')) return hex.substring(2);
    return hex;
  }
}
