package com.jc.wallet_core.api

import Wallet
import JTronBlockHeader
import WalletCoreApi
import com.jc.wallet_core.utils.WalletException
import com.jc.wallet_core.utils.ErrorType
import android.content.Context
import com.google.protobuf.ByteString
import io.flutter.plugin.common.BinaryMessenger
import org.web3j.crypto.StructuredDataEncoder
import wallet.core.jni.CoinType
import wallet.core.jni.Curve
import wallet.core.jni.HDWallet
import wallet.core.jni.Hash
import wallet.core.jni.PrivateKey
import wallet.core.jni.proto.Ethereum
import java.math.BigInteger
import java.util.Date
import kotlin.experimental.and
import org.web3j.utils.Numeric
import wallet.core.java.AnySigner
import wallet.core.jni.Base58
import wallet.core.jni.EthereumMessageSigner
import wallet.core.jni.MessageSigner
import wallet.core.jni.SolanaAddress
import wallet.core.jni.TronMessageSigner
import wallet.core.jni.WalletConnectRequest
import wallet.core.jni.proto.Solana
import wallet.core.jni.proto.Tron
import wallet.core.jni.proto.WalletConnect


class WalletCoreApiImpl(
    private val binaryMessenger: BinaryMessenger,
    context: Context
) : WalletCoreApi {


    override fun abc() {
        WalletCoreFlutterApiWrapper(binaryMessenger).flutterTest("${Date()}")
    }

    override fun createWallet(chainType: String): Wallet {
        val wallet = HDWallet(128, "")
        val mnemonic = wallet.mnemonic()
        when (chainType) {
            "evm" -> {
                val address = wallet.getAddressForCoin(CoinType.ETHEREUM)
                val prikey = wallet.getKeyForCoin(CoinType.ETHEREUM)
//        val prikeyStr = toHexString(prikey.data())
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")

//        val pubKeyStr = toHexString(prikey.getPublicKeySecp256k1(true).data())
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "create",
                    account = 0
                )
            }

            "solana" -> {
                val prikey = wallet.getKey(CoinType.SOLANA, "m/44'/501'/0'/0'")
                val keypair = prikey.data() + prikey.publicKeyEd25519.data()
                val prikeyStr = Base58.encodeNoCheck(keypair)
                val pubKeyStr = Base58.encodeNoCheck(prikey.publicKeyEd25519.data())
                val address = CoinType.SOLANA.deriveAddress(prikey)
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "create",
                    account = 0
                )
            }

            "tron" -> {
                val address = wallet.getAddressForCoin(CoinType.TRON)
                val prikey = wallet.getKeyForCoin(CoinType.TRON)
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "create",
                    account = 0
                )
            }

            else -> {
                throw WalletException(ErrorType.UNSUPPORTED_CHAIN)
            }
        }
    }

    override fun importWalletByMnemonic(chainType: String, mnemonic: String): Wallet {
        val wallet = HDWallet(mnemonic, "")
        val mnemonic = wallet.mnemonic()
        when (chainType) {
            "evm" -> {
                val address = wallet.getAddressForCoin(CoinType.ETHEREUM)
                val prikey = wallet.getKeyForCoin(CoinType.ETHEREUM)
//        val prikeyStr = toHexString(prikey.data())
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")
//        val pubKeyStr = toHexString(prikey.getPublicKeySecp256k1(true).data())
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "importByMnemonic",
                    account = 0
                )
            }

            "solana" -> {
                val prikey = wallet.getKey(CoinType.SOLANA, String.format("m/44'/501'/0'/0'"))
                val keypair = prikey.data() + prikey.publicKeyEd25519.data()
                val prikeyStr = Base58.encodeNoCheck(keypair)
                val pubKeyStr = Base58.encodeNoCheck(prikey.publicKeyEd25519.data())
                val address = CoinType.SOLANA.deriveAddress(prikey)
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "importByMnemonic",
                    account = 0
                )
            }

            "tron" -> {
                val address = wallet.getAddressForCoin(CoinType.TRON)
                val prikey = wallet.getKeyForCoin(CoinType.TRON)
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "importByMnemonic",
                    account = 0
                )
            }

            else -> {
                throw WalletException(ErrorType.UNSUPPORTED_CHAIN)
            }
        }
    }

    override fun importWalletByPrivateKey(chainType: String, privateKey: String): Wallet {
        if (privateKey.isBlank()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        }
        when (chainType) {
            "evm" -> {
                val data = stringToHexByteArray(privateKey)
                if (data.isEmpty()) {
                    throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
                }
                val prikey = PrivateKey(data)
                val address = CoinType.ETHEREUM.deriveAddress(prikey)
//        val prikeyStr = toHexString(prikey.data())
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")
//        val pubKeyStr = toHexString(prikey.getPublicKeySecp256k1(true).data())
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "importByPriKey",
                    account = 0
                )
            }

            "solana" -> {
                val data = Base58.decodeNoCheck(privateKey)
                if (data.isEmpty()) {
                    throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
                }
                val prikey = PrivateKey(data.take(32).toByteArray())
                val prikeyStr = privateKey
                val pubKeyStr = Base58.encodeNoCheck(prikey.publicKeyEd25519.data())
                val address = CoinType.SOLANA.deriveAddress(prikey)
                return Wallet(
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "importByPriKey",
                    account = 0
                )
            }

            "tron" -> {
                val data = stringToHexByteArray(privateKey)
                if (data.isEmpty()) {
                    throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
                }
                val prikey = PrivateKey(data)
                val address = CoinType.TRON.deriveAddress(prikey)
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "importByPriKey",
                    account = 0
                )
            }

            else -> {
                throw WalletException(ErrorType.UNSUPPORTED_CHAIN)
            }
        }
    }

    override fun createWalletByAccount(chainType: String, mnemonic: String, account: Long): Wallet {
        val wallet = HDWallet(mnemonic, "")
        val mnemonic = wallet.mnemonic()

        when (chainType) {
            "evm" -> {
                val prikey =
                    wallet.getKey(CoinType.ETHEREUM, String.format("m/44'/60'/0'/0/%d", account))
                val address = CoinType.ETHEREUM.deriveAddress(prikey)
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")
//        val pubKeyStr = toHexString(prikey.getPublicKeySecp256k1(true).data())
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "create",
                    account = account
                )
            }

            "solana" -> {
                val prikey =
                    wallet.getKey(CoinType.SOLANA, String.format("m/44'/501'/%d'/0'", account))
                val keypair = prikey.data() + prikey.publicKeyEd25519.data()
                val prikeyStr = Base58.encodeNoCheck(keypair)
                val pubKeyStr = Base58.encodeNoCheck(prikey.publicKeyEd25519.data())
                val address = CoinType.SOLANA.deriveAddress(prikey)
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "create",
                    account = 0
                )
            }

            "tron" -> {
                val prikey =
                    wallet.getKey(CoinType.TRON, String.format("m/44'/195'/0'/0/%d", account))
                val address = CoinType.TRON.deriveAddress(prikey)
                val prikeyStr = Numeric.toHexString(prikey.data()).removePrefix("0x")
//        val pubKeyStr = toHexString(prikey.getPublicKeySecp256k1(true).data())
                val pubKeyStr = Numeric.toHexString(prikey.getPublicKeySecp256k1(true).data())
                    .removePrefix("0x")
                return Wallet(
                    mnemonic = mnemonic,
                    address = address,
                    privateKey = prikeyStr,
                    publicKey = pubKeyStr,
                    chainType = chainType,
                    walletType = "create",
                    account = account
                )
            }

            else -> {
                throw WalletException(ErrorType.UNSUPPORTED_CHAIN)
            }
        }
    }

    override fun ethSignTransaction(
        privateKey: String,
        chainId: String,
        toAddress: String,
        gasLimit: String,
        nonce: String,
        gasPrice: String?,
        maxPriorityFeePerGas: String?,
        maxFeePerGas: String?,
        value: String?,
        data: ByteArray?
    ): String {

        if (privateKey.isBlank()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        }
        // 1. 转换数值型参数
        val chainIdBytes = BigInteger(chainId).toByteArray()
        val gasLimitBytes = BigInteger(gasLimit).toByteArray()
        val nonceBytes = BigInteger(nonce).toByteArray()
        val gasPriceBytes = gasPrice?.let { BigInteger(it).toByteArray() }
        val maxPriorityFeeBytes = maxPriorityFeePerGas?.let { BigInteger(it).toByteArray() }
        val maxFeeBytes = maxFeePerGas?.let { BigInteger(it).toByteArray() }
        val valueBytes = value?.let { BigInteger(it).toByteArray() }

        // 2. 构建签名输入
        val signerInput = Ethereum.SigningInput.newBuilder().apply {
            this.chainId = ByteString.copyFrom(chainIdBytes)
            gasPriceBytes?.let { this.gasPrice = ByteString.copyFrom(it) }
            this.gasLimit = ByteString.copyFrom(gasLimitBytes)
            maxPriorityFeeBytes?.let { this.maxInclusionFeePerGas = ByteString.copyFrom(it) }
            maxFeeBytes?.let { this.maxFeePerGas = ByteString.copyFrom(it) }
            this.toAddress = toAddress
            this.nonce = ByteString.copyFrom(nonceBytes)
            this.transaction = Ethereum.Transaction.newBuilder().apply {
                this.contractGeneric = Ethereum.Transaction.ContractGeneric.newBuilder().apply {
                    valueBytes?.let { this.amount = ByteString.copyFrom(it) }
                    data?.let { this.data = ByteString.copyFrom(it) }
                }.build()
            }.build()
            this.privateKey = ByteString.copyFrom(Numeric.hexStringToByteArray(privateKey))
        }.build()

        // 3. 签名并返回裸 Hex（无 0x 前缀）
        val output = AnySigner.sign(signerInput, CoinType.ETHEREUM, Ethereum.SigningOutput.parser())
        return Numeric.toHexString(output.encoded.toByteArray()).removePrefix("0x")
    }

    override fun ethSignMessage(
        privateKey: String,
        messageType: String,
        chainId: String,
        message: String
    ): String {
        if (privateKey.isBlank())
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)

        when (messageType) {
            "message" -> {
                return signEthereumMessage(privateKey, message)
            }

            "personalMessage" -> {
                return signMessageImmutableX(privateKey, message)
            }

            "typedMessage" -> {
                return signTypedMessage(privateKey, message)
            }

            else -> {
                throw Exception("unsupportedSign")
            }
        }
    }

    override fun solSignTransfer(
        privateKey: String,
        recipient: String,
        amount: String,
        blockHash: String,
        priorityFeeLimit: String?,
        priorityFeePrice: String?
    ): String {
        if (privateKey.isBlank())
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        val data = Base58.decodeNoCheck(privateKey)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val prikeyArray = data.take(32).toByteArray()

        val signerInput = Solana.SigningInput.newBuilder().apply {
            this.privateKey = ByteString.copyFrom(prikeyArray)
            this.transferTransaction = Solana.Transfer.newBuilder().apply {
                this.recipient = recipient
                this.value = BigInteger(amount).toLong()
            }.build()
            this.recentBlockhash = blockHash
            priorityFeeLimit?.let {
                this.priorityFeeLimit = Solana.PriorityFeeLimit.newBuilder().apply {
                    this.limit = BigInteger(priorityFeeLimit).toInt()
                }.build()
            }
            priorityFeePrice?.let {
                this.priorityFeePrice = Solana.PriorityFeePrice.newBuilder().apply {
                    this.price = BigInteger(priorityFeePrice).toLong()
                }.build()
            }
            this.txEncoding = Solana.Encoding.Base64
        }.build()
        val output = AnySigner.sign(signerInput, CoinType.SOLANA, Solana.SigningOutput.parser())
        return output.encoded
    }

    override fun solSignTransferToken(
        privateKey: String,
        recipientMainAddress: String,
        tokenMintAddress: String,
        senderTokenAddress: String,
        amount: String,
        decimals: String,
        blockHash: String,
        recipientTokenAddress: String?,
        priorityFeeLimit: String?,
        priorityFeePrice: String?
    ): String {
        if (privateKey.isBlank())
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        val data = Base58.decodeNoCheck(privateKey)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val prikeyArray = data.take(32).toByteArray()
        val signerInput = Solana.SigningInput.newBuilder().apply {
            this.privateKey = ByteString.copyFrom(prikeyArray)
            if (recipientTokenAddress.isNullOrEmpty()) {
                val mainAddress = SolanaAddress(recipientMainAddress)
                val defaultAddress = mainAddress.defaultTokenAddress(tokenMintAddress)
                this.createAndTransferTokenTransaction =
                    Solana.CreateAndTransferToken.newBuilder().apply {
                        this.recipientTokenAddress = defaultAddress
                        this.senderTokenAddress = senderTokenAddress
                        this.tokenMintAddress = tokenMintAddress
                        this.recipientMainAddress = recipientMainAddress
                        this.amount = BigInteger(amount).toLong()
                        this.decimals = BigInteger(decimals).toInt()
                    }.build()
            } else {
                this.tokenTransferTransaction = Solana.TokenTransfer.newBuilder().apply {
                    this.recipientTokenAddress = recipientTokenAddress
                    this.senderTokenAddress = senderTokenAddress
                    this.tokenMintAddress = tokenMintAddress
                    this.amount = BigInteger(amount).toLong()
                    this.decimals = BigInteger(decimals).toInt()
                }.build()
            }
            this.recentBlockhash = blockHash
            priorityFeeLimit?.let {
                this.priorityFeeLimit = Solana.PriorityFeeLimit.newBuilder().apply {
                    this.limit = BigInteger(priorityFeeLimit).toInt()
                }.build()
            }
            priorityFeePrice?.let {
                this.priorityFeePrice = Solana.PriorityFeePrice.newBuilder().apply {
                    this.price = BigInteger(priorityFeePrice).toLong()
                }.build()
            }
            this.txEncoding = Solana.Encoding.Base64
        }.build()
        val output = AnySigner.sign(signerInput, CoinType.SOLANA, Solana.SigningOutput.parser())
        return output.encoded
    }

    override fun solSignTx(privateKey: String, encodedTx: String): String {
        if (privateKey.isBlank())
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        val data = Base58.decodeNoCheck(privateKey)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val prikeyArray = data.take(32).toByteArray()
        val payload = """
        {
            "transaction": "$encodedTx"
        }
        """.trimIndent()
        val input = WalletConnect.ParseRequestInput.newBuilder().apply {
            this.method = WalletConnect.Method.SolanaSignTransaction
            this.payload = payload
        }.build()
        val parsingOutputBytes = WalletConnectRequest.parse(CoinType.SOLANA, input.toByteArray())
        val parsingOutput = WalletConnect.ParseRequestOutput.parseFrom(parsingOutputBytes)
        val signingInput = parsingOutput.solana.toBuilder().apply {
            this.privateKey = ByteString.copyFrom(prikeyArray)
            this.txEncoding = Solana.Encoding.Base64
        }.build()
        val output = AnySigner.sign(signingInput, CoinType.SOLANA, Solana.SigningOutput.parser())
        return output.signaturesList[0].signature
    }

    override fun solSignJson(privateKey: String, json: String): String {
        if (privateKey.isBlank())
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        val data = Base58.decodeNoCheck(privateKey)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val prikeyArray = data.take(32).toByteArray()
        return AnySigner.signJSON(json, prikeyArray, CoinType.SOLANA.value())
    }

    override fun solSignMessage(privateKey: String, message: String): String {
        if (privateKey.isBlank())
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        val data = Base58.decodeNoCheck(privateKey)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val prikeyArray = data.take(32).toByteArray()
        val signingInput = Solana.MessageSigningInput.newBuilder().apply {
            this.privateKey = ByteString.copyFrom(prikeyArray)
            this.message = message
        }.build()
        val outputData = MessageSigner.sign(CoinType.SOLANA, signingInput.toByteArray())
        val output = Solana.MessageSigningOutput.parseFrom(outputData)
        return output.signature
    }

    override fun tronSignTxId(privateKey: String, txId: String): String {
        if (privateKey.isBlank()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        }

        // 2. 构建签名输入
        val signerInput = Tron.SigningInput.newBuilder().apply {
            this.txId = txId
            this.privateKey = ByteString.copyFrom(Numeric.hexStringToByteArray(privateKey))
        }.build()

        // 3. 签名并返回裸 Hex（无 0x 前缀）
        val output = AnySigner.sign(signerInput, CoinType.TRON, Tron.SigningOutput.parser())
        return Numeric.toHexString(output.signature.toByteArray()).removePrefix("0x")
    }

    override fun tronSignMessage(privateKey: String, message: String): String {
        if (privateKey.isBlank()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        }
        val data = stringToHexByteArray(privateKey)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val prikey = PrivateKey(data)

        return TronMessageSigner.signMessage(prikey, message)
    }

    override fun tronSignTransfer(
        privateKey: String,
        from: String,
        to: String,
        amount: String,
        timestamp: String,
        expiration: String,
        blockHeader: JTronBlockHeader
    ): String {
        if (privateKey.isBlank()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        }

        val contract = Tron.TransferContract.newBuilder()
            .setOwnerAddress(from)
            .setToAddress(to)
            .setAmount(BigInteger(amount).toLong())

        val blockHeader = Tron.BlockHeader.newBuilder()
            .setTimestamp(BigInteger(blockHeader.timestamp).toLong())
            .setTxTrieRoot(ByteString.copyFrom(Numeric.hexStringToByteArray(blockHeader.txTrieRoot)))
            .setParentHash(ByteString.copyFrom(Numeric.hexStringToByteArray(blockHeader.parentHash)))
            .setNumber(BigInteger(blockHeader.number).toLong())
            .setWitnessAddress(ByteString.copyFrom(Numeric.hexStringToByteArray(blockHeader.witnessAddress)))
            .setVersion(BigInteger(blockHeader.version).toInt())
            .build()

        val transaction = Tron.Transaction.newBuilder()
            .setTransfer(contract)
            .setTimestamp(BigInteger(timestamp).toLong())
            .setExpiration(BigInteger(expiration).toLong())
            .setBlockHeader(blockHeader)
            .build()

        val signingInput = Tron.SigningInput.newBuilder()
            .setTransaction(transaction)
            .setPrivateKey(ByteString.copyFrom(Numeric.hexStringToByteArray(privateKey)))

        val output =
            AnySigner.sign(signingInput.build(), CoinType.TRON, Tron.SigningOutput.parser())
        return Numeric.toHexString(output.signature.toByteArray()).removePrefix("0x")
    }

    override fun tronSignTransferToken(
        privateKey: String,
        from: String,
        to: String,
        contract: String,
        amount: String,
        timestamp: String,
        expiration: String,
        blockHeader: JTronBlockHeader
    ): String {
        if (privateKey.isBlank()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_KEY)
        }
        val amountBytes = amount.let { BigInteger(it).toByteArray() }

        val trc20Contract = Tron.TransferTRC20Contract.newBuilder()
            .setOwnerAddress(from)
            .setContractAddress(contract)
            .setToAddress(to)
            // 1000
            .setAmount(ByteString.copyFrom(amountBytes))

        val blockHeader = Tron.BlockHeader.newBuilder()
            .setTimestamp(BigInteger(blockHeader.timestamp).toLong())
            .setTxTrieRoot(ByteString.copyFrom(Numeric.hexStringToByteArray(blockHeader.txTrieRoot)))
            .setParentHash(ByteString.copyFrom(Numeric.hexStringToByteArray(blockHeader.parentHash)))
            .setNumber(BigInteger(blockHeader.number).toLong())
            .setWitnessAddress(ByteString.copyFrom(Numeric.hexStringToByteArray(blockHeader.witnessAddress)))
            .setVersion(BigInteger(blockHeader.version).toInt())
            .build()

        val transaction = Tron.Transaction.newBuilder()
            .setTransferTrc20Contract(trc20Contract)
            .setTimestamp(BigInteger(timestamp).toLong())
            .setExpiration(BigInteger(expiration).toLong())
            .setBlockHeader(blockHeader)
            .build()

        val signingInput = Tron.SigningInput.newBuilder()
            .setTransaction(transaction)
            .setPrivateKey(ByteString.copyFrom(Numeric.hexStringToByteArray(privateKey)))

        val output =
            AnySigner.sign(signingInput.build(), CoinType.TRON, Tron.SigningOutput.parser())
        return Numeric.toHexString(output.signature.toByteArray()).removePrefix("0x")
    }

    //v值的计算方式不同
    //iOS端的 1b（27）是传统的以太坊 v 值（27 或 28）
    //您的Android代码返回 00 是因为 wallet-core 使用了 原始ECDA签名（未做以太坊特有的 v 值转换）
    //Ethereum的特殊处理
    //以太坊在 v 值上会额外加 27（或链ID相关的偏移量），而纯ECDSA签名只有 0 或 1。
    fun signEthereumMessage(privateKeyHex: String, message: String): String {
        val data = stringToHexByteArray(privateKeyHex)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val privateKey = PrivateKey(data)

        return EthereumMessageSigner.signMessage(privateKey, message)
    }

    // ImmutableX（IMX）链专用的消息签名方法，通常用于 Layer2 交易授权。其核心逻辑：
    //消息格式：可能包含 IMX 特定的前缀（如 \x19ImmutableX Signed Message:\n）。
    //签名算法：标准的 Ethereum ECDSA（SECP256K1）。
    fun signMessageImmutableX(privateKeyHex: String, message: String): String {
        val data = stringToHexByteArray(privateKeyHex)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val privateKey = PrivateKey(data)

        return EthereumMessageSigner.signMessageImmutableX(privateKey, message)
    }

    //    数据格式：符合 EIP-712 的 JSON 结构（含 domain 和 message）。
