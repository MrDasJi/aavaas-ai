package com.ardcorp.aavaas.aavaas_ai

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.os.Bundle
import android.os.CancellationSignal
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.ardcorp.aavaas/native"
    private val REQ_PICK_IMAGE = 7021
    private var pendingImageResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getFilesDir" -> {
                    result.success(applicationContext.filesDir.absolutePath)
                }
                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val title = call.argument<String>("title") ?: "Aavaas AI · ARD Corp"
                    val sendIntent = Intent().apply {
                        action = Intent.ACTION_SEND
                        putExtra(Intent.EXTRA_TEXT, text)
                        type = "text/plain"
                    }
                    startActivity(Intent.createChooser(sendIntent, title))
                    result.success(true)
                }
                "printBlueprintPdf" -> {
                    val payloadJson = call.argument<String>("payload") ?: ""
                    try {
                        val json = JSONObject(payloadJson)
                        val title = json.optString("title", "Aavaas_AI_Blueprint_ARD_Corp")
                        val pm = getSystemService(Context.PRINT_SERVICE) as PrintManager
                        pm.print(title, AavaasPdfAdapter(json), PrintAttributes.Builder()
                            .setMediaSize(PrintAttributes.MediaSize.ISO_A4)
                            .build())
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("PDF_ERR", e.message, null)
                    }
                }
                "saveLocalFile" -> {
                    val name = call.argument<String>("name") ?: "export.txt"
                    val content = call.argument<String>("content") ?: ""
                    try {
                        val safeName = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
                        val outFile = File(applicationContext.filesDir, safeName)
                        outFile.writeText(content)
                        result.success(outFile.absolutePath)
                    } catch (e: Exception) {
                        result.error("SAVE_ERR", e.message, null)
                    }
                }
                "pickImage" -> {
                    pendingImageResult = result
                    val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                        type = "image/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                    }
                    startActivityForResult(Intent.createChooser(intent, "Upload House Sketch / JPG"), REQ_PICK_IMAGE)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PICK_IMAGE) {
            val cb = pendingImageResult
            pendingImageResult = null
            if (cb == null) return
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                cb.success(null)
                return
            }
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                if (bytes == null) {
                    cb.success(null)
                } else {
                    cb.success(mapOf("bytes" to bytes, "name" to (uri.lastPathSegment ?: "sketch.jpg")))
                }
            } catch (e: Exception) {
                cb.error("READ_ERR", e.message, null)
            }
        }
    }
}

private class AavaasPdfAdapter(private val data: JSONObject) : PrintDocumentAdapter() {
    private var pdfDoc: PdfDocument? = null
    private val pageW = 595
    private val pageH = 842

    override fun onLayout(
        oldAttributes: PrintAttributes?,
        newAttributes: PrintAttributes?,
        cancellationSignal: CancellationSignal?,
        callback: LayoutResultCallback,
        extras: Bundle?
    ) {
        if (cancellationSignal?.isCanceled == true) {
            callback.onLayoutCancelled()
            return
        }
        val floors = data.optJSONArray("floors")
        val totalPages = (floors?.length() ?: 1) + 1
        pdfDoc = PdfDocument()
        val info = PrintDocumentInfo.Builder(data.optString("title", "Aavaas_AI_Blueprint") + ".pdf")
            .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
            .setPageCount(totalPages)
            .build()
        callback.onLayoutFinished(info, true)
    }

    override fun onWrite(
        pages: Array<out PageRange>?,
        destination: ParcelFileDescriptor,
        cancellationSignal: CancellationSignal?,
        callback: WriteResultCallback
    ) {
        val doc = pdfDoc ?: PdfDocument().also { pdfDoc = it }
        try {
            val floors = data.optJSONArray("floors")
            val floorCount = floors?.length() ?: 0
            for (i in 0 until floorCount) {
                if (cancellationSignal?.isCanceled == true) {
                    callback.onWriteCancelled()
                    doc.close()
                    return
                }
                val pageInfo = PdfDocument.PageInfo.Builder(pageW, pageH, i + 1).create()
                val page = doc.startPage(pageInfo)
                drawFloorPage(page.canvas, floors!!.getJSONObject(i), i)
                doc.finishPage(page)
            }
            val sumInfo = PdfDocument.PageInfo.Builder(pageW, pageH, floorCount + 1).create()
            val sumPage = doc.startPage(sumInfo)
            drawSummaryPage(sumPage.canvas)
            doc.finishPage(sumPage)

            FileOutputStream(destination.fileDescriptor).use { out -> doc.writeTo(out) }
            callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
        } catch (e: Exception) {
            callback.onWriteFailed(e.message)
        } finally {
            doc.close()
            pdfDoc = null
        }
    }

