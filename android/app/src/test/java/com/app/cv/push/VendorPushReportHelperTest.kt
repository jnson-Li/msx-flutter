package com.app.cv.push

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

class VendorPushReportHelperTest {
    @Before
    fun setUp() {
        VendorPushReportHelper.resetReportedForTesting()
    }

    @Test
    fun `extractRawPayload prioritizes JMessageExtra then MTMessageExtra then JSON data`() {
        assertEquals(
            "{\"msg_id\":\"1\"}",
            VendorPushReportHelper.extractRawPayload(
                "{\"msg_id\":\"1\"}",
                "{\"msg_id\":\"2\"}",
                "{\"msg_id\":\"3\"}"
            )
        )
        assertEquals(
            "{\"msg_id\":\"2\"}",
            VendorPushReportHelper.extractRawPayload(" ", "{\"msg_id\":\"2\"}", "{\"msg_id\":\"3\"}")
        )
        assertEquals(
            "{\"msg_id\":\"3\"}",
            VendorPushReportHelper.extractRawPayload(null, "", "  {\"msg_id\":\"3\"}  ")
        )
        assertNull(
            VendorPushReportHelper.extractRawPayload(null, null, "msxpro://app.com/notifications")
        )
    }

    @Test
    fun `parseReportTarget extracts top-level fields and ignores nested or invalid data`() {
        val nestedPayload = """
            {
              "n_extras": {"msg_id": "decoy-nested", "rom_type": 9, "note": "escaped \"quote\""},
              "msg_id": "181000123456",
              "rom_type": 2
            }
        """.trimIndent()
        val parsed = VendorPushReportHelper.parseReportTarget(nestedPayload)
        assertEquals(VendorPushReportTarget("181000123456", 2.toByte()), parsed)

        val stringRom = VendorPushReportHelper.parseReportTarget("""{"msg_id":"abc","rom_type":"8"}""")
        assertEquals(VendorPushReportTarget("abc", 8.toByte()), stringRom)

        assertNull(VendorPushReportHelper.parseReportTarget("""{"n_extras":{"msg_id":"only-nested","rom_type":1}}"""))
        assertNull(VendorPushReportHelper.parseReportTarget("""{"msg_id":null,"rom_type":1}"""))
        assertNull(VendorPushReportHelper.parseReportTarget("""{"msg_id":"123","rom_type":-1}"""))
        assertNull(VendorPushReportHelper.parseReportTarget("""{"msg_id":"123","rom_type":200}"""))
        assertNull(VendorPushReportHelper.parseReportTarget("not-json"))
    }

    @Test
    fun `markReportedIfNew deduplicates and bounds memory size`() {
        assertFalse(VendorPushReportHelper.markReportedIfNew(null))
        assertFalse(VendorPushReportHelper.markReportedIfNew("  "))
        assertTrue(VendorPushReportHelper.markReportedIfNew("msg-1"))
        assertFalse(VendorPushReportHelper.markReportedIfNew(" msg-1 "))

        for (i in 2..130) {
            assertTrue(VendorPushReportHelper.markReportedIfNew("msg-$i"))
        }
        // Oldest entries beyond 128 capacity were evicted cleanly.
        assertTrue(VendorPushReportHelper.markReportedIfNew("msg-1"))
    }
}
