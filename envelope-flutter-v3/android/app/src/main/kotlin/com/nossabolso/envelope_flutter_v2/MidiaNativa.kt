package com.nossabolso.envelope_flutter_v2

import android.app.Activity
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/// Vídeo, voz e música das aulas e dos treinos. Tudo toca de dentro do app.
class MidiaNativa(private val tela: Activity, motor: FlutterEngine) : MethodChannel.MethodCallHandler {
    private val canal = MethodChannel(motor.dartExecutor.binaryMessenger, "com.nossabolso/midia")
    private val texturas = motor.renderer
    private val som = SomNativo(tela.applicationContext) { id, ok -> canal.invokeMethod("vozFim", mapOf("id" to id, "ok" to ok)) }
    private val videos = HashMap<Long, VideoNativo>()

    init {
        canal.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "dizer" -> som.dizer(call.argument<Int>("id")!!, call.argument<List<String>>("arquivos")!!)
            "falar" -> som.falar(call.argument<Int>("id")!!, call.argument<String>("texto")!!, call.argument<Double>("ritmo")!!.toFloat())
            "calar" -> som.calar()
            "segurar" -> som.segurar(call.arguments as Boolean)
            "musica" -> som.musica(call.arguments as String?)
            "telaAcesa" -> telaAcesa(call.arguments as Boolean)
            "parar" -> som.parar()
            "abrirVideo" -> return abrirVideo(call.arguments as String, result)
            "tocarVideo" -> video(call)?.tocar(call.argument<Double>("de")!!, call.argument<Double>("ate")!!, call.argument<Double>("ritmo")!!)
            "pausarVideo" -> video(call)?.pausar()
            "continuarVideo" -> video(call)?.continuar()
            "fecharVideo" -> videos.remove(call.argument<Number>("id")!!.toLong())?.soltar()
            else -> return result.notImplemented()
        }
        result.success(null)
    }

    private fun video(call: MethodCall) = videos[call.argument<Number>("id")!!.toLong()]

    private fun abrirVideo(caminho: String, result: MethodChannel.Result) {
        val textura = texturas.createSurfaceTexture()
        var respondeu = false
        try {
            val v = VideoNativo(tela.applicationContext, caminho, textura, { nome, dados ->
                if (nome == "videoErro" && !respondeu) {
                    respondeu = true
                    result.error("video", "Não consegui abrir o vídeo.", null)
                } else canal.invokeMethod(nome, dados)
            }) {
                if (!respondeu) {
                    respondeu = true
                    result.success(it)
                }
            }
            videos[v.id] = v
        } catch (e: Exception) {
            textura.release()
            if (!respondeu) result.error("video", "Não consegui abrir o vídeo.", null)
        }
    }

    private fun telaAcesa(sim: Boolean) {
        val marca = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (sim) tela.window.addFlags(marca) else tela.window.clearFlags(marca)
    }

    fun soltar() {
        videos.values.forEach { it.soltar() }
        videos.clear()
        som.soltar()
        canal.setMethodCallHandler(null)
    }
}
