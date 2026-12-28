package com.nossabolso.envelope_flutter_v2

import android.app.Activity
import android.app.KeyguardManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.speech.RecognizerIntent
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/// Voz e arquivos do módulo Cuidar, com as telas do próprio Android:
/// não pede permissão de microfone nem de armazenamento.
class CuidarNativo(private val tela: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CANAL = "com.nossabolso/cuidar"
        private const val OUVIR = 7301
        private const val PDF = 7302
        private const val DESBLOQUEAR = 7303
        private const val TAMANHO_MAXIMO = 15 * 1024 * 1024
    }

    private var espera: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ouvir" -> abrir(OUVIR, result, "Este celular não tem reconhecimento de voz.", Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "pt-BR")
                putExtra(RecognizerIntent.EXTRA_PROMPT, call.argument<String>("convite"))
            })
            "abrirPdf" -> abrir(PDF, result, "Não achei um aplicativo para escolher arquivos.", Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                // Muitos baixados chegam sem o tipo certo e ficariam apagados na lista.
                type = "*/*"
                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/pdf", "application/x-pdf", "application/octet-stream"))
            })
            "desbloquear" -> desbloquear(result)
            "limparFoto" -> {
                val caminho = call.argument<String>("caminho") ?: return result.success(null)
                val lado = call.argument<Int>("lado") ?: 1280
                thread {
                    val b = runCatching { FotoLimpa.fazer(caminho, lado) }.getOrNull()
                    tela.runOnUiThread { result.success(b) }
                }
            }
            else -> result.notImplemented()
        }
    }

    /// A senha ou a digital do próprio celular. Sem bloqueio configurado, libera.
    @Suppress("DEPRECATION")
    private fun desbloquear(result: MethodChannel.Result) {
        val trava = tela.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val pedido = trava.createConfirmDeviceCredentialIntent("Suas fotos", "Confirme que é você.") ?: return result.success(true)
        abrir(DESBLOQUEAR, result, "Não consegui pedir a senha do celular.", pedido)
    }

    private fun abrir(codigo: Int, result: MethodChannel.Result, semApp: String, intencao: Intent) {
        espera?.success(null)
        espera = result
        try {
            tela.startActivityForResult(intencao, codigo)
        } catch (e: ActivityNotFoundException) {
            espera = null
            result.error("sem_app", semApp, null)
        }
    }

    /// Devolve true quando a resposta era deste módulo.
    fun voltou(codigo: Int, resultado: Int, dados: Intent?): Boolean {
        if (codigo != OUVIR && codigo != PDF && codigo != DESBLOQUEAR) return false
        val r = espera ?: return true
        espera = null
        if (codigo == DESBLOQUEAR) {
            r.success(resultado == Activity.RESULT_OK)
            return true
        }
        if (resultado != Activity.RESULT_OK || dados == null) {
            r.success(null)
        } else if (codigo == OUVIR) {
            r.success(dados.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull())
        } else {
            lerPdf(dados, r)
        }
        return true
    }

    private fun lerPdf(dados: Intent, r: MethodChannel.Result) {
        val uri = dados.data ?: return r.success(null)
        thread {
            val lido = runCatching {
                tela.contentResolver.openInputStream(uri)!!.use { it.readBytes() }
            }
            tela.runOnUiThread {
                val b = lido.getOrNull()
                when {
                    b == null -> r.error("ler", "Não consegui abrir este arquivo.", null)
                    b.size > TAMANHO_MAXIMO -> r.error("grande", "Este arquivo é grande demais para um laudo.", null)
                    else -> r.success(b)
                }
            }
        }
    }
}
