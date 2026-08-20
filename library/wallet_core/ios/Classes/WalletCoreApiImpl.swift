import Flutter
import UIKit
import WalletCore
import BigInt

func decimalToHexUInt256(_ decimalStr: String) -> String? {
    // 解析十进制字符串为 BigInt
    guard let bigInt = BigInt(decimalStr), bigInt >= 0 else {
        return nil
    }
    
    // 验证范围: UInt256 (0 <= value <= 2^256 - 1)
    let maxUInt256 = (BigInt(1) << 256) - 1
    guard bigInt <= maxUInt256 else {
        return nil
    }
    
    // 将 BigInt 转换为 32 字节（大端序）的字节数组
    var bytes = [UInt8](repeating: 0, count: 32)
    var remaining = bigInt.magnitude
    for i in 0..<32 {
        let index = 32 - 1 - i  // 大端序填充：从高位到低位
        bytes[index] = UInt8(truncatingIfNeeded: remaining & 0xFF)
        remaining >>= 8
        if remaining == 0 { break }  // 剩余位已处理完毕
    }
    
    // 如果 remaining 仍大于 0，说明数值超过 UInt256 范围
    guard remaining == 0 else {
        return nil
    }
    
    // 转换为十六进制字符串
    let hexString = bytes.map { String(format: "%02hhx", $0) }.joined()
    
    // 分割为每两位一组，并移除前导的 "00" 组
    var groups: [String] = []
    for i in stride(from: 0, to: hexString.count, by: 2) {
        let start = hexString.index(hexString.startIndex, offsetBy: i)
        let end = hexString.index(start, offsetBy: 2)
        let group = String(hexString[start..<end])
        groups.append(group)
    }
    let trimmedGroups = groups.drop { $0 == "00" }
    
    // 处理结果
    let finalGroups = trimmedGroups.isEmpty ? ["00"] : Array(trimmedGroups)
    return finalGroups.joined()
}

extension String {
    var toHexValue: String {
        if let hexString = decimalToHexUInt256(self) {
            return hexString
        } else {
            fatalError("无法转换为整数")
        }
    }
}

class WalletCoreApiImplementation : WalletCoreApi {

    let messageApi: WalletCoreFlutterApiImplementation
    
    init(messageApi: WalletCoreFlutterApiImplementation) {
        self.messageApi = messageApi
    }
    
    func abc() throws {
       
    }
    
