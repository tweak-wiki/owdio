package wiki.tweak.owdio

import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Drives AudioMeterService from `wiki.tweak.owdio/background`.
class BackgroundServicePlugin(private val context: Context) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "wiki.tweak.owdio/background"

        fun registerWith(engine: FlutterEngine, context: Context) {
            val plugin = BackgroundServicePlugin(context)
            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
                .setMethodCallHandler(plugin)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val intent = Intent(context, AudioMeterService::class.java)
                    .putExtra(AudioMeterService.EXTRA_TITLE, call.argument<String>("title"))
                    .putExtra(AudioMeterService.EXTRA_BODY, call.argument<String>("body"))
                context.startForegroundService(intent)
                result.success(null)
            }
            "stop" -> {
                context.stopService(Intent(context, AudioMeterService::class.java))
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