//    签名步骤：
//    构造 EIP-712 的哈希树（encodeData + hashStruct）。
//    对最终哈希签名。
    fun signTypedMessage(privateKeyHex: String, eip712Json: String): String {

        val data = stringToHexByteArray(privateKeyHex)
        if (data.isEmpty()) {
            throw WalletException(ErrorType.INVALID_PRIVATE_DATA)
        }
        val privateKey = PrivateKey(data)

        return EthereumMessageSigner.signTypedMessage(privateKey, eip712Json)
    }


    fun toHexString(input: ByteArray?, offset: Int, length: Int, withPrefix: Boolean): String {
        val stringBuilder = StringBuilder()
        if (withPrefix) {
            stringBuilder.append("0x")
        }
        for (i in offset until offset + length) {
            stringBuilder.append(String.format("%02x", input!![i] and 0xFF.toByte()))
        }

        return stringBuilder.toString()
    }

    fun toHexString(input: ByteArray?): String {
        return toHexString(input, 0, input!!.size, true).removePrefix("0x")
    }

    fun stringToHexByteArray(input: String): ByteArray {
        val cleanInput = input.replace("0x", "").replace(" ", "")
        require(cleanInput.length % 2 == 0) { "Hex string must have even length" }

        return ByteArray(cleanInput.length / 2).apply {
            for (i in indices) {
                val byteStr = cleanInput.substring(i * 2, i * 2 + 2)
                this[i] = byteStr.toInt(16).toByte()
            }
        }
    }

}