    func tronSignTransfer(privateKey: String, from: String, to: String, amount: String, timestamp: String, expiration: String, blockHeader: JTronBlockHeader) throws -> String {
        guard let privateKeydata = Data(hexString: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        let contract = TronTransferContract.with {
            $0.ownerAddress = from
            $0.toAddress = to
            $0.amount = Int64(amount)!
        }
        
        let input = TronSigningInput.with {
            $0.transaction = TronTransaction.with {
                $0.contractOneof = .transfer(contract)
                $0.timestamp = Int64(timestamp)!
                $0.blockHeader = TronBlockHeader.with {
                    $0.timestamp = Int64(blockHeader.timestamp)!
                    $0.number = Int64(blockHeader.number)!
                    $0.version = Int32(blockHeader.version)!
                    $0.txTrieRoot = Data(hexString: blockHeader.txTrieRoot)!
                    $0.parentHash = Data(hexString: blockHeader.parentHash)!
                    $0.witnessAddress = Data(hexString: blockHeader.witnessAddress)!
                }
                $0.expiration = Int64(expiration)!
            }
            $0.privateKey = privateKeydata
        }
        
        let output: TronSigningOutput = AnySigner.sign(input: input, coin: .tron)
        return output.signature.hexString;
    }
    
    func tronSignTransferToken(privateKey: String, from: String, to: String, contract: String, amount: String, timestamp: String, expiration: String, blockHeader: JTronBlockHeader) throws -> String {
        guard let privateKeydata = Data(hexString: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        let contract = TronTransferTRC20Contract.with {
            $0.ownerAddress = from
            $0.toAddress = to
            $0.amount = Data(hexString: amount.toHexValue)!
            $0.contractAddress = contract
        }
        
        let input = TronSigningInput.with {
            $0.transaction = TronTransaction.with {
                $0.contractOneof = .transferTrc20Contract(contract)
                $0.timestamp = Int64(timestamp)!
                $0.blockHeader = TronBlockHeader.with {
                    $0.timestamp = Int64(blockHeader.timestamp)!
                    $0.number = Int64(blockHeader.number)!
                    $0.version = Int32(blockHeader.version)!
                    $0.txTrieRoot = Data(hexString: blockHeader.txTrieRoot)!
                    $0.parentHash = Data(hexString: blockHeader.parentHash)!
                    $0.witnessAddress = Data(hexString: blockHeader.witnessAddress)!
                }
                $0.expiration = Int64(expiration)!
            }
            $0.privateKey = privateKeydata
        }
        
        let output: TronSigningOutput = AnySigner.sign(input: input, coin: .tron)
        return output.signature.hexString;
    }
    
    func tronSignMessage(privateKey: String, message: String) throws -> String {
        guard let privateKeydata = Data(hexString: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        guard let key = PrivateKey(data: privateKeydata) else {
            throw KeyStore.Error.invalidKey
        }
        let signature = TronMessageSigner.signMessage(privateKey: key, message: message)
        return signature
    }
    
    func tronSignTxId(privateKey: String, txId: String) throws -> String {
        guard let privateKeydata = Data(hexString: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        
        let input = TronSigningInput.with {
            $0.privateKey = privateKeydata
            $0.txID = txId
        }
        
        let output: TronSigningOutput = AnySigner.sign(input: input, coin: .tron)
        return output.signature.hexString;
    }
    
    func solSignMessage(privateKey: String, message: String) throws -> String {
        guard let data = Base58.decodeNoCheck(string: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        
        let input = SolanaMessageSigningInput.with {
            $0.privateKey = data.prefix(32)
            $0.message = message
        }
        
        let outputData = MessageSigner.sign(coin: .solana, input: try input.serializedData())
        let output = try SolanaMessageSigningOutput(serializedBytes: outputData!)
    
        return output.signature;
    }
    
    func solSignTransfer(privateKey: String, recipient: String, amount: String, blockHash: String, priorityFeeLimit: String?, priorityFeePrice: String?) throws -> String {
        guard let data = Base58.decodeNoCheck(string: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        let input = SolanaSigningInput.with {
            $0.privateKey = data.prefix(32)
            $0.transferTransaction = SolanaTransfer.with {
                $0.recipient = recipient
                $0.value = UInt64(amount) ?? 0
            }
            $0.recentBlockhash = blockHash
            if (priorityFeeLimit != nil) {
                $0.priorityFeeLimit = SolanaPriorityFeeLimit.with {
                    $0.limit = UInt32(priorityFeeLimit!) ?? 200000
                }
            }
            if (priorityFeePrice != nil) {
                $0.priorityFeePrice = SolanaPriorityFeePrice.with {
                    $0.price = UInt64(priorityFeePrice!) ?? 0
                }
            }
            $0.txEncoding = .base64
        }
        
        let output: SolanaSigningOutput = AnySigner.sign(input: input, coin: .solana)
        return output.encoded
    }
    
    func solSignTransferToken(privateKey: String, recipientMainAddress: String, tokenMintAddress: String, senderTokenAddress: String, amount: String, decimals: String, blockHash: String, recipientTokenAddress: String?, priorityFeeLimit: String?, priorityFeePrice: String?) throws -> String {
        guard let data = Base58.decodeNoCheck(string: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        let input = SolanaSigningInput.with {
            $0.privateKey = data.prefix(32)
            //没有recipientTokenAddress 需要生成一个
            if (recipientTokenAddress == nil || recipientTokenAddress?.isEmpty == true) {
                let mainAddress = SolanaAddress(string: recipientMainAddress)!
                let defaultAddress = mainAddress.defaultTokenAddress(tokenMintAddress: tokenMintAddress)
                $0.createAndTransferTokenTransaction = SolanaCreateAndTransferToken.with {
                    $0.recipientTokenAddress = defaultAddress!
                    $0.senderTokenAddress = senderTokenAddress
                    $0.tokenMintAddress = tokenMintAddress
                    $0.recipientMainAddress = recipientMainAddress
                    $0.amount = UInt64(amount) ?? 0
                    $0.decimals = UInt32(decimals) ?? 0
                }
            } else {
                $0.tokenTransferTransaction = SolanaTokenTransfer.with {
                    $0.recipientTokenAddress = recipientTokenAddress!
                    $0.senderTokenAddress = senderTokenAddress
                    $0.tokenMintAddress = tokenMintAddress
                    $0.amount = UInt64(amount) ?? 0
                    $0.decimals = UInt32(decimals) ?? 0
                }
            }

            $0.recentBlockhash = blockHash
            if (priorityFeeLimit != nil) {
                $0.priorityFeeLimit = SolanaPriorityFeeLimit.with {
                    $0.limit = UInt32(priorityFeeLimit!) ?? 200000
                }
            }
            if (priorityFeePrice != nil) {
                $0.priorityFeePrice = SolanaPriorityFeePrice.with {
                    $0.price = UInt64(priorityFeePrice!) ?? 0
                }
            }
            $0.txEncoding = .base64
        }
        let output: SolanaSigningOutput = AnySigner.sign(input: input, coin: .solana)
        return output.encoded
    }
    
    func solSignTx(privateKey: String, encodedTx: String) throws -> String {
        guard let data = Base58.decodeNoCheck(string: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        let payload = """
        {
            "transaction": "\(encodedTx)"
        }
        """
        
        let inputa = WalletConnectParseRequestInput.with {
            $0.method = .solanaSignTransaction
            $0.payload = payload
        }
        
        let parsingOutputBytes = WalletConnectRequest.parse(coin: .solana, input: try inputa.serializedData())
        
        let parsingOutput = try WalletConnectParseRequestOutput(serializedBytes: parsingOutputBytes)
        
        var signingInput = parsingOutput.solana
        
        signingInput.privateKey = data.prefix(32)
        signingInput.txEncoding = .base64
        
        let output: SolanaSigningOutput = AnySigner.sign(input: signingInput, coin: .solana)
        
        return output.signatures.first?.signature ?? "";
    }
    
    func solSignJson(privateKey: String, json: String) throws -> String {
        guard let data = Base58.decodeNoCheck(string: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        let result = AnySigner.signJSON(json, key: data.prefix(32), coin: .solana)
        return result
    }
    
    func ethSignTransaction(privateKey: String, chainId: String, toAddress: String, gasLimit: String, nonce: String, gasPrice: String?, maxPriorityFeePerGas: String?, maxFeePerGas: String?, value: String?, data: FlutterStandardTypedData?) throws -> String {
        guard let privateKeydata = Data(hexString: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        let input = EthereumSigningInput.with {
            $0.chainID = Data(hexString: chainId.toHexValue)!
            if (gasPrice?.isEmpty == false) {
                $0.gasPrice = Data(hexString: gasPrice!.toHexValue)!
            }
            if (maxPriorityFeePerGas?.isEmpty == false && maxFeePerGas?.isEmpty == false) {
                $0.maxInclusionFeePerGas = Data(hexString: maxPriorityFeePerGas!.toHexValue)!
                $0.maxFeePerGas = Data(hexString: maxFeePerGas!.toHexValue)!
            }
            $0.gasLimit = Data(hexString: gasLimit.toHexValue)! // decimal 21000
            $0.toAddress = toAddress
            $0.nonce = Data(hexString: nonce.toHexValue)!
            $0.transaction = EthereumTransaction.with {
                $0.contractGeneric = EthereumTransaction.ContractGeneric.with {
                    if (value?.isEmpty == false) {
                        $0.amount = Data(hexString: value!.toHexValue)!
                    }
                    if (data?.data.isEmpty == false) {
                        $0.data = data!.data
                    }
                }
            }
            $0.privateKey = privateKeydata
        }
        let output: EthereumSigningOutput = AnySigner.sign(input: input, coin: .ethereum)
        return output.encoded.hexString
    }
    
    func ethSignMessage(privateKey: String, messageType: String, chainId: String, message: String) throws -> String {
        guard let data = Data(hexString: privateKey) else {
            throw KeyStore.Error.invalidKey
        }
        guard let key = PrivateKey(data: data) else {
            throw KeyStore.Error.invalidKey
        }
        switch messageType {
        case "message":
            return EthereumMessageSigner.signMessage(privateKey: key,
                                                     message: message
            )
        case "personalMessage":
            return EthereumMessageSigner.signMessageImmutableX(
                privateKey: key,
                message: message
            )
        case "typedMessage":
            return EthereumMessageSigner.signTypedMessage(
                privateKey: key,
                messageJson: message
            )
        default:
            throw WalletCoreError.invalidMessageType
        }
    }
    
    func createWallet(chainType: String) throws -> Wallet {
        let wallet = HDWallet(strength: 128, passphrase: "")
        let mnemonic = wallet?.mnemonic
        if chainType == "evm" {
            let address = wallet?.getAddressForCoin(coin: .ethereum) ?? ""
            let prikey = wallet?.getKeyForCoin(coin: .ethereum)
            let prikeyStr = prikey?.data.hexString ?? ""
            let pubKeyStr = prikey?.getPublicKeySecp256k1(compressed: true).data.hexString ?? ""
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "create",account: 0)
        } else if chainType == "solana" {
            guard let prikey = wallet?.getKey(coin: .solana, derivationPath: String(format: "m/44'/501'/0'/0'")) else {
                throw KeyStore.Error.invalidKey
            }
            let keypair = prikey.data + prikey.getPublicKeyEd25519().data
            let prikeyStr = Base58.encodeNoCheck(data: keypair)
            let pubKeyStr = Base58.encodeNoCheck(data: prikey.getPublicKeyEd25519().data)
            let address = CoinType.solana.deriveAddress(privateKey: prikey)
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "create",account: 0)
        } else if chainType == "tron" {
            guard let prikey = wallet?.getKeyForCoin(coin: .tron) else {
                throw KeyStore.Error.invalidKey
            }
            let prikeyStr = prikey.data.hexString
            let pubKeyStr = prikey.getPublicKeySecp256k1(compressed: true).data.hexString
            let address = CoinType.tron.deriveAddress(privateKey: prikey)
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "create", account: 0)
        } else {
            throw WalletCoreError.unsupportedChain
        }
    }
    
    func createWalletByAccount(chainType: String, mnemonic: String, account: Int64) throws -> Wallet {
        let wallet = HDWallet(mnemonic: mnemonic, passphrase: "")
        let mnemonic = wallet?.mnemonic
        if chainType == "evm" {
            guard let prikey = wallet?.getKey(coin: .ethereum, derivationPath: String(format: "m/44'/60'/0'/0/%d", account)) else {
                throw KeyStore.Error.invalidKey
            }
            let prikeyStr = prikey.data.hexString
            let pubKeyStr = prikey.getPublicKeySecp256k1(compressed: true).data.hexString
            let address = CoinType.ethereum.deriveAddress(privateKey: prikey)
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "create", account: account)
        } else if chainType == "solana" {
            guard let prikey = wallet?.getKey(coin: .solana, derivationPath: String(format: "m/44'/501'/%d'/0'", account)) else {
                throw KeyStore.Error.invalidKey
            }
            let keypair = prikey.data + prikey.getPublicKeyEd25519().data
            let prikeyStr = Base58.encodeNoCheck(data: keypair)
            let pubKeyStr = Base58.encodeNoCheck(data: prikey.getPublicKeyEd25519().data)
            let address = CoinType.solana.deriveAddress(privateKey: prikey)
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "create", account: account)
        } else if chainType == "tron" {
            guard let prikey = wallet?.getKey(coin: .tron, derivationPath: String(format: "m/44'/195'/0'/0/%d", account)) else {
                throw KeyStore.Error.invalidKey
            }
            let prikeyStr = prikey.data.hexString
            let pubKeyStr = prikey.getPublicKeySecp256k1(compressed: true).data.hexString
            let address = CoinType.tron.deriveAddress(privateKey: prikey)
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "create", account: account)
        } else {
            throw WalletCoreError.unsupportedChain
        }
    }
    
    func importWalletByMnemonic(chainType: String, mnemonic: String) throws -> Wallet {
        let wallet = HDWallet(mnemonic: mnemonic, passphrase: "")
        let mnemonic = wallet?.mnemonic
        if chainType == "evm" {
            let address = wallet?.getAddressForCoin(coin: .ethereum) ?? ""
            let prikey = wallet?.getKeyForCoin(coin: .ethereum)
            let prikeyStr = prikey?.data.hexString ?? ""
            let pubKeyStr = prikey?.getPublicKeySecp256k1(compressed: true).data.hexString ?? ""
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "importByMnemonic", account: 0)
        } else if chainType == "solana" {
            guard let prikey = wallet?.getKey(coin: .solana, derivationPath: String(format: "m/44'/501'/0'/0'")) else {
                throw KeyStore.Error.invalidKey
            }
            let keypair = prikey.data + prikey.getPublicKeyEd25519().data
            let prikeyStr = Base58.encodeNoCheck(data: keypair)
            let pubKeyStr = Base58.encodeNoCheck(data: prikey.getPublicKeyEd25519().data)
            let address = CoinType.solana.deriveAddress(privateKey: prikey)
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "importByMnemonic", account: 0)
        } else if chainType == "tron" {
            guard let prikey = wallet?.getKeyForCoin(coin: .tron) else {
                throw KeyStore.Error.invalidKey
            }
            let prikeyStr = prikey.data.hexString
            let pubKeyStr = prikey.getPublicKeySecp256k1(compressed: true).data.hexString
            let address = CoinType.tron.deriveAddress(privateKey: prikey)
            return Wallet(mnemonic: mnemonic, address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType,walletType: "importByMnemonic", account: 0)
        } else {
            throw WalletCoreError.unsupportedChain
        }
    }
    
    func importWalletByPrivateKey(chainType: String, privateKey: String) throws -> Wallet {
        if chainType == "evm" {
            guard let data = Data(hexString: privateKey) else {
                throw KeyStore.Error.invalidKey
            }
            guard let prikey = PrivateKey(data: data) else {
                throw KeyStore.Error.invalidKey
            }
            let address = CoinType.ethereum.deriveAddress(privateKey: prikey)
            let prikeyStr = prikey.data.hexString
            let pubKeyStr = prikey.getPublicKeySecp256k1(compressed: true).data.hexString
            return Wallet(address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType, walletType: "importByPriKey", account: 0)
        } else if chainType == "solana" {
            guard let data = Base58.decodeNoCheck(string: privateKey) else {
                throw KeyStore.Error.invalidKey
            }
            guard let prikey = PrivateKey(data: data.prefix(32)) else {
                throw KeyStore.Error.invalidKey
            }
            let address = CoinType.solana.deriveAddress(privateKey: prikey)
            let prikeyStr = privateKey
            let pubKeyStr = Base58.encodeNoCheck(data: prikey.getPublicKeyEd25519().data)
            return Wallet(address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType, walletType: "importByPriKey", account: 0)
        } else if chainType == "tron" {
            guard let data = Data(hexString: privateKey) else {
                throw KeyStore.Error.invalidKey
            }
            guard let prikey = PrivateKey(data: data) else {
                throw KeyStore.Error.invalidKey
            }
            let address = CoinType.tron.deriveAddress(privateKey: prikey)
            let prikeyStr = prikey.data.hexString
            let pubKeyStr = prikey.getPublicKeySecp256k1(compressed: true).data.hexString
            return Wallet(address: address, privateKey: prikeyStr, publicKey: pubKeyStr, chainType: chainType, walletType: "importByPriKey", account: 0)
        } else {
            throw WalletCoreError.unsupportedChain
        }
    }
}
