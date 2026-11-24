package com.app.cv.push

data class VendorPushReportTarget(val messageId: String, val romType: Byte)

object VendorPushReportHelper {
    const val EXTRA_MSX_PUSH_NOTIFICATION = "msxPushNotification"
    const val EXTRA_VENDOR_PUSH_REPORTED = "msxVendorPushReported"
    const val EXTRA_JMESSAGE = "JMessageExtra"
    const val EXTRA_MTMESSAGE = "MTMessageExtra"

    private const val MAX_REPORTED_IDS = 128
    private val reportedLock = Any()
    private val reportedIds = LinkedHashSet<String>()

    fun markReportedIfNew(messageId: String?): Boolean {
        val id = messageId?.trim() ?: return false
        if (id.isEmpty()) return false
        synchronized(reportedLock) {
            if (reportedIds.contains(id)) return false
            if (reportedIds.size >= MAX_REPORTED_IDS) {
                val oldest = reportedIds.first()
                reportedIds.remove(oldest)
            }
            reportedIds.add(id)
            return true
        }
    }

    internal fun resetReportedForTesting() {
        synchronized(reportedLock) {
            reportedIds.clear()
        }
    }

    /**
     * 部分厂商通道（华为/荣耀/OPPO/vivo 等）会将 EngageLab JSON 载荷直接写入 intent.data（以 '{' 开头），
     * 而普通深度链接以 Uri Scheme 开头，因此仅在 extras 缺失时接受以 '{' 开头的 data 字符串。
     */
    fun extractRawPayload(
        jMessageExtra: String?,
        mtMessageExtra: String?,
        dataString: String?
    ): String? {
        if (!jMessageExtra.isNullOrBlank()) return jMessageExtra
        if (!mtMessageExtra.isNullOrBlank()) return mtMessageExtra
        val trimmedData = dataString?.trim()
        return if (!trimmedData.isNullOrEmpty() && trimmedData.startsWith("{")) trimmedData else null
    }

    fun parseReportTarget(rawPayload: String): VendorPushReportTarget? {
        val text = rawPayload.trim()
        if (!text.startsWith("{") || !text.endsWith("}")) return null
        val fields = readTopLevelFields(text) ?: return null
        val messageId = fields["msg_id"]?.trim().orEmpty()
        val romType = fields["rom_type"]?.trim()?.toIntOrNull() ?: -1
        if (messageId.isEmpty() || romType !in 0..Byte.MAX_VALUE) return null
        return VendorPushReportTarget(messageId = messageId, romType = romType.toByte())
    }

    private fun readTopLevelFields(text: String): Map<String, String>? {
        val result = mutableMapOf<String, String>()
        var index = skipWhitespace(text, 1)
        while (index < text.length) {
            index = skipWhitespace(text, index)
            if (index >= text.length) return null
            if (text[index] == '}') {
                return if (skipWhitespace(text, index + 1) == text.length) result else null
            }
            if (text[index] != '"') return null
            val (key, afterKey) = readJsonString(text, index) ?: return null
            index = skipWhitespace(text, afterKey)
            if (index >= text.length || text[index] != ':') return null
            index = skipWhitespace(text, index + 1)
            if (index >= text.length) return null

            val afterValue: Int
            when (text[index]) {
                '"' -> {
                    val (value, next) = readJsonString(text, index) ?: return null
                    if (key == "msg_id" || key == "rom_type") result[key] = value
                    afterValue = next
                }
                '{', '[' -> {
                    val next = skipNestedValue(text, index)
                    if (next < 0) return null
                    afterValue = next
                }
                else -> {
                    var end = index
                    while (end < text.length && text[end] != ',' && text[end] != '}' && !text[end].isWhitespace()) {
                        end++
                    }
                    if (end == index) return null
                    val raw = text.substring(index, end)
                    if (key == "rom_type") {
                        result[key] = raw
                    } else if (key == "msg_id" && raw != "null" && raw != "true" && raw != "false") {
                        result[key] = raw
                    }
                    afterValue = end
                }
            }

            index = skipWhitespace(text, afterValue)
            if (index >= text.length) return null
            when (text[index]) {
                ',' -> index++
                '}' -> return if (skipWhitespace(text, index + 1) == text.length) result else null
                else -> return null
            }
        }
        return null
    }

    private fun skipWhitespace(text: String, start: Int): Int {
        var i = start
        while (i < text.length && text[i].isWhitespace()) i++
        return i
    }

    private fun readJsonString(text: String, start: Int): Pair<String, Int>? {
        if (start >= text.length || text[start] != '"') return null
        val sb = StringBuilder()
        var i = start + 1
        while (i < text.length) {
            val ch = text[i]
            if (ch == '"') return sb.toString() to (i + 1)
            if (ch == '\\') {
                if (i + 1 >= text.length) return null
                when (val escaped = text[i + 1]) {
                    '"', '\\', '/' -> sb.append(escaped)
                    'b' -> sb.append('\b')
                    'f' -> sb.append('\u000C')
                    'n' -> sb.append('\n')
                    'r' -> sb.append('\r')
                    't' -> sb.append('\t')
                    'u' -> {
                        if (i + 5 >= text.length) return null
                        val code = text.substring(i + 2, i + 6).toIntOrNull(16) ?: return null
                        sb.append(code.toChar())
                        i += 4
                    }
                    else -> return null
                }
                i += 2
            } else {
                sb.append(ch)
                i++
            }
        }
        return null
    }

    private fun skipNestedValue(text: String, start: Int): Int {
        var depth = 0
        var i = start
        while (i < text.length) {
            val ch = text[i]
            if (ch == '"') {
                val (_, next) = readJsonString(text, i) ?: return -1
                i = next
                continue
            }
            if (ch == '{' || ch == '[') {
                depth++
            } else if (ch == '}' || ch == ']') {
                depth--
                if (depth == 0) return i + 1
            }
            i++
        }
        return -1
    }
}
