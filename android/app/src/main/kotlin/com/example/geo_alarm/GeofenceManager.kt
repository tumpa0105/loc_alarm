package com.example.geo_alarm

import android.Manifest
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.app.ActivityCompat
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingClient
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices

class GeofenceManager(private val context: Context) {
    
    private val geofencingClient: GeofencingClient = LocationServices.getGeofencingClient(context)
    private val TAG = "GeofenceManager"
    
    // Store active geofences
    private val activeGeofences = mutableMapOf<String, GeofenceData>()
    
    data class GeofenceData(
        val id: String,
        val latitude: Double,
        val longitude: Double,
        val radius: Float,
        val alarmId: String,
        val alarmName: String
    )
    
    // Create a PendingIntent for geofence transitions
    private val geofencePendingIntent: PendingIntent by lazy {
        val intent = Intent(context, GeofenceBroadcastReceiver::class.java)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        PendingIntent.getBroadcast(context, 0, intent, flags)
    }
    
    /**
     * Add a geofence with the specified parameters
     */
    fun addGeofence(
        id: String,
        latitude: Double,
        longitude: Double,
        radius: Float,
        alarmId: String,
        alarmName: String,
        onSuccess: () -> Unit,
        onError: (String) -> Unit
    ) {
        // Check permissions
        if (!hasLocationPermissions()) {
            onError("Location permissions not granted")
            return
        }
        
        // Create geofence
        val geofence = Geofence.Builder()
            .setRequestId(id)
            .setCircularRegion(latitude, longitude, radius)
            .setExpirationDuration(Geofence.NEVER_EXPIRE)
            .setTransitionTypes(Geofence.GEOFENCE_TRANSITION_ENTER or Geofence.GEOFENCE_TRANSITION_EXIT)
            .build()
        
        // Create geofencing request
        val geofencingRequest = GeofencingRequest.Builder()
            .setInitialTrigger(GeofencingRequest.INITIAL_TRIGGER_ENTER)
            .addGeofence(geofence)
            .build()
        
        // Add geofence
        try {
            geofencingClient.addGeofences(geofencingRequest, geofencePendingIntent).run {
                addOnSuccessListener {
                    Log.d(TAG, "Geofence added successfully: $id")
                    activeGeofences[id] = GeofenceData(id, latitude, longitude, radius, alarmId, alarmName)
                    
                    // Start foreground service to keep geofencing active
                    startForegroundService(alarmName)
                    onSuccess()
                }
                addOnFailureListener { exception ->
                    val errorMsg = "Failed to add geofence: ${exception.message}"
                    Log.e(TAG, errorMsg, exception)
                    onError(errorMsg)
                }
            }
        } catch (e: SecurityException) {
            onError("Security exception: ${e.message}")
        }
    }
    
    /**
     * Remove a specific geofence
     */
    fun removeGeofence(id: String, onSuccess: () -> Unit, onError: (String) -> Unit) {
        geofencingClient.removeGeofences(listOf(id)).run {
            addOnSuccessListener {
                Log.d(TAG, "Geofence removed successfully: $id")
                activeGeofences.remove(id)
                
                // Stop foreground service if no more geofences
                if (activeGeofences.isEmpty()) {
                    stopForegroundService()
                }
                onSuccess()
            }
            addOnFailureListener { exception ->
                val errorMsg = "Failed to remove geofence: ${exception.message}"
                Log.e(TAG, errorMsg, exception)
                onError(errorMsg)
            }
        }
    }
    
    /**
     * Remove all geofences
     */
    fun removeAllGeofences(onSuccess: () -> Unit, onError: (String) -> Unit) {
        geofencingClient.removeGeofences(geofencePendingIntent).run {
            addOnSuccessListener {
                Log.d(TAG, "All geofences removed successfully")
                activeGeofences.clear()
                stopForegroundService()
                onSuccess()
            }
            addOnFailureListener { exception ->
                val errorMsg = "Failed to remove all geofences: ${exception.message}"
                Log.e(TAG, errorMsg, exception)
                onError(errorMsg)
            }
        }
    }
    
    /**
     * Get active geofence count
     */
    fun getActiveGeofenceCount(): Int {
        return activeGeofences.size
    }
    
    /**
     * Get geofence data by ID
     */
    fun getGeofenceData(id: String): GeofenceData? {
        return activeGeofences[id]
    }
    
    /**
     * Check if location permissions are granted
     */
    private fun hasLocationPermissions(): Boolean {
        val fineLocation = ActivityCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        
        val backgroundLocation = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ActivityCompat.checkSelfPermission(
                context,
                Manifest.permission.ACCESS_BACKGROUND_LOCATION
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true // Not required for Android < 10
        }
        
        return fineLocation && backgroundLocation
    }
    
    /**
     * Start foreground service
     */
    private fun startForegroundService(alarmName: String) {
        val intent = Intent(context, GeofenceForegroundService::class.java).apply {
            putExtra("alarm_name", alarmName)
            putExtra("geofence_count", activeGeofences.size)
        }
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent)
        } else {
            context.startService(intent)
        }
    }
    
    /**
     * Stop foreground service
     */
    private fun stopForegroundService() {
        val intent = Intent(context, GeofenceForegroundService::class.java)
        context.stopService(intent)
    }
}