    private fun drawFloorPage(canvas: android.graphics.Canvas, fl: JSONObject, fi: Int) {
        val borderP = Paint().apply { color = Color.parseColor("#334155"); style = Paint.Style.STROKE; strokeWidth = 1.6f }
        val textP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#0F172A"); typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD) }
        val subP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#475569") }
        val fillP = Paint().apply { style = Paint.Style.FILL }
        val wallP = Paint().apply { color = Color.parseColor("#1E293B"); style = Paint.Style.STROKE; strokeWidth = 2.2f }

        canvas.drawColor(Color.parseColor("#FAF8F3"))
        canvas.drawRect(18f, 18f, (pageW - 18).toFloat(), (pageH - 18).toFloat(), borderP)

        textP.textSize = 15f
        textP.textAlign = Paint.Align.CENTER
        canvas.drawText("AAVAAS AI v4.1 PRO · ${fl.optString("label")}", pageW / 2f, 44f, textP)

        subP.textSize = 9.5f
        subP.textAlign = Paint.Align.CENTER
        val plotW = data.optDouble("plotW", 21.0).toFloat()
        val plotL = data.optDouble("plotL", 30.0).toFloat()
        val facing = data.optString("facing", "E")
        canvas.drawText("PLOT: ${plotW.toInt()}' x ${plotL.toInt()}'  |  FACING: $facing  |  ${data.optString("dedSummary")}", pageW / 2f, 62f, subP)

        val padX = 56f
        val padTop = 92f
        val padBot = 96f
        val availW = pageW - padX * 2
        val availH = pageH - padTop - padBot
        val scale = minOf(availW / plotW.coerceAtLeast(10f), availH / plotL.coerceAtLeast(12f))
        val drawW = plotW * scale
        val drawH = plotL * scale
        val ox = (pageW - drawW) / 2f
        val oy = padTop + (availH - drawH) / 2f

        val rooms = fl.optJSONArray("rooms")
        if (rooms != null) {
            for (rIdx in 0 until rooms.length()) {
                val r = rooms.getJSONObject(rIdx)
                val rx = ox + r.optDouble("x").toFloat() * scale
                val ry = oy + r.optDouble("y").toFloat() * scale
                val rw = r.optDouble("w").toFloat() * scale
                val rh = r.optDouble("h").toFloat() * scale
                val rType = r.optString("type")
                fillP.color = when (rType) {
                    "master", "bedroom", "guest" -> Color.parseColor("#F1DFC2")
                    "bath", "wc" -> Color.parseColor("#CFE7F2")
                    "parking", "bike" -> Color.parseColor("#D5D2CA")
                    "balcony" -> Color.parseColor("#DCEBF5")
                    "garden" -> Color.parseColor("#D0E9C6")
                    "ots" -> Color.parseColor("#F1F5F9")
                    else -> Color.parseColor("#F7F2E8")
                }
                canvas.drawRect(rx, ry, rx + rw, ry + rh, fillP)
                canvas.drawRect(rx, ry, rx + rw, ry + rh, wallP)

                if (rType == "ots" || (fi > 0 && rType == "stair")) {
                    val xP = Paint().apply { color = if (rType == "stair") Color.parseColor("#DC2626") else Color.parseColor("#64748B"); strokeWidth = 1.1f }
                    canvas.drawLine(rx, ry, rx + rw, ry + rh, xP)
                    canvas.drawLine(rx + rw, ry, rx, ry + rh, xP)
                }

                val doorWall = r.optString("doorWall", "none")
                if (doorWall != "none" && rType != "ots" && rType != "parking" && rType != "bike") {
                    val dP = Paint().apply { color = if (r.optBoolean("isMain")) Color.parseColor("#9A5B25") else Color.parseColor("#0F172A"); strokeWidth = 3.2f }
                    val dLen = minOf(24f, minOf(rw, rh) * 0.35f)
                    when (doorWall) {
                        "bottom" -> canvas.drawLine(rx + 6f, ry + rh, rx + 6f + dLen, ry + rh, dP)
                        "top" -> canvas.drawLine(rx + 6f, ry, rx + 6f + dLen, ry, dP)
                        "left" -> canvas.drawLine(rx, ry + 6f, rx, ry + 6f + dLen, dP)
                        "right" -> canvas.drawLine(rx + rw, ry + 6f, rx + rw, ry + 6f + dLen, dP)
                    }
                }

                textP.textSize = (minOf(rw, rh) * 0.14f).coerceIn(6.5f, 10.5f)
                textP.textAlign = Paint.Align.CENTER
                canvas.drawText(r.optString("label"), rx + rw / 2f, ry + rh / 2f - 2f, textP)
                subP.textSize = (minOf(rw, rh) * 0.11f).coerceIn(5.8f, 8.8f)
                canvas.drawText("${r.optString("dim")} (${r.optString("area")})", rx + rw / 2f, ry + rh / 2f + 10f, subP)
            }
        }

        // Thick outer finished wall frame
        val outFinFt = data.optDouble("outerFinIn", 6.0).toFloat() / 12f
        val outerP = Paint().apply { color = Color.parseColor("#1E293B"); style = Paint.Style.STROKE; strokeWidth = maxOf(4f, outFinFt * scale) }
        canvas.drawRect(ox, oy, ox + drawW, oy + drawH, outerP)

        // Road (GF) or Balcony Overhang (Upper Floors)
        val strip = RectF(ox, oy + drawH + 10f, ox + drawW, oy + drawH + 34f)
        fillP.color = if (fi == 0) Color.parseColor("#475569") else Color.parseColor("#E0F2FE")
        canvas.drawRect(strip, fillP)
        canvas.drawRect(strip, borderP)
        textP.textSize = 8.5f
        textP.color = if (fi == 0) Color.WHITE else Color.parseColor("#0369A1")
        val fLbl = if (fi == 0) "$facing - ${data.optDouble("roadW", 20.0).toInt()} FT ROAD (GROUND ACCESS)" else "UPPER FLOOR OVERHANG / BALCONY (NO GROUND PARKING / SHOP)"
        canvas.drawText(fLbl, pageW / 2f, strip.centerY() + 3f, textP)

        textP.color = Color.parseColor("#0F766E")
        textP.textAlign = Paint.Align.RIGHT
        textP.textSize = 8.5f
        canvas.drawText("AAVAAS AI v4.1 · DEVELOPED BY ARD CORP", (pageW - 28).toFloat(), (pageH - 28).toFloat(), textP)
    }

