package com.smartinventory.smart_inventory

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.location.Location
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Base64
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.math.max

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.smartinventory/device_features"
        private const val CONNECTIVITY_EVENTS_CHANNEL = "com.smartinventory/connectivity_events"
        private const val NOTIF_CHANNEL_ID = "smart_inventory_alerts"
        private const val REQ_CAMERA = 4001
        private const val REQ_LOCATION = 4002
        private const val REQ_NOTIF = 4003
        private const val REQ_GALLERY = 4004
        private const val MAX_IMAGE_DIM = 1024
    }

    private var pendingCameraResult: MethodChannel.Result? = null
    private var pendingGalleryResult: MethodChannel.Result? = null
    private var pendingLocationResult: MethodChannel.Result? = null
    private var pendingNotifTitle: String? = null
    private var pendingNotifBody: String? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var activeNetworkCallback: ConnectivityManager.NetworkCallback? = null
    private var activeEventSink: EventChannel.EventSink? = null
    private var lastEmittedOnline: Boolean? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ensureNotificationChannel()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isNetworkConnected" -> result.success(isNetworkConnected())
                    "getCurrentLocation" -> handleLocationRequest(result)
                    "showLocalNotification" -> {
                        val title = call.argument<String>("title") ?: "Smart Inventory"
                        val body = call.argument<String>("body") ?: ""
                        result.success(showLocalNotification(title, body))
                    }
                    "capturePhotoBase64" -> handleCameraCapture(result)
                    "pickImageFromGalleryBase64" -> handleGalleryPick(result)
                    else -> result.notImplemented()
                }
            }

        // DEF-02: Continuous Android ConnectivityManager.NetworkCallback stream
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CONNECTIVITY_EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (events == null) return
                    unregisterNetworkCallback()
                    activeEventSink = events
                    lastEmittedOnline = null
                    emitConnectivityIfChanged(events, isNetworkConnected())
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
                    val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                    val callback = object : ConnectivityManager.NetworkCallback() {
                        override fun onAvailable(network: Network) {
                            emitConnectivityIfChanged(events, isNetworkConnected())
                        }

                        override fun onLost(network: Network) {
                            // Android ConnectivityManager can still return the departing network from
                            // cm.activeNetwork briefly during onLost(); exclude it immediately and
                            // re-verify once network teardown settles.
                            emitConnectivityIfChanged(
                                events,
                                isNetworkConnected(excludingNetwork = network)
                            )
                            mainHandler.postDelayed({
                                emitConnectivityIfChanged(events, isNetworkConnected())
                            }, 300)
                        }

                        override fun onUnavailable() {
                            emitConnectivityIfChanged(events, false)
                        }

                        override fun onCapabilitiesChanged(
                            network: Network,
                            networkCapabilities: NetworkCapabilities
                        ) {
                            emitConnectivityIfChanged(
                                events,
                                networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                            )
                        }
                    }
                    try {
                        cm.registerDefaultNetworkCallback(callback)
                        activeNetworkCallback = callback
                    } catch (_: Exception) {
                        // Fallback gracefully if platform disallows callback registration
                    }
                }

                override fun onCancel(arguments: Any?) {
                    unregisterNetworkCallback()
                }
            })
    }

    private fun emitConnectivityIfChanged(events: EventChannel.EventSink, online: Boolean) {
        mainHandler.post {
            if (activeEventSink === events && lastEmittedOnline != online) {
                lastEmittedOnline = online
                events.success(online)
            }
        }
    }

    private fun unregisterNetworkCallback() {
        activeEventSink = null
        lastEmittedOnline = null
        val cb = activeNetworkCallback ?: return
        activeNetworkCallback = null
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            cm.unregisterNetworkCallback(cb)
        } catch (_: Exception) {
            // Already unregistered
        }
    }

    override fun onDestroy() {
        unregisterNetworkCallback()
        super.onDestroy()
    }

    private fun isNetworkConnected(excludingNetwork: Network? = null): Boolean {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val network = cm.activeNetwork ?: return false
        if (excludingNetwork != null && network == excludingNetwork) return false
        val caps = cm.getNetworkCapabilities(network) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    private fun handleLocationRequest(result: MethodChannel.Result) {
        val fineGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarseGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        if (!fineGranted && !coarseGranted) {
            if (pendingLocationResult != null) {
                result.success(null)
                return
            }
            pendingLocationResult = result
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ),
                REQ_LOCATION
            )
            return
        }
        deliverCurrentOrLastLocation(result)
    }

    private fun locationToMap(loc: Location): Map<String, Any> = mapOf(
        "latitude" to loc.latitude,
        "longitude" to loc.longitude,
        "provider" to (loc.provider ?: "android")
    )

    @Suppress("MissingPermission")
    private fun deliverCurrentOrLastLocation(result: MethodChannel.Result) {
        try {
            val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
            val providers = lm.getProviders(true)
            var bestLast: Location? = null
            for (provider in providers) {
                val loc = lm.getLastKnownLocation(provider) ?: continue
                if (bestLast == null || loc.time > bestLast.time) {
                    bestLast = loc
                }
            }

            // If we have a recent (< 2 min) fix, return it immediately for crisp UX.
            val nowMs = System.currentTimeMillis()
            val ageMs = if (bestLast != null) nowMs - bestLast.time else Long.MAX_VALUE
            if (bestLast != null && ageMs >= 0L && ageMs <= 120_000L) {
                result.success(locationToMap(bestLast))
                return
            }

            // On API 30+, request an active single fix (works with emulator `adb emu geo fix` & real GPS).
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val preferredProvider = when {
                    lm.isProviderEnabled(LocationManager.GPS_PROVIDER) -> LocationManager.GPS_PROVIDER
                    lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
                    providers.isNotEmpty() -> providers.first()
                    else -> null
                }
                if (preferredProvider != null) {
                    val cancelSignal = CancellationSignal()
                    var replied = false
                    val timeoutRunnable = Runnable {
                        if (!replied) {
                            replied = true
                            cancelSignal.cancel()
                            if (bestLast != null) {
                                result.success(locationToMap(bestLast))
                            } else {
                                result.success(null)
                            }
                        }
                    }
                    mainHandler.postDelayed(timeoutRunnable, 4000L)
                    lm.getCurrentLocation(preferredProvider, cancelSignal, mainExecutor) { freshLoc ->
                        mainHandler.removeCallbacks(timeoutRunnable)
                        if (!replied) {
                            replied = true
                            val chosen = freshLoc ?: bestLast
                            if (chosen != null) {
                                result.success(locationToMap(chosen))
                            } else {
                                result.success(null)
                            }
                        }
                    }
                    return
                }
            }

            if (bestLast != null) {
                result.success(locationToMap(bestLast))
            } else {
                result.success(null)
            }
        } catch (e: Exception) {
            result.error("LOCATION_ERROR", e.message, null)
        }
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                NOTIF_CHANNEL_ID,
                "Smart Inventory Alerts",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Low-stock, batch expiry, approval, and sync notifications"
            }
            manager.createNotificationChannel(channel)
        }
    }

    private fun showLocalNotification(title: String, body: String): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                pendingNotifTitle = title
                pendingNotifBody = body
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    REQ_NOTIF
                )
                return false
            }
        }
        postAndroidNotification(title, body)
        return true
    }

    private fun postAndroidNotification(title: String, body: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val notification = NotificationCompat.Builder(this, NOTIF_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .build()
        manager.notify((System.currentTimeMillis() % Int.MAX_VALUE).toInt(), notification)
    }

    private fun handleCameraCapture(result: MethodChannel.Result) {
        if (pendingCameraResult != null) {
            result.success(null)
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CAMERA
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            pendingCameraResult = result
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), REQ_CAMERA)
            return
        }
        launchCameraIntent(result)
    }

    @Suppress("DEPRECATION")
    private fun launchCameraIntent(result: MethodChannel.Result) {
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
        if (intent.resolveActivity(packageManager) == null) {
            result.success(null)
            return
        }
        pendingCameraResult = result
        startActivityForResult(intent, REQ_CAMERA)
    }

    @Suppress("DEPRECATION")
    private fun handleGalleryPick(result: MethodChannel.Result) {
        if (pendingGalleryResult != null) {
            result.success(null)
            return
        }
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Intent(MediaStore.ACTION_PICK_IMAGES).apply {
                type = "image/*"
            }
        } else {
            Intent(Intent.ACTION_GET_CONTENT).apply {
                type = "image/*"
                addCategory(Intent.CATEGORY_OPENABLE)
            }
        }
        val chooser = if (intent.resolveActivity(packageManager) != null) {
            intent
        } else {
            Intent(Intent.ACTION_GET_CONTENT).apply {
                type = "image/*"
                addCategory(Intent.CATEGORY_OPENABLE)
            }
        }
        if (chooser.resolveActivity(packageManager) == null) {
            result.success(null)
            return
        }
        pendingGalleryResult = result
        startActivityForResult(chooser, REQ_GALLERY)
    }

    private fun decodeScaledJpegBase64(uri: Uri): String? {
        return try {
            val boundsOpts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, boundsOpts)
            }
            val origW = boundsOpts.outWidth
            val origH = boundsOpts.outHeight
            if (origW <= 0 || origH <= 0) return null

            var sampleSize = 1
            while (max(origW / sampleSize, origH / sampleSize) > MAX_IMAGE_DIM) {
                sampleSize *= 2
            }
            val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sampleSize }
            val bitmap = contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, decodeOpts)
            } ?: return null

            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
            bitmap.recycle()
            Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
        } catch (_: Exception) {
            null
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_CAMERA && pendingCameraResult != null) {
            val cb = pendingCameraResult
            pendingCameraResult = null
            if (resultCode == Activity.RESULT_OK) {
                val bitmap = data?.extras?.get("data") as? Bitmap
                if (bitmap != null) {
                    val stream = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 85, stream)
                    cb?.success(Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP))
                    return
                }
            }
            cb?.success(null)
            return
        }
        if (requestCode == REQ_GALLERY && pendingGalleryResult != null) {
            val cb = pendingGalleryResult
            pendingGalleryResult = null
            if (resultCode == Activity.RESULT_OK) {
                val uri = data?.data
                if (uri != null) {
                    cb?.success(decodeScaledJpegBase64(uri))
                    return
                }
            }
            cb?.success(null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        when (requestCode) {
            REQ_LOCATION -> {
                val cb = pendingLocationResult
                pendingLocationResult = null
                if (cb != null) {
                    if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
                        deliverCurrentOrLastLocation(cb)
                    } else {
                        cb.success(null)
                    }
                }
            }
            REQ_CAMERA -> {
                val cb = pendingCameraResult
                pendingCameraResult = null
                if (cb != null) {
                    if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
                        launchCameraIntent(cb)
                    } else {
                        cb.success(null)
                    }
                }
            }
            REQ_NOTIF -> {
                val title = pendingNotifTitle
                val body = pendingNotifBody
                pendingNotifTitle = null
                pendingNotifBody = null
                if (title != null && body != null && grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
                    postAndroidNotification(title, body)
                }
            }
        }
    }
}
