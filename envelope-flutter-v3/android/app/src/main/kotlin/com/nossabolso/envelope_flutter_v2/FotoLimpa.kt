package com.nossabolso.envelope_flutter_v2

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import java.io.ByteArrayOutputStream

/// Redesenha a foto de pé e no tamanho pedido. A cópia sai sem nada escondido:
/// nem lugar, nem aparelho, nem hora.
object FotoLimpa {
    private const val QUALIDADE = 82

    fun fazer(caminho: String, lado: Int): ByteArray {
        val medida = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(caminho, medida)
        val maior = maxOf(medida.outWidth, medida.outHeight)
        require(maior > 0) { "foto ilegível" }
        var metade = 1
        while (maior / (metade * 2) >= lado) metade *= 2
        val b = BitmapFactory.decodeFile(caminho, BitmapFactory.Options().apply { inSampleSize = metade })
        val escala = minOf(1f, lado.toFloat() / maxOf(b.width, b.height))
        val m = Matrix().apply { postScale(escala, escala); postRotate(giro(caminho)) }
        val pronta = Bitmap.createBitmap(b, 0, 0, b.width, b.height, m, true)
        return ByteArrayOutputStream().use { pronta.compress(Bitmap.CompressFormat.JPEG, QUALIDADE, it); it.toByteArray() }
    }

    private fun giro(caminho: String): Float = when (
        runCatching { ExifInterface(caminho).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL) }.getOrDefault(ExifInterface.ORIENTATION_NORMAL)
    ) {
        ExifInterface.ORIENTATION_ROTATE_90 -> 90f
        ExifInterface.ORIENTATION_ROTATE_180 -> 180f
        ExifInterface.ORIENTATION_ROTATE_270 -> 270f
        else -> 0f
    }
}
