package com.nossabolso.envelope_flutter_v2

import android.content.Context
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Surface
import io.flutter.view.TextureRegistry

/// Um clipe curto, sem som, desenhado dentro da tela do Flutter. Toca inteiro ou
/// só um trecho; no fim do trecho segura um instante e repete.
class VideoNativo(
    contexto: Context,
    caminho: String,
    private val textura: TextureRegistry.SurfaceTextureEntry,
    private val avisar: (String, Map<String, Any>) -> Unit,
    pronto: (Map<String, Any>) -> Unit,
) {
    private companion object {
        const val PASSO = 40L
        const val SEGURA = 1300L
    }

    private val relogio = Handler(Looper.getMainLooper())
    private val superficie = Surface(textura.surfaceTexture())
    private val tocador: MediaPlayer = abrirAsset(contexto, caminho)
    private var de = 0
    private var ate = 0
    private var velocidade = 1f
    private var esperando = 0L
    private var solto = false
    private var tocando = false

    val id = textura.id()

    init {
        tocador.setSurface(superficie)
        tocador.setVolume(0f, 0f)
        tocador.setOnPreparedListener {
            textura.surfaceTexture().setDefaultBufferSize(it.videoWidth, it.videoHeight)
            ate = it.duration
            it.seekTo(0)
            pronto(mapOf("id" to id, "duracao" to it.duration, "largura" to it.videoWidth, "altura" to it.videoHeight))
        }
        tocador.setOnErrorListener { _, _, _ -> avisar("videoErro", mapOf("id" to id)); true }
        tocador.prepareAsync()
    }

    /// Frações de 0 a 1. Trecho vazio mostra o quadro parado.
    fun tocar(inicio: Double, fim: Double, ritmo: Double) {
        if (solto) return
        de = (inicio * tocador.duration).toInt()
        ate = (fim * tocador.duration).toInt()
        velocidade = ritmo.toFloat()
        esperando = 0
        relogio.removeCallbacks(vigia)
        irPara(de)
        if (ate > de) andar() else pausar()
    }

    private fun irPara(ms: Int) =
        if (Build.VERSION.SDK_INT >= 26) tocador.seekTo(ms.toLong(), MediaPlayer.SEEK_CLOSEST) else tocador.seekTo(ms)

    private fun andar() {
        tocando = true
        tocador.playbackParams = tocador.playbackParams.setSpeed(velocidade)
        tocador.start()
        relogio.removeCallbacks(vigia)
        relogio.postDelayed(vigia, PASSO)
    }

    fun pausar() {
        if (solto) return
        tocando = false
        relogio.removeCallbacks(vigia)
        if (tocador.isPlaying) tocador.pause()
    }

    fun continuar() {
        if (!solto && ate > de && !tocando) andar()
    }

    private val vigia = object : Runnable {
        override fun run() {
            if (solto || !tocando) return
            if (esperando > 0) {
                esperando -= PASSO
                if (esperando <= 0) {
                    irPara(de)
                    tocador.playbackParams = tocador.playbackParams.setSpeed(velocidade)
                    tocador.start()
                }
            } else {
                val agora = tocador.currentPosition
                avisar("videoPos", mapOf("id" to id, "pos" to agora.toDouble() / tocador.duration))
                if (agora >= ate - 20 || !tocador.isPlaying) {
                    if (tocador.isPlaying) tocador.pause()
                    avisar("videoVolta", mapOf("id" to id))
                    // Clipe inteiro emenda; trecho segura para dar tempo de ver.
                    esperando = if (de == 0 && ate >= tocador.duration) PASSO else SEGURA
                }
            }
            relogio.postDelayed(this, PASSO)
        }
    }

    fun soltar() {
        if (solto) return
        solto = true
        relogio.removeCallbacks(vigia)
        tocador.release()
        superficie.release()
        textura.release()
    }
}
