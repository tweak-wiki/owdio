package wiki.tweak.owdio

import android.bluetooth.BluetoothHeadset
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Assumes BLUETOOTH_CONNECT is granted via the permission flow (human checklist).
class AudioRoutePlugin(private val context: Context) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private var eventSink: EventChannel.EventSink? = null
    private var receiver: BroadcastReceiver? = null

    companion object {
        const val METHOD_CHANNEL = "wiki.tweak.owdio/audio_route"
        const val EVENT_CHANNEL = "wiki.tweak.owdio/audio_route_events"

        fun registerWith(engine: FlutterEngine, context: Context) {
            val plugin = AudioRoutePlugin(context)
            MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(plugin)
            EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(plugin)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "availableDevices" -> result.success(audioManager.availableCommunicationDevices.map(::toMap))
            "activeDevice" -> result.success(audioManager.communicationDevice?.let(::toMap))
            "selectBluetooth" -> result.success(selectBluetooth())
            "clearRouting" -> {
                audioManager.clearCommunicationDevice()
                audioManager.mode = AudioManager.MODE_NORMAL
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun selectBluetooth(): Boolean {
        val device = audioManager.availableCommunicationDevices.firstOrNull { isBluetooth(it) }
            ?: return false
        audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
        return audioManager.setCommunicationDevice(device)
    }

    private fun toMap(device: AudioDeviceInfo): Map<String, String> =
        mapOf("name" to device.productName.toString(), "type" to label(device))

    private fun isBluetooth(device: AudioDeviceInfo): Boolean =
        device.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
            device.type == AudioDeviceInfo.TYPE_BLE_HEADSET

    private fun label(device: AudioDeviceInfo): String = when (device.type) {
        AudioDeviceInfo.TYPE_BLUETOOTH_SCO, AudioDeviceInfo.TYPE_BLE_HEADSET -> "bluetooth"
        AudioDeviceInfo.TYPE_WIRED_HEADSET, AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_USB_HEADSET, AudioDeviceInfo.TYPE_USB_DEVICE -> "wired"
        AudioDeviceInfo.TYPE_BUILTIN_MIC -> "builtin"
        else -> "unknown"
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                eventSink?.success("changed")
            }
        }
        this.receiver = receiver
        val filter = IntentFilter(BluetoothHeadset.ACTION_CONNECTION_STATE_CHANGED)
        filter.addAction(AudioManager.ACTION_HEADSET_PLUG)
        // API 33+ requires an explicit export flag for context receivers.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(receiver, filter)
        }
    }

    override fun onCancel(arguments: Any?) {
        receiver?.let { context.unregisterReceiver(it) }
        receiver = null
        eventSink = null
    }
}
