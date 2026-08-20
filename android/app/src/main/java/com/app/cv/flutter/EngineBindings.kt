package com.app.cv.flutter

import FlutterAppInfoApi
import HostAppInfoApi
import com.app.cv.App
import android.content.Context
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * This interface represents the notifications an EngineBindings may be receiving from the Flutter
 * instance.
 *
 * What methods this interface has depends on the messages that are sent over the EngineBinding's
 * channel in `main.dart`.  Messages that interact with the DataModel are handled automatically
 * by the EngineBindings.
 *
 * @see main.dart for what messages are getting sent from Flutter.
 */
interface EngineBindingsDelegate {
    fun getAppInfoHandler(): HostAppInfoApi
}

class EngineBindings(
    context: Context,
    delegate: EngineBindingsDelegate,
    entrypoint: String,
    initRoute: String,
    useFlutterEngineGroup: Boolean = true
) {
    val engine: FlutterEngine
    val delegate: EngineBindingsDelegate
    var flutterAppInfoApi: FlutterAppInfoApi

    init {
        val app = context.applicationContext as App
        // This has to be lazy to avoid creation before the FlutterEngineGroup.
        val dartEntrypoint =
            DartExecutor.DartEntrypoint(
                FlutterInjector.instance().flutterLoader().findAppBundlePath(), entrypoint
            )
        if (!useFlutterEngineGroup) {
            engine = FlutterEngine(context)
            engine.navigationChannel.setInitialRoute(initRoute)
        } else {
            engine = app.engines.createAndRunEngine(context, dartEntrypoint, initRoute)
        }

        engine.dartExecutor.executeDartEntrypoint(
            dartEntrypoint
        )
        this.delegate = delegate
        HostAppInfoApi.setUp(engine.dartExecutor.binaryMessenger, delegate.getAppInfoHandler())
        flutterAppInfoApi = FlutterAppInfoApi(engine.dartExecutor.binaryMessenger)
    }

    /**
     * This setups the messaging connections on the platform channel and the DataModel.
     */
    fun attach() {

    }

    /**
     * This tears down the messaging connections on the platform channel and the DataModel.
     */
    fun detach() {

    }
}
