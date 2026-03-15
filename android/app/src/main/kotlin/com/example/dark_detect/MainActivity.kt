package com.example.dark_detect

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity(), SensorEventListener {

    private val METHOD_CHANNEL = "auto_torch/method"
    private val EVENT_CHANNEL = "auto_torch/events"

    private lateinit var sensorManager: SensorManager
    private var lightSensor: Sensor? = null

    private lateinit var cameraManager: CameraManager
    private var cameraId: String? = null

    private var eventSink: EventChannel.EventSink? = null

    private var isMonitoring = false
    private var isTorchOn = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        lightSensor = sensorManager.getDefaultSensor(Sensor.TYPE_LIGHT)

        cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
        cameraId = getBackCameraWithFlash()

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startMonitoring" -> {
                    if (lightSensor == null) {
                        result.error("NO_SENSOR", "Light sensor not available", null)
                    } else if (cameraId == null) {
                        result.error("NO_FLASH", "Flashlight not available", null)
                    } else {
                        startMonitoring()
                        result.success(true)
                    }
                }

                "stopMonitoring" -> {
                    stopMonitoring()
                    result.success(true)
                }

                "isSensorAvailable" -> {
                    result.success(lightSensor != null)
                }

                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }

    private fun startMonitoring() {
        val sensor = lightSensor ?: return

        sensorManager.registerListener(
            this,
            sensor,
            SensorManager.SENSOR_DELAY_NORMAL
        )

        isMonitoring = true

        sendDataToFlutter(
            lux = 0.0,
            status = "Monitoring Started",
            message = "Listening to ambient light sensor"
        )
    }

    private fun stopMonitoring() {
        sensorManager.unregisterListener(this)
        isMonitoring = false

        if (isTorchOn) {
            setTorch(false)
        }

        sendDataToFlutter(
            lux = 0.0,
            status = "Stopped",
            message = "Monitoring stopped"
        )
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (!isMonitoring || event == null) return

        val lux = event.values[0].toDouble()

        if (lux < 10) {
            if (!isTorchOn) {
                setTorch(true)
            }

            sendDataToFlutter(
                lux = lux,
                status = "Dark - Torch ON",
                message = "Dark place detected"
            )
        } else {
            if (isTorchOn) {
                setTorch(false)
            }

            sendDataToFlutter(
                lux = lux,
                status = "Bright - Torch OFF",
                message = "Enough light detected"
            )
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        // Not needed now
    }

    private fun setTorch(turnOn: Boolean) {
        try {
            val id = cameraId ?: return
            cameraManager.setTorchMode(id, turnOn)
            isTorchOn = turnOn
        } catch (e: Exception) {
            sendDataToFlutter(
                lux = 0.0,
                status = "Torch Error",
                message = e.message ?: "Unable to control torch"
            )
        }
    }

    private fun sendDataToFlutter(lux: Double, status: String, message: String) {
        val data = mapOf(
            "lux" to lux,
            "status" to status,
            "message" to message
        )
        eventSink?.success(data)
    }

    private fun getBackCameraWithFlash(): String? {
        return try {
            for (id in cameraManager.cameraIdList) {
                val characteristics = cameraManager.getCameraCharacteristics(id)
                val hasFlash = characteristics.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
                val lensFacing = characteristics.get(CameraCharacteristics.LENS_FACING)

                if (hasFlash && lensFacing == CameraCharacteristics.LENS_FACING_BACK) {
                    return id
                }
            }
            null
        } catch (e: Exception) {
            null
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        sensorManager.unregisterListener(this)

        if (isTorchOn) {
            setTorch(false)
        }
    }
}