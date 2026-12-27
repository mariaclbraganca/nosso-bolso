package com.nossabolso.envelope_flutter_v2

import android.app.Notification
import android.content.Intent
import android.os.Bundle
import android.service.notification.StatusBarNotification
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        const val CHANNEL = "com.nossabolso/active_notifications"
    }

    private val cuidar by lazy { CuidarNativo(this) }
    private val passeio by lazy { PasseioNativo(this) }
    private var midia: MidiaNativa? = null

    override fun onDestroy() {
        midia?.soltar()
        midia = null
        super.onDestroy()
    }

    @Deprecated("O Android ainda entrega as respostas das telas por aqui")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!cuidar.voltou(requestCode, resultCode, data)) super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (!passeio.respondeu(requestCode)) super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CuidarNativo.CANAL).setMethodCallHandler(cuidar)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PasseioNativo.CANAL).setMethodCallHandler(passeio)
        midia = MidiaNativa(this, flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory("com.nossabolso/aula", AulaNativa())
        flutterEngine.platformViewsController.registry.registerViewFactory("com.nossabolso/pagina", PaginaNativa(flutterEngine.dartExecutor.binaryMessenger))

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == "getActiveNotifications") {
                result.success(getActiveNotifications())
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getActiveNotifications(): List<Map<String, String?>> {
        val listener = ActiveNotificationBridge.instance
            ?: return emptyList()

        return try {
            listener.activeNotifications?.mapNotNull { sbn ->
                val extras = sbn.notification?.extras ?: return@mapNotNull null
                mapOf(
                    "packageName" to sbn.packageName,
                    "id" to sbn.id.toString(),
                    // Horário em que o Android postou a notificação: dá a identidade
                    // da compra (a mesma notificação relida tem o mesmo horário).
                    "postTime" to sbn.postTime.toString(),
                    "title" to extras.getString(Notification.EXTRA_TITLE),
                    "text" to extras.getCharSequence(Notification.EXTRA_TEXT)?.toString(),
                    "bigText" to extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString(),
                    // tickerText não é bloqueado por vis=PRIVATE — fonte mais
                    // confiável para o Nubank (que oculta text na lock screen).
                    "tickerText" to sbn.notification?.tickerText?.toString(),
                )
            } ?: emptyList()
        } catch (e: Exception) {
            emptyList()
        }
    }
}
