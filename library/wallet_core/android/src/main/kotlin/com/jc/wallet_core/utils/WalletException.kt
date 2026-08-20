package com.jc.wallet_core.utils


enum class ErrorType(val errorMessage: String) {
    INVALID_PRIVATE_KEY("private key is null"),
    UNSUPPORTED_CHAIN("unsupportedChain"),
    INVALID_PRIVATE_DATA("private key data is null")

}

class WalletException(
    val errorType: ErrorType,
    cause: Throwable? = null
) : Exception(errorType.errorMessage, cause)
