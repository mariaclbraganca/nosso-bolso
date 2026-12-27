package com.nossabolso.envelope_flutter_v2

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import java.io.File

/// Marca o caminho do passeio enquanto a pessoa anda, mesmo com a tela apagada.
/// Só começa quando ela liga, mostra um aviso o tempo todo e escreve apenas em
/// um arquivo deste celular: nada daqui vai para a internet.
class PasseioServico : Service(), LocationListener {
    companion object {
        private const val AVISO = 7741
        private const val CANAL = "passeio_caminho"
        private const val PRECISAO_MINIMA = 35f
        fun arquivo(c: Context) = File(c.filesDir, "caminho_passeio.txt")
    }

    private val local by lazy { getSystemService(Context.LOCATION_SERVICE) as LocationManager }

    override fun onBind(intent: Intent?): IBinder? = null

    @SuppressLint("MissingPermission")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            if (Build.VERSION.SDK_INT >= 29) startForeground(AVISO, aviso(), ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
            else startForeground(AVISO, aviso())
            local.requestLocationUpdates(LocationManager.GPS_PROVIDER, 3000L, 5f, this)
        } catch (e: Exception) {
            stopSelf()
        }
        return START_NOT_STICKY
    }

    @Suppress("DEPRECATION")
    private fun aviso(): Notification {
        val gerente = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val b = if (Build.VERSION.SDK_INT >= 26) {
            gerente.createNotificationChannel(NotificationChannel(CANAL, "Caminho do passeio", NotificationManager.IMPORTANCE_LOW))
            Notification.Builder(this, CANAL)
        } else Notification.Builder(this)
        val abrir = packageManager.getLaunchIntentForPackage(packageName)?.let {
            android.app.PendingIntent.getActivity(this, 0, it, android.app.PendingIntent.FLAG_IMMUTABLE)
        }
        return b.setContentTitle("Ultrax: marcando o caminho")
            .setContentText("Fica só neste celular. Termina junto com o passeio.")
            .setSmallIcon(applicationInfo.icon).setContentIntent(abrir).setOngoing(true).build()
    }

    override fun onLocationChanged(l: Location) {
        if (l.hasAccuracy() && l.accuracy > PRECISAO_MINIMA) return
        runCatching { arquivo(this).appendText("${l.time},${l.latitude},${l.longitude}\n") }
    }

    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}
    @Deprecated("Celulares antigos ainda chamam")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

    /// Fechou o aplicativo de vez: para de marcar também.
    override fun onTaskRemoved(rootIntent: Intent?) = stopSelf()

    override fun onDestroy() {
        local.removeUpdates(this)
        super.onDestroy()
    }
}
