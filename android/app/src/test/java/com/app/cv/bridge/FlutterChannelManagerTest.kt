package com.app.cv.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

class FlutterChannelManagerTest {
    private val noopCallback: (Any?, String?, String?) -> Unit = { _, _, _ -> }

    @Test
    fun `task queued for unregistered target engine does not leak to another engine`() {
        val registry = EngineChannelRegistry<String, String>()
        val taskForEngineA = FlutterCallTask("handlePushLink", mapOf("uri" to "msxpro://app.com/a"), noopCallback)

        assertNull(registry.resolveOrQueue("engineA", taskForEngineA))

        registry.init("engineB", "channelB")
        assertNull(registry.markReadyAndTakePending("engineB"))

        registry.init("engineA", "channelA")
        val pendingA = registry.markReadyAndTakePending("engineA")
        assertEquals("channelA", pendingA?.first)
        assertSame(taskForEngineA, pendingA?.second)
        assertNull(registry.takePendingTask("engineA"))
    }

    @Test
    fun `unscoped cold-start task is delivered once to active engine when ready`() {
        val registry = EngineChannelRegistry<String, String>()
        val unscoped = FlutterCallTask("handleInternalUri", mapOf("uri" to "msxpro://app.com/kline"), noopCallback)

        assertNull(registry.resolveOrQueue(null, unscoped))

        registry.init("engine1", "channel1")
        val delivered = registry.markReadyAndTakePending("engine1")
        assertEquals("channel1", delivered?.first)
        assertSame(unscoped, delivered?.second)
        assertNull(registry.takePendingTask("engine1"))
    }

    @Test
    fun `clearEngine removes pending tasks and falls back activeEngine to remaining engine`() {
        val registry = EngineChannelRegistry<String, String>()
        registry.init("engine1", "channel1")
        registry.init("engine2", "channel2")
        assertEquals("engine2", registry.currentActiveEngine())

        val orphanTask = FlutterCallTask("handlePushLink", null, noopCallback)
        assertNull(registry.resolveOrQueue("engine2", orphanTask))

        registry.clearEngine("engine2")
        assertEquals("engine1", registry.currentActiveEngine())
        assertNull(registry.markReadyAndTakePending("engine1"))
    }

    @Test
    fun `concurrent access across multiple threads completes without race failure`() {
        val registry = EngineChannelRegistry<String, String>()
        val pool = Executors.newFixedThreadPool(4)
        val latch = CountDownLatch(4)
        val failure = AtomicReference<Throwable?>(null)

        repeat(4) { worker ->
            pool.submit {
                try {
                    val engine = "engine-$worker"
                    val channel = "channel-$worker"
                    for (step in 0 until 200) {
                        val task = FlutterCallTask("m$step", mapOf("step" to step), noopCallback)
                        registry.resolveOrQueue(if (step % 2 == 0) engine else null, task)
                        registry.init(engine, channel)
                        registry.setActiveEngine(engine)
                        registry.markReadyAndTakePending(engine)
                        registry.takePendingTask(null)
                        if (step % 5 == 0) registry.clearEngine(engine)
                    }
                } catch (t: Throwable) {
                    failure.compareAndSet(null, t)
                } finally {
                    latch.countDown()
                }
            }
        }

        assertTrue(latch.await(10, TimeUnit.SECONDS))
        pool.shutdownNow()
        assertNull(failure.get())
    }
}
