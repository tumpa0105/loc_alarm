package com.example.geo_alarm

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    
    private val CHANNEL = "com.example.geo_alarm/geofence"
    private val TAG = "MainActivity"
    private val LOCATION_PERMISSION_REQUEST_CODE = 1000
    private lateinit var geofenceManager: GeofenceManager
    private var pendingResult: MethodChannel.Result? = null
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Initialize geofence manager
        geofenceManager = GeofenceManager(applicationContext)
        
        // Set up method channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startGeofence" -> {
                    val id = call.argument<String>("id")
                    val latitude = call.argument<Double>("latitude")
                    val longitude = call.argument<Double>("longitude")
                    val radius = call.argument<Double>("radius")
                    val alarmId = call.argument<String>("alarmId")
                    val alarmName = call.argument<String>("alarmName")
                    
                    if (id != null && latitude != null && longitude != null && radius != null) {
                        startGeofence(id, latitude, longitude, radius.toFloat(), 
                            alarmId ?: id, alarmName ?: "Geo Alarm", result)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing required arguments", null)
                    }
                }
                
                "stopGeofence" -> {
                    val id = call.argument<String>("id")
                    if (id != null) {
                        stopGeofence(id, result)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing geofence id", null)
                    }
                }
                
                "stopAllGeofences" -> {
                    stopAllGeofences(result)
                }
                
                "stopBackgroundAlarm" -> {
                    // Stop the background alarm sound
                    GeofenceBroadcastReceiver.stopBackgroundAlarm()
                    result.success(true)
                }
                
                "getActiveGeofenceCount" -> {
                    val count = geofenceManager.getActiveGeofenceCount()
                    result.success(count)
                }
                
                "checkPermissions" -> {
                    val hasPermissions = checkLocationPermissions()
                    result.success(hasPermissions)
                }
                
                "requestPermissions" -> {
                    pendingResult = result
                    requestLocationPermissions()
                }
                
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Handle geofence event from notification
        handleGeofenceIntent(intent)
    }
    
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleGeofenceIntent(intent)
    }
    
    /**
     * Handle geofence event from intent
     */
    private fun handleGeofenceIntent(intent: Intent?) {
        if (intent?.getBooleanExtra("geofence_triggered", false) == true) {
            val geofenceId = intent.getStringExtra("geofence_id")
            val alarmId = intent.getStringExtra("alarm_id")
            val alarmName = intent.getStringExtra("alarm_name")
            val isEntering = intent.getBooleanExtra("is_entering", true)
            
            Log.d(TAG, "Geofence event received: $geofenceId, entering: $isEntering")
            
            // Notify Flutter about the event
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                MethodChannel(messenger, CHANNEL).invokeMethod("onGeofenceEvent", mapOf(
                    "geofenceId" to geofenceId,
                    "alarmId" to alarmId,
                    "alarmName" to alarmName,
                    "isEntering" to isEntering,
                    "timestamp" to System.currentTimeMillis()
                ))
            }
        }
    }
    
    /**
     * Start a geofence
     */
    private fun startGeofence(
        id: String,
        latitude: Double,
        longitude: Double,
        radius: Float,
        alarmId: String,
        alarmName: String,
        result: MethodChannel.Result
    ) {
        if (!checkLocationPermissions()) {
            result.error("PERMISSION_DENIED", "Location permissions not granted", null)
            return
        }
        
        // Store geofence data in SharedPreferences
        val prefs = applicationContext.getSharedPreferences("geofence_data", MODE_PRIVATE)
        prefs.edit().apply {
            putString("${id}_alarm_id", alarmId)
            putString("${id}_name", alarmName)
            putFloat("${id}_latitude", latitude.toFloat())
            putFloat("${id}_longitude", longitude.toFloat())
            putFloat("${id}_radius", radius)
            apply()
        }
        
        geofenceManager.addGeofence(
            id = id,
            latitude = latitude,
            longitude = longitude,
            radius = radius,
            alarmId = alarmId,
            alarmName = alarmName,
            onSuccess = {
                Log.d(TAG, "Geofence started successfully: $id")
                result.success(true)
            },
            onError = { error ->
                Log.e(TAG, "Failed to start geofence: $error")
                result.error("GEOFENCE_ERROR", error, null)
            }
        )
    }
    
    /**
     * Stop a geofence
     */
    private fun stopGeofence(id: String, result: MethodChannel.Result) {
        geofenceManager.removeGeofence(
            id = id,
            onSuccess = {
                Log.d(TAG, "Geofence stopped successfully: $id")
                
                // Remove geofence data
                val prefs = applicationContext.getSharedPreferences("geofence_data", MODE_PRIVATE)
                prefs.edit().apply {
                    remove("${id}_alarm_id")
                    remove("${id}_name")
                    remove("${id}_latitude")
                    remove("${id}_longitude")
                    remove("${id}_radius")
                    apply()
                }
                
                result.success(true)
            },
            onError = { error ->
                Log.e(TAG, "Failed to stop geofence: $error")
                result.error("GEOFENCE_ERROR", error, null)
            }
        )
    }
    
    /**
     * Stop all geofences
     */
    private fun stopAllGeofences(result: MethodChannel.Result) {
        geofenceManager.removeAllGeofences(
            onSuccess = {
                Log.d(TAG, "All geofences stopped successfully")
                
                // Clear all geofence data
                val prefs = applicationContext.getSharedPreferences("geofence_data", MODE_PRIVATE)
                prefs.edit().clear().apply()
                
                result.success(true)
            },
            onError = { error ->
                Log.e(TAG, "Failed to stop all geofences: $error")
                result.error("GEOFENCE_ERROR", error, null)
            }
        )
    }
    
    /**
     * Check if location permissions are granted
     */
    private fun checkLocationPermissions(): Boolean {
        val fineLocation = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        
        val backgroundLocation = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.ACCESS_BACKGROUND_LOCATION
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        
        return fineLocation && backgroundLocation
    }
    
    /**
     * Request location permissions
     */
    private fun requestLocationPermissions() {
        val permissions = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
                Manifest.permission.ACCESS_BACKGROUND_LOCATION
            )
        } else {
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            )
        }
        
        ActivityCompat.requestPermissions(
            this,
            permissions,
            LOCATION_PERMISSION_REQUEST_CODE
        )
    }
    
    /**
     * Handle permission request result
     */
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        
        if (requestCode == LOCATION_PERMISSION_REQUEST_CODE) {
            val allGranted = grantResults.isNotEmpty() && 
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            
            pendingResult?.success(allGranted)
            pendingResult = null
        }
    }
}
