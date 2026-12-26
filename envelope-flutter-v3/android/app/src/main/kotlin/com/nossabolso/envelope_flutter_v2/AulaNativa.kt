package com.nossabolso.envelope_flutter_v2

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.view.View
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/// Player oficial do YouTube dentro do app. Só abre o endereço da aula: tocar em
/// qualquer outro link não sai daqui.
class AulaNativa : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(contexto: Context, id: Int, dados: Any?): PlatformView = Aula(contexto, dados as String)

    @SuppressLint("SetJavaScriptEnabled")
    private class Aula(contexto: Context, video: String) : PlatformView {
        private val web = WebView(contexto).apply {
            setBackgroundColor(Color.BLACK)
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest) = r.isForMainFrame
            }
            val limpo = video.filter { it.isLetterOrDigit() || it == '-' || it == '_' }
            loadDataWithBaseURL(
                "https://${contexto.packageName}/",
                """<html><head><meta name="viewport" content="width=device-width"><meta name="referrer" content="strict-origin-when-cross-origin">
                <style>html,body{margin:0;height:100%;background:#000}iframe{border:0;width:100%;height:100%}</style></head><body>
                <iframe src="https://www.youtube-nocookie.com/embed/$limpo?rel=0&playsinline=1&hl=pt&fs=0" allow="autoplay; encrypted-media"></iframe></body></html>""",
                "text/html", "utf-8", null,
            )
        }

        override fun getView(): View = web
        override fun dispose() = web.destroy()
    }
}
