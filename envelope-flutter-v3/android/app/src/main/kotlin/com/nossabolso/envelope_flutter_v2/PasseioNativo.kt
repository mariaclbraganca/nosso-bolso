package com.nossabolso.envelope_flutter_v2

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/// Liga e desliga a marcação do caminho. A permissão é pedida só nessa hora.
class PasseioNativo(private val tela: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CANAL = "com.nossabolso/passeio"
        private const val PEDIDO = 7310
    }

    private var espera: MethodChannel.Result? = null
    private val pode get() = tela.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pedir" -> if (pode) result.success(ligado()) else {
                espera?.success("nao")
                espera = result
                tela.requestPermissions(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION), PEDIDO)
            }
            "marcar" -> {
                if (call.argument<Boolean>("novo") == true) PasseioServico.arquivo(tela).delete()
                else runCatching { PasseioServico.arquivo(tela).appendText("pausa\n") }
                val i = Intent(tela, PasseioServico::class.java)
                val foi = pode && runCatching { if (Build.VERSION.SDK_INT >= 26) tela.startForegroundService(i) else tela.startService(i) }.isSuccess
                result.success(foi)
            }
            "parar" -> result.success(tela.stopService(Intent(tela, PasseioServico::class.java)))
            "ler" -> result.success(runCatching { PasseioServico.arquivo(tela).readText() }.getOrDefault(""))
            "apagar" -> result.success(PasseioServico.arquivo(tela).delete())
            else -> result.notImplemented()
        }
    }

    /// "sim", "nao" (sem permissão) ou "desligado" (localização desligada no celular).
    private fun ligado(): String {
        val l = tela.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        return if (runCatching { l.isProviderEnabled(LocationManager.GPS_PROVIDER) }.getOrDefault(false)) "sim" else "desligado"
    }

    fun respondeu(codigo: Int): Boolean {
        if (codigo != PEDIDO) return false
        espera?.success(if (pode) ligado() else "nao")
        espera = null
        return true
    }
}
