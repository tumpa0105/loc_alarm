package com.example.geo_alarm

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingEvent

class GeofenceBroadcastReceiver : BroadcastReceiver() {
    
    private val TAG = "GeofenceReceiver"
    private val CHANNEL_ID = "geofence_alarm_channel"
    private val NOTIFICATION_ID_BASE = 2000
    
    companion object {
        private var mediaPlayer: MediaPlayer? = null
        private var wakeLock: PowerManager.WakeLock? = null
        
        /**
         * Stop background alarm (called from Flutter)
         */
        fun stopBackgroundAlarm() {
            try {
                mediaPlayer?.apply {
                    if (isPlaying) {
                        stop()
                    }
                    release()
                }
                mediaPlayer = null
                
                wakeLock?.apply {
                    if (isHeld) {
                        release()
                    }
                }
                wakeLock = null
                
                Log.d("GeofenceReceiver", "Background alarm stopped from Flutter")
            } catch (e: Exception) {
                Log.e("GeofenceReceiver", "Failed to stop background alarm: ${e.message}")
            }
        }
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "Geofence broadcast received")
        
        val geofencingEvent = GeofencingEvent.fromIntent(intent)
        if (geofencingEvent == null) {
            Log.e(TAG, "Geofencing event is null")
            return
        }
        
        if (geofencingEvent.hasError()) {
            Log.e(TAG, "Geofencing error: ${geofencingEvent.errorCode}")
            return
        }
        
        // Get the transition type
        val geofenceTransition = geofencingEvent.geofenceTransition
        
        // Get the geofences that were triggered
        val triggeringGeofences = geofencingEvent.triggeringGeofences
        
        if (triggeringGeofences == null) {
            Log.e(TAG, "No triggering geofences found")
            return
        }
        