    private fun drawSummaryPage(canvas: android.graphics.Canvas) {
        val borderP = Paint().apply { color = Color.parseColor("#334155"); style = Paint.Style.STROKE; strokeWidth = 1.6f }
        val hdrP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#0F766E"); typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD); textSize = 15f }
        val bodyP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#1E293B"); textSize = 9.5f; typeface = Typeface.MONOSPACE }
        val secP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#0F172A"); textSize = 10.5f; typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD) }

        canvas.drawColor(Color.WHITE)
        canvas.drawRect(18f, 18f, (pageW - 18).toFloat(), (pageH - 18).toFloat(), borderP)
        canvas.drawText("ENGINEERING, WALL DEDUCTION & 2026 BOQ DOSSIER", 34f, 48f, hdrP)
        canvas.drawLine(34f, 58f, (pageW - 34).toFloat(), 58f, borderP)

        val lines = data.optJSONArray("summaryLines")
        var y = 80f
        if (lines != null) {
            for (i in 0 until lines.length()) {
                val txt = lines.getString(i)
                if (y > pageH - 46) break
                if (txt.startsWith("---")) {
                    y += 6f
                    canvas.drawText(txt.replace("---", "").trim(), 34f, y, secP)
                    y += 4f
                    canvas.drawLine(34f, y, (pageW - 34).toFloat(), y, Paint().apply { color = Color.parseColor("#CBD5E1"); strokeWidth = 0.8f })
                    y += 14f
                } else {
                    canvas.drawText(txt, 34f, y, bodyP)
                    y += 15.5f
                }
            }
        }
        secP.color = Color.parseColor("#0F766E")
        secP.textAlign = Paint.Align.RIGHT
        secP.textSize = 8.5f
        canvas.drawText("AAVAAS AI v4.1 PRO · DEVELOPED BY ARD CORP", (pageW - 28).toFloat(), (pageH - 28).toFloat(), secP)
    }
}
