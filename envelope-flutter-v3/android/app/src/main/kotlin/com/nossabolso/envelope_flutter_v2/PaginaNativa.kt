package com.nossabolso.envelope_flutter_v2

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.io.File

/// Página guardada no celular, aberta sem internet. Ela só lê a própria pasta e
/// só conversa com o app pelos quatro pedidos da [Ponte].
class PaginaNativa(private val mensageiro: BinaryMessenger) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(contexto: Context, id: Int, dados: Any?): PlatformView {
        val d = dados as Map<*, *>
        return Pagina(contexto, MethodChannel(mensageiro, "com.nossabolso/pagina_$id"), "${d["pasta"]}", "${d["dados"]}")
    }

    @SuppressLint("SetJavaScriptEnabled")
    private class Pagina(contexto: Context, private val canal: MethodChannel, pasta: String, dados: String) : PlatformView {
        private val web = WebView(contexto)

        init {
            val raiz = File(contexto.applicationInfo.dataDir).canonicalPath + File.separator
            val pagina = File(pasta, "pagina.html").canonicalFile
            web.settings.apply {
                javaScriptEnabled = true
                allowFileAccess = true
                blockNetworkLoads = true
                mediaPlaybackRequiresUserGesture = false
                textZoom = 100
            }
            web.keepScreenOn = true
            web.isVerticalScrollBarEnabled = false
            web.webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest) = true
            }
            web.addJavascriptInterface(Ponte(web, canal, dados), "App")
            canal.setMethodCallHandler { c, r ->
                when (c.method) {
                    "voltar" -> { web.evaluateJavascript("window.voltarDoApp ? (voltarDoApp(), 1) : 0") { r.success(it == "1") } }
                    "parar" -> { web.onPause(); r.success(null) }
                    "seguir" -> { web.onResume(); r.success(null) }
                    else -> r.notImplemented()
                }
            }
            if (pagina.path.startsWith(raiz) && pagina.exists()) web.loadUrl(Uri.fromFile(pagina).toString())
        }

        override fun getView(): View = web
        override fun dispose() {
            canal.setMethodCallHandler(null)
            web.destroy()
        }
    }

    private class Ponte(private val web: WebView, private val canal: MethodChannel, private val dados: String) {
        private fun pedir(nome: String, valor: String?) { web.post { canal.invokeMethod(nome, valor) } }

        @JavascriptInterface fun dados() = dados
        @JavascriptInterface fun guardar(texto: String) = pedir("guardar", texto)
        @JavascriptInterface fun avisos(horas: String) = pedir("avisos", horas)
        @JavascriptInterface fun sair() = pedir("sair", null)
        @JavascriptInterface fun abrir(endereco: String) {
            val u = Uri.parse(endereco)
            if (u.scheme == "https") web.post { runCatching { web.context.startActivity(Intent(Intent.ACTION_VIEW, u).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } }
        }
    }
}