        when (geofenceTransition) {
            Geofence.GEOFENCE_TRANSITION_ENTER -> {
                Log.d(TAG, "Geofence entered")
                for (geofence in triggeringGeofences) {
                    handleGeofenceEnter(context, geofence)
                }
            }
            Geofence.GEOFENCE_TRANSITION_EXIT -> {
                Log.d(TAG, "Geofence exited")
                for (geofence in triggeringGeofences) {
                    handleGeofenceExit(context, geofence)
                }
            }
            else -> {
                Log.e(TAG, "Unknown geofence transition: $geofenceTransition")
            }
        }
    }
    
    /**
     * Handle geofence enter event
     */
    private fun handleGeofenceEnter(context: Context, geofence: Geofence) {
        val geofenceId = geofence.requestId
        Log.d(TAG, "Entered geofence: $geofenceId")
        
        // Acquire wake lock to keep device awake
        acquireWakeLock(context)
        
        // Get geofence data
        val prefs = context.getSharedPreferences("geofence_data", Context.MODE_PRIVATE)
        val alarmName = prefs.getString("${geofenceId}_name", "Geo Alarm")
        val alarmId = prefs.getString("${geofenceId}_alarm_id", geofenceId)
        
        // Play alarm sound immediately
        playAlarmSound(context)
        
        // Show full-screen alarm notification
        showAlarmNotification(context, geofenceId, alarmName ?: "Geo Alarm", true)
        
        // Launch the app
        launchApp(context, geofenceId, alarmId, alarmName)
    }
    
    /**
     * Handle geofence exit event
     */
    private fun handleGeofenceExit(context: Context, geofence: Geofence) {
        val geofenceId = geofence.requestId
        Log.d(TAG, "Exited geofence: $geofenceId")
        
        // Get geofence data
        val prefs = context.getSharedPreferences("geofence_data", Context.MODE_PRIVATE)
        val alarmName = prefs.getString("${geofenceId}_name", "Geo Alarm")
        val alarmId = prefs.getString("${geofenceId}_alarm_id", geofenceId)
        
        // Optionally handle exit (e.g., cancel alarm)
        // For now, just log and notify
        notifyFlutterApp(context, geofenceId, alarmId, alarmName, false)
    }
    
    /**
     * Acquire wake lock to keep device awake
     */
    private fun acquireWakeLock(context: Context) {
        try {
            val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = powerManager.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK or 
                PowerManager.ACQUIRE_CAUSES_WAKEUP or
                PowerManager.ON_AFTER_RELEASE,
                "GeoAlarm::WakeLock"
            ).apply {
                acquire(5 * 60 * 1000L) // 5 minutes
            }
            Log.d(TAG, "Wake lock acquired")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to acquire wake lock: ${e.message}")
        }
    }
    
    /**
     * Play alarm sound using MediaPlayer
     */
    private fun playAlarmSound(context: Context) {
        try {
            // Stop any existing alarm sound
            stopAlarmSound()
            
            // Get alarm sound URI
            val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            
            // Create and configure MediaPlayer
            mediaPlayer = MediaPlayer().apply {
                setDataSource(context, alarmUri)
                
                val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                } else {
                    @Suppress("DEPRECATION")
                    setAudioStreamType(AudioManager.STREAM_ALARM)
                }
                
                isLooping = true
                setVolume(1.0f, 1.0f)
                prepare()
                start()
                
                Log.d(TAG, "Alarm sound started playing")
            }
            
            // Auto-stop after 5 minutes
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                stopAlarmSound()
                releaseWakeLock()
            }, 5 * 60 * 1000L)
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to play alarm sound: ${e.message}")
        }
    }
    
    /**
     * Stop alarm sound
     */
    private fun stopAlarmSound() {
        try {
            mediaPlayer?.apply {
                if (isPlaying) {
                    stop()
                }
                release()
            }
            mediaPlayer = null
            Log.d(TAG, "Alarm sound stopped")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to stop alarm sound: ${e.message}")
        }
    }
    
    /**
     * Release wake lock
     */
    private fun releaseWakeLock() {
        try {
            wakeLock?.apply {
                if (isHeld) {
                    release()
                }
            }
            wakeLock = null
            Log.d(TAG, "Wake lock released")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to release wake lock: ${e.message}")
        }
    }
    
    /**
     * Show alarm notification with full-screen intent
     */
    private fun showAlarmNotification(
        context: Context,
        geofenceId: String,
        alarmName: String,
        isEntering: Boolean
    ) {
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        
        // Create notification channel for Android 8.0+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Geo Alarm Notifications",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications for geo-based alarms"
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 1000, 500, 1000)
                setBypassDnd(true)
            }
            notificationManager.createNotificationChannel(channel)
        }
        
        // Create full-screen intent to launch the app
        val fullScreenIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("geofence_triggered", true)
            putExtra("geofence_id", geofenceId)
            putExtra("alarm_name", alarmName)
        }
        
        val fullScreenPendingIntent = PendingIntent.getActivity(
            context,
            geofenceId.hashCode(),
            fullScreenIntent,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
        )
        
        // Build notification with full-screen intent
        val title = "🚨 Geo Alarm!"
        val text = "You've arrived at: $alarmName"
        
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(text)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setAutoCancel(false)
            .setOngoing(true)
            .setContentIntent(fullScreenPendingIntent)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .setVibrate(longArrayOf(0, 1000, 500, 1000, 500, 1000))
            .build()
        
        // Show notification
        val notificationId = NOTIFICATION_ID_BASE + geofenceId.hashCode()
        notificationManager.notify(notificationId, notification)
        
        Log.d(TAG, "Alarm notification shown with full-screen intent")
    }
    
    /**
     * Launch the app
     */
    private fun launchApp(
        context: Context,
        geofenceId: String,
        alarmId: String?,
        alarmName: String?
    ) {
        try {
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("geofence_triggered", true)
                putExtra("geofence_id", geofenceId)
                putExtra("alarm_id", alarmId)
                putExtra("alarm_name", alarmName)
            }
            context.startActivity(launchIntent)
            Log.d(TAG, "App launched successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to launch app: ${e.message}")
        }
    }
    
    /**
     * Notify Flutter app about geofence event
     */
    private fun notifyFlutterApp(
        context: Context,
        geofenceId: String,
        alarmId: String?,
        alarmName: String?,
        isEnter: Boolean
    ) {
        try {
            // Store the geofence event in SharedPreferences for Flutter to pick up
            val prefs = context.getSharedPreferences("geofence_events", Context.MODE_PRIVATE)
            val editor = prefs.edit()
            editor.putString("last_geofence_id", geofenceId)
            editor.putString("last_alarm_id", alarmId)
            editor.putString("last_alarm_name", alarmName)
            editor.putString("last_event_type", if (isEnter) "ENTER" else "EXIT")
            editor.putLong("last_event_time", System.currentTimeMillis())
            editor.apply()
            Log.d(TAG, "Notified Flutter app about geofence event: $geofenceId - ${if (isEnter) "ENTER" else "EXIT"}")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to notify Flutter app: ${e.message}")
        }
    }
    
}
