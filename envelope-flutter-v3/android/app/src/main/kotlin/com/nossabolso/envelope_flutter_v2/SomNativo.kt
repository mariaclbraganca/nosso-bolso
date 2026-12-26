package com.nossabolso.envelope_flutter_v2

import android.content.Context
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.FlutterInjector
import java.util.Locale

/// Abre um arquivo que veio dentro do app.
internal fun abrirAsset(contexto: Context, caminho: String): MediaPlayer {
    val chave = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(caminho)
    return MediaPlayer().apply {
        try {
            contexto.assets.openFd(chave).use { setDataSource(it.fileDescriptor, it.startOffset, it.length) }
        } catch (e: Exception) {
            release()
            throw e
        }
    }
}

/// Voz do Ultrax por cima da música. A música abaixa sozinha enquanto ele fala.
class SomNativo(private val contexto: Context, private val aoAcabar: (Int, Boolean) -> Unit) {
    private companion object {
        const val CHEIA = .5f
        const val BAIXA = .13f
    }

    private val fila = ArrayDeque<String>()
    private val relogio = Handler(Looper.getMainLooper())
    private val audio = contexto.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val foco = AudioManager.OnAudioFocusChangeListener { }
    private var voz: MediaPlayer? = null
    private var numero = 0
    private var musica: MediaPlayer? = null
    private var tocando: String? = null
    private var volume = 0f
    private var parado = false
    private var falador: TextToSpeech? = null
    private var falando = false

    fun dizer(id: Int, caminhos: List<String>) {
        calar()
        numero = id
        fila.addAll(caminhos)
        pedirFoco()
        proxima()
    }

    private fun proxima() {
        voz?.release()
        voz = null
        val caminho = fila.removeFirstOrNull() ?: return terminou(true)
        try {
            voz = abrirAsset(contexto, caminho).apply {
                setOnCompletionListener { proxima() }
                setOnErrorListener { _, _, _ -> proxima(); true }
                prepare()
                if (!parado) start()
            }
            ajustar()
        } catch (e: Exception) {
            fila.clear()
            terminou(false)
        }
    }

    /// Voz do próprio celular, para o que não foi gravado.
    fun falar(id: Int, texto: String, ritmo: Float) {
        calar()
        numero = id
        val pronto = falador
        if (pronto != null) return dizerCom(pronto, id, texto, ritmo)
        falador = TextToSpeech(contexto) { estado ->
            relogio.post {
                val f = falador
                if (estado != TextToSpeech.SUCCESS || f == null) {
                    falador = null
                    if (numero == id) terminou(false)
                } else if (numero == id) dizerCom(f, id, texto, ritmo)
            }
        }
    }

    private fun dizerCom(f: TextToSpeech, id: Int, texto: String, ritmo: Float) {
        if (f.setLanguage(Locale("pt", "BR")) < TextToSpeech.LANG_AVAILABLE) return terminou(false)
        f.setSpeechRate(ritmo)
        f.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(nome: String?) = Unit
            override fun onDone(nome: String?) = fim(nome, true)

            @Deprecated("Ainda chamado por versões antigas")
            override fun onError(nome: String?) = fim(nome, false)
            private fun fim(nome: String?, ok: Boolean) {
                relogio.post { if (nome == "$numero") terminou(ok) }
            }
        })
        falando = true
        pedirFoco()
        ajustar()
        if (f.speak(texto, TextToSpeech.QUEUE_FLUSH, null, "$id") != TextToSpeech.SUCCESS) terminou(false)
    }

    private fun terminou(ok: Boolean) {
        val id = numero
        numero = 0
        falando = false
        ajustar()
        if (id != 0) aoAcabar(id, ok)
    }

    fun calar() {
        fila.clear()
        voz?.release()
        voz = null
        if (falando) falador?.stop()
        terminou(false)
    }

    fun segurar(pausa: Boolean) {
        parado = pausa
        voz?.let { if (pausa) it.pause() else it.start() }
        if (pausa && falando) calar()
        musica?.let { if (pausa) it.pause() else it.start() }
    }

    fun musica(caminho: String?) {
        if (caminho == tocando) return
        tocando = caminho
        musica?.release()
        musica = null
        if (caminho == null) return
        try {
            volume = 0f
            musica = abrirAsset(contexto, caminho).apply {
                isLooping = true
                setVolume(0f, 0f)
                prepare()
                if (!parado) start()
            }
            pedirFoco()
            ajustar()
        } catch (e: Exception) {
            musica = null
        }
    }

    /// Sobe ou desce o volume aos poucos.
    private fun ajustar() {
        relogio.removeCallbacks(passo)
        relogio.post(passo)
    }

    private val passo = object : Runnable {
        override fun run() {
            val m = musica ?: return
            val alvo = if (voz != null || falando) BAIXA else CHEIA
            volume += (alvo - volume).coerceIn(-.06f, .03f)
            m.setVolume(volume, volume)
            if (volume != alvo) relogio.postDelayed(this, 50)
        }
    }

    @Suppress("DEPRECATION")
    private fun pedirFoco() {
        audio.requestAudioFocus(foco, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
    }

    @Suppress("DEPRECATION")
    fun parar() {
        calar()
        musica(null)
        parado = false
        audio.abandonAudioFocus(foco)
    }

    fun soltar() {
        parar()
        falador?.shutdown()
        falador = null
    }
}
