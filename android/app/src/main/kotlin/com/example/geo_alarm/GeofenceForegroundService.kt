package com.example.geo_alarm

import android.app.*
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat

class GeofenceForegroundService : Service() {
    
    private val TAG = "GeofenceForegroundService"
    private val CHANNEL_ID = "geofence_service_channel"
    private val NOTIFICATION_ID = 1001
    
    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "GeofenceForegroundService created")
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "GeofenceForegroundService started")
        
        // Get alarm details from intent
        val alarmName = intent?.getStringExtra("alarm_name") ?: "Geo Alarm"
        val geofenceCount = intent?.getIntExtra("geofence_count", 0) ?: 0
        
        // Create notification channel
        createNotificationChannel()
        
        // Build notification
        val notification = buildNotification(alarmName, geofenceCount)
        
        // Start foreground
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, 
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        
        // Return START_STICKY to restart service if killed
        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
    
    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "GeofenceForegroundService destroyed")
    }
    
    /**
     * Create notification channel for Android 8.0+
     */
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Geofence Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps geo-based alarms active in background"
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    /**
     * Build foreground service notification
     */
    private fun buildNotification(alarmName: String, geofenceCount: Int): Notification {
        // Create intent to open the app
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        launchIntent?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
        )
        
        // Build notification content
        val contentText = if (geofenceCount > 0) {
            if (geofenceCount == 1) {
                "Monitoring 1 location"
            } else {
                "Monitoring $geofenceCount locations"
            }
        } else {
            "Location monitoring active"
        }
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("🗺️ Geo Alarm Active")
            .setContentText(contentText)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setShowWhen(false)
            .build()
    }
    
    companion object {
        /**
         * Start the foreground service
         */
        fun start(context: Context, alarmName: String, geofenceCount: Int) {
            val intent = Intent(context, GeofenceForegroundService::class.java).apply {
                putExtra("alarm_name", alarmName)
                putExtra("geofence_count", geofenceCount)
            }
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        /**
         * Stop the foreground service
         */
        fun stop(context: Context) {
            val intent = Intent(context, GeofenceForegroundService::class.java)
            context.stopService(intent)
        }
    }
}
