package com.framesnap.frame_extractor

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.media.Image
import android.media.ImageReader
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.content.Intent
import android.provider.OpenableColumns
import android.provider.DocumentsContract
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withContext

/**
 * FrameSnap extraction engine (Android).
 *
 * Sparse timestamps are served by [MediaMetadataRetriever] (one instance per
 * worker — retriever instances are not thread-safe), with decode-time
 * downscaling via `getScaledFrameAtTime` on API 28+. Dense timestamp sets use
 * a sequential [MediaCodec] decode path that falls back to seeking on any
 * error. Keyframe (sync) timestamps come from [MediaExtractor] sample flags,
 * which requires no decoding at all.
 *
 * Encoded bytes are always written straight to disk ([FileOutputStream]);
 * nothing but small progress events crosses back to Dart.
 */
class FrameExtractorPlugin : FlutterPlugin, FrameExtractorHostApi {

  private lateinit var appContext: Context
  private lateinit var callbackApi: FrameExtractorCallbackApi
  private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
  private val jobs = ConcurrentHashMap<String, JobState>()

  private class JobState {
    val cancelled = AtomicBoolean(false)
    @Volatile var currentPartial: File? = null
  }

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    appContext = binding.applicationContext
    callbackApi = FrameExtractorCallbackApi(binding.binaryMessenger)
    FrameExtractorHostApi.setUp(binding.binaryMessenger, this)
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    FrameExtractorHostApi.setUp(binding.binaryMessenger, null)
    jobs.values.forEach { it.cancelled.set(true) }
    jobs.clear()
    ExtractionForegroundService.stop(appContext)
    scope.cancel()
  }

  // ---------------------------------------------------------------- probe

  override fun probe(source: String): ProbeResult =
    runBlocking(Dispatchers.IO) { probeInternal(source) }

  private fun probeInternal(source: String): ProbeResult {
    val retriever = MediaMetadataRetriever()
    try {
      setDataSource(retriever, source)
      fun meta(key: Int) = retriever.extractMetadata(key)
      val durationMs = meta(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
      val width = meta(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 0
      val height = meta(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 0
      val rotation = (meta(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0) % 360
      if (durationMs <= 0 || width <= 0 || height <= 0) {
        throw FlutterError("unsupported_format", "This video could not be read. It may use a codec the device decoder does not support.", null)
      }
      val (codec, bitrate, fps, isHdr) = trackInfo(source)
      return ProbeResult(
        durationMs = durationMs,
        width = width.toLong(),
        height = height.toLong(),
        rotation = rotation.toLong(),
        fps = fps,
        codec = codec,
        bitrate = bitrate?.toLong(),
        isHdr = isHdr,
        fileSizeBytes = sourceSize(source),
      )
    } catch (e: FlutterError) {
      throw e
    } catch (e: Exception) {
      throw FlutterError("unsupported_format", "This video could not be opened (${e.message}).", null)
    } finally {
      retriever.release()
    }
  }

  private data class TrackInfo(
    val codec: String?,
    val bitrate: Int?,
    val fps: Double,
    val isHdr: Boolean,
  )

  private fun trackInfo(source: String): TrackInfo {
    val extractor = MediaExtractor()
    try {
      setDataSource(extractor, source)
      for (i in 0 until extractor.trackCount) {
        val format = extractor.getTrackFormat(i)
        val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
        if (!mime.startsWith("video/")) continue
        val fps = if (format.containsKey(MediaFormat.KEY_FRAME_RATE)) {
          format.getInteger(MediaFormat.KEY_FRAME_RATE).toDouble()
        } else 0.0
        val bitrate = if (format.containsKey(MediaFormat.KEY_BIT_RATE)) {
          format.getInteger(MediaFormat.KEY_BIT_RATE)
        } else null
        val isHdr = Build.VERSION.SDK_INT >= 29 &&
          format.containsKey(MediaFormat.KEY_COLOR_TRANSFER) &&
          format.getInteger(MediaFormat.KEY_COLOR_TRANSFER) == MediaFormat.COLOR_TRANSFER_ST2084
        return TrackInfo(mime.removePrefix("video/"), bitrate, fps, isHdr)
      }
      return TrackInfo(null, null, 0.0, false)
    } finally {
      extractor.release()
    }
  }

  private fun sourceSize(source: String): Long {
    return when {
      source.startsWith("content://") -> {
        try {
          appContext.contentResolver.query(Uri.parse(source), null, null, null, null)?.use { c ->
            val idx = c.getColumnIndex(OpenableColumns.SIZE)
            if (idx >= 0 && c.moveToFirst()) c.getLong(idx) else 0L
          } ?: 0L
        } catch (_: Exception) { 0L }
      }
      else -> File(Uri.parse(source).path ?: source).length()
    }
  }

  private fun setDataSource(retriever: MediaMetadataRetriever, source: String) {
    when {
      source.startsWith("content://") -> retriever.setDataSource(appContext, Uri.parse(source))
      source.startsWith("file://") -> retriever.setDataSource(Uri.parse(source).path ?: source)
      else -> retriever.setDataSource(source)
    }
  }

  private fun setDataSource(extractor: MediaExtractor, source: String) {
    when {
      source.startsWith("content://") -> extractor.setDataSource(appContext, Uri.parse(source), null)
      source.startsWith("file://") -> extractor.setDataSource(Uri.parse(source).path ?: source)
      else -> extractor.setDataSource(source)
    }
  }

  // ------------------------------------------------------------ keyframes

  override fun keyframeTimestamps(source: String, startMs: Long, endMs: Long): List<Long> =
    runBlocking(Dispatchers.IO) {
      val extractor = MediaExtractor()
      try {
        setDataSource(extractor, source)
        var track = -1
        for (i in 0 until extractor.trackCount) {
          val mime = extractor.getTrackFormat(i).getString(MediaFormat.KEY_MIME) ?: ""
          if (mime.startsWith("video/")) { track = i; break }
        }
        if (track < 0) throw FlutterError("unsupported_format", "No video track found in this file.", null)
        extractor.selectTrack(track)
        val result = mutableListOf<Long>()
        val startUs = startMs * 1000
        val endUs = endMs * 1000
        while (true) {
          val flags = extractor.sampleFlags
          if (flags == -1) break
          val t = extractor.sampleTime
          if (t in startUs..endUs && flags and MediaExtractor.SAMPLE_FLAG_SYNC != 0) {
            result.add(t / 1000)
          }
          if (t > endUs) break
          if (extractor.advance() == false) break
        }
        result
      } catch (e: FlutterError) {
        throw e
      } catch (e: Exception) {
        throw FlutterError("unsupported_format", "Keyframe scan failed (${e.message}).", null)
      } finally {
        extractor.release()
      }
    }

  // ------------------------------------------------------------- extractOne

  override fun extractOne(request: ExtractOneRequest): FrameFile =
    runBlocking(Dispatchers.IO) {
      val opts = request.options
      val path = extractFrameSparse(
        source = request.source,
        timestampMs = request.timestampMs,
        exact = opts.exact,
        format = opts.format,
        quality = opts.quality,
        maxWidth = opts.maxWidth,
        maxHeight = opts.maxHeight,
        outputPath = request.outputPath,
      )
      val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
      BitmapFactory.decodeFile(path, bounds)
      FrameFile(path = path, timestampMs = request.timestampMs, width = bounds.outWidth.toLong(), height = bounds.outHeight.toLong())
    }

  // ---------------------------------------------------------------- batch

  override fun startExtract(request: ExtractBatchRequest): String {
    ExtractionForegroundService.start(appContext)
    val state = JobState()
    jobs[request.jobId] = state
    scope.launch {
      try {
        runBatch(request, state)
      } catch (e: FlutterError) {
        emit(request.jobId, "error", -1, request.timestampsMs.size, null, -1, e.code, e.message, emptyList())
      } catch (_: kotlinx.coroutines.CancellationException) {
        // handled below
      } catch (e: Exception) {
        emit(request.jobId, "error", -1, request.timestampsMs.size, null, -1, "internal_error", e.message, emptyList())
      } finally {
        jobs.remove(request.jobId)
        if (jobs.isEmpty()) ExtractionForegroundService.stop(appContext)
      }
    }
    return request.jobId
  }

  override fun openAppSettings() {
    try {
      val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
        data = Uri.parse("package:" + appContext.packageName)
        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      }
      appContext.startActivity(intent)
    } catch (_: Exception) { /* settings page unavailable */ }
  }

  override fun copyFilesToFolder(folder: String, filePaths: List<String>): Long {
    var copied = 0L
    if (folder.startsWith("content://")) {
      val treeUri = Uri.parse(folder)
      try {
        appContext.contentResolver.takePersistableUriPermission(
          treeUri, Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        )
      } catch (_: Exception) { /* temporary grant is fine */ }
      val treeDocId = DocumentsContract.getTreeDocumentId(treeUri)
      val treeDocumentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, treeDocId)
      for (path in filePaths) {
        val source = File(path)
        if (!source.exists()) continue
        val mime = when (source.extension.lowercase()) {
          "png" -> "image/png"
          "webp" -> "image/webp"
          else -> "image/jpeg"
        }
        var targetUri = DocumentsContract.createDocument(
          appContext.contentResolver, treeDocumentUri, mime, source.name,
        )
        if (targetUri == null) continue
        appContext.contentResolver.openOutputStream(targetUri)?.use { out ->
          source.inputStream().use { it.copyTo(out) }
        } ?: continue
        copied++
      }
      return copied
    }
    val destDir = File(folder.removePrefix("file://")).apply { mkdirs() }
    for (path in filePaths) {
      val source = File(path)
      if (!source.exists()) continue
      var target = File(destDir, source.name)
      var counter = 1
      while (target.exists()) {
        target = File(destDir, source.nameWithoutExtension + "_" + counter + "." + source.extension)
        counter++
      }
      source.copyTo(target, overwrite = false)
      copied++
    }
    return copied
  }

  override fun cancelExtract(jobId: String) {
    jobs[jobId]?.let {
      it.cancelled.set(true)
      try { it.currentPartial?.delete() } catch (_: Exception) {}
    }
  }

  private fun emit(
    jobId: String, type: String, index: Int, total: Int, path: String?,
    timestampMs: Long, code: String?, message: String?, paths: List<String>,
  ) {
    val event = ExtractEventMessage(
      jobId = jobId, type = type, index = index.toLong(), total = total.toLong(),
      path = path, timestampMs = timestampMs, code = code, message = message, paths = paths,
    )
    scope.launch {
      try { callbackApi.onExtractEvent(event) } catch (_: Exception) { /* Dart side gone */ }
    }
  }

  private suspend fun runBatch(request: ExtractBatchRequest, state: JobState) {
    val total = request.timestampsMs.size
    val outDir = File(request.outputDir).apply { mkdirs() }
    if (total == 0) {
      emit(request.jobId, "done", 0, 0, null, -1, null, null, emptyList())
      return
    }
    val opts = request.options
    val donePaths = java.util.Collections.synchronizedList(mutableListOf<String>())
    var lastEmitMs = 0L
    val throttleLock = Any()

    fun progress(index: Int, path: String, tsMs: Long) {
      donePaths.add(path)
      val now = System.currentTimeMillis()
      var snapshot: List<String> = emptyList()
      var shouldEmit = false
      synchronized(throttleLock) {
        if (now - lastEmitMs >= 33 || index == total - 1) {
          lastEmitMs = now
          shouldEmit = true
          snapshot = donePaths.toList()
        }
      }
      if (shouldEmit) {
        ExtractionForegroundService.update(appContext, "Extracting frames", "$index / $total")
        emit(request.jobId, "progress", index, total, path, tsMs, null, null, snapshot)
      }
    }

    val useSequential = opts.sequential
    var sequentialDone = false
    if (useSequential) {
      try {
        withContext(Dispatchers.IO) {
          extractSequential(request, state) { index, path, ts ->
            if (!state.cancelled.get()) progress(index, path, ts)
          }
        }
        sequentialDone = !state.cancelled.get()
      } catch (e: Exception) {
        // Sequential decode is an optimisation; seeking is always available.
        sequentialDone = false
      }
    }

    if (!sequentialDone && !state.cancelled.get()) {
      val concurrency = opts.concurrency.toInt().coerceIn(1, 6)
      val indices = request.timestampsMs.indices.toList()
      // Bounded worker pool over Dispatchers.IO; each worker constructs its
      // own MediaMetadataRetriever per frame (instances are not thread-safe).
      val chunkSize = (indices.size + concurrency - 1) / concurrency
      val chunks = indices.chunked(maxOf(1, chunkSize))
      kotlinx.coroutines.coroutineScope {
        chunks.map { chunk ->
          launch(Dispatchers.IO) {
            for (idx in chunk) {
              if (state.cancelled.get() || !isActive) break
              val outPath = File(outDir, request.fileNames[idx]).absolutePath
              state.currentPartial = File(outPath)
              val produced = extractFrameSparse(
                source = request.source,
                timestampMs = request.timestampsMs[idx],
                exact = opts.exact,
                format = opts.format,
                quality = opts.quality,
                maxWidth = opts.maxWidth,
                maxHeight = opts.maxHeight,
                outputPath = outPath,
              )
              if (state.cancelled.get()) { File(produced).delete(); break }
              progress(idx, produced, request.timestampsMs[idx])
            }
          }
        }.forEach { it.join() }
      }
    }

    if (state.cancelled.get()) {
      emit(request.jobId, "cancelled", -1, total, null, -1, null, null, donePaths.toList())
      return
    }
    emit(request.jobId, "done", total, total, null, -1, null, null, donePaths.toList())
  }

  // ------------------------------------------------------- sparse (seeking)

  private fun extractFrameSparse(
    source: String, timestampMs: Long, exact: Boolean, format: String,
    quality: Long, maxWidth: Long?, maxHeight: Long?, outputPath: String,
  ): String {
    val retriever = MediaMetadataRetriever()
    var bitmap: Bitmap? = null
    var rotated: Bitmap? = null
    try {
      setDataSource(retriever, source)
      val codedW = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 0
      val codedH = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 0
      val rotation = (retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0) % 360
      val option = if (exact) MediaMetadataRetriever.OPTION_CLOSEST else MediaMetadataRetriever.OPTION_CLOSEST_SYNC
      val (targetW, targetH) = scaledSize(codedW, codedH, rotation, maxWidth, maxHeight)
      val timeUs = timestampMs * 1000
      bitmap = if (Build.VERSION.SDK_INT >= 28 && targetW > 0 && targetH > 0 && codedW > 0) {
        retriever.getScaledFrameAtTime(timeUs, option, targetW, targetH)
      } else {
        retriever.getFrameAtTime(timeUs, option)
      }
      if (bitmap == null) {
        throw FlutterError("decode_failed", "No frame could be decoded at ${timestampMs}ms. The video may be corrupt or DRM-protected.", null)
      }
      // Some devices return an already-rotated frame, others the coded
      // orientation. Use dimensions to tell them apart (when coded w != h).
      if (rotation == 90 || rotation == 270) {
        val alreadyRotated = codedW != codedH && bitmap.width == codedH && bitmap.height == codedW
        val matchesCoded = codedW != codedH && bitmap.width == codedW && bitmap.height == codedH
        if (matchesCoded || !alreadyRotated && codedW == codedH) {
          val matrix = Matrix().apply { postRotate(rotation.toFloat()) }
          rotated = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        }
      } else if (rotation == 180) {
        val matchesCoded = codedW != codedH && bitmap.width == codedW && bitmap.height == codedH
        if (matchesCoded) {
          val matrix = Matrix().apply { postRotate(180f) }
          rotated = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        }
      }
      val finalBitmap = rotated ?: bitmap
      val outFile = File(outputPath).apply { parentFile?.mkdirs() }
      FileOutputStream(outFile).use { fos ->
        val compressFormat = when (format.lowercase()) {
          "png" -> Bitmap.CompressFormat.PNG
          "webp" -> if (Build.VERSION.SDK_INT >= 30) Bitmap.CompressFormat.WEBP_LOSSY else Bitmap.CompressFormat.WEBP
          else -> Bitmap.CompressFormat.JPEG
        }
        val q = if (compressFormat == Bitmap.CompressFormat.PNG) 100 else quality.toInt().coerceIn(1, 100)
        @Suppress("DEPRECATION")
        if (!finalBitmap.compress(compressFormat, q, fos)) {
          throw FlutterError("io_error", "Could not write the image file.", null)
        }
      }
      return outFile.absolutePath
    } catch (e: FlutterError) {
      throw e
    } catch (e: Exception) {
      throw FlutterError("decode_failed", "Frame decode failed (${e.message}).", null)
    } finally {
      rotated?.recycle()
      bitmap?.recycle()
      retriever.release()
    }
  }

  /** Never upscales; applies the display aspect after rotation. */
  private fun scaledSize(
    codedW: Int, codedH: Int, rotation: Int, maxWidth: Long?, maxHeight: Long?,
  ): Pair<Int, Int> {
    if (codedW <= 0 || codedH <= 0) return Pair(0, 0)
    val displayW = if (rotation == 90 || rotation == 270) codedH else codedW
    val displayH = if (rotation == 90 || rotation == 270) codedW else codedH
    var limitW = maxWidth?.toInt()?.takeIf { it > 0 } ?: Int.MAX_VALUE
    var limitH = maxHeight?.toInt()?.takeIf { it > 0 } ?: Int.MAX_VALUE
    // getScaledFrameAtTime works in coded/display space of the returned
    // frame; we request the display-scaled size and let the rotation fix-up
    // above normalise orientation.
    var scale = 1.0
    if (limitW != Int.MAX_VALUE) scale = minOf(scale, limitW.toDouble() / displayW)
    if (limitH != Int.MAX_VALUE) scale = minOf(scale, limitH.toDouble() / displayH)
    if (scale >= 1.0) return Pair(displayW, displayH)
    val w = (displayW * scale).toInt().coerceAtLeast(1)
    val h = (displayH * scale).toInt().coerceAtLeast(1)
    return Pair(w, h)
  }

  // -------------------------------------------- sequential (dense) decode

  private fun extractSequential(
    request: ExtractBatchRequest, state: JobState,
    onFrame: (Int, String, Long) -> Unit,
  ) {
    val opts = request.options
    val extractor = MediaExtractor()
    var codec: MediaCodec? = null
    var reader: ImageReader? = null
    try {
      setDataSource(extractor, request.source)
      var trackIndex = -1
      var format: MediaFormat? = null
      for (i in 0 until extractor.trackCount) {
        val f = extractor.getTrackFormat(i)
        if ((f.getString(MediaFormat.KEY_MIME) ?: "").startsWith("video/")) {
          trackIndex = i; format = f; break
        }
      }
      if (trackIndex < 0 || format == null) throw FlutterError("unsupported_format", "No video track.", null)
      extractor.selectTrack(trackIndex)
      val width = format.getInteger(MediaFormat.KEY_WIDTH)
      val height = format.getInteger(MediaFormat.KEY_HEIGHT)
      val mime = format.getString(MediaFormat.KEY_MIME)!!
      val timestamps = request.timestampsMs
      val outDir = File(request.outputDir)
      var targetIdx = 0
      val firstUs = timestamps.first() * 1000
      extractor.seekTo(firstUs, MediaExtractor.SEEK_TO_CLOSEST_SYNC)

      reader = ImageReader.newInstance(width, height, ImageFormat.YUV_420_888, 2)
      codec = MediaCodec.createDecoderByType(mime).apply {
        configure(format, reader.surface, null, 0)
        start()
      }
      val decoder = codec
      val bufferInfo = MediaCodec.BufferInfo()
      var inputDone = false
      var outputEof = false
      val timeoutUs = 10_000L

      fun writeFrame(image: Image, idx: Int) {
        val bmp = yuvImageToBitmap(image) ?: throw FlutterError("decode_failed", "Sequential frame conversion failed.", null)
        val outPath = File(outDir, request.fileNames[idx]).absolutePath
        state.currentPartial = File(outPath)
        File(outPath).parentFile?.mkdirs()
        FileOutputStream(outPath).use { fos ->
          val cf = when (opts.format.lowercase()) {
            "png" -> Bitmap.CompressFormat.PNG
            "webp" -> if (Build.VERSION.SDK_INT >= 30) Bitmap.CompressFormat.WEBP_LOSSY else Bitmap.CompressFormat.WEBP
            else -> Bitmap.CompressFormat.JPEG
          }
          val q = if (cf == Bitmap.CompressFormat.PNG) 100 else opts.quality.toInt().coerceIn(1, 100)
          @Suppress("DEPRECATION")
          bmp.compress(cf, q, fos)
        }
        bmp.recycle()
        onFrame(idx, outPath, timestamps[idx])
      }

      fun deliver(image: Image, ptsUs: Long) {
        // Deliver every target whose time has been reached by this frame.
        while (targetIdx < timestamps.size && timestamps[targetIdx] * 1000 <= ptsUs) {
          if (state.cancelled.get()) { image.close(); return }
          // Clone view: writeFrame consumes this image synchronously.
          writeFrame(image, targetIdx)
          targetIdx++
        }
        image.close()
      }

      while (!outputEof && targetIdx < timestamps.size) {
        if (state.cancelled.get()) break
        if (!inputDone) {
          val inIndex = decoder.dequeueInputBuffer(timeoutUs)
          if (inIndex >= 0) {
            val inBuffer = decoder.getInputBuffer(inIndex)!!
            val size = extractor.readSampleData(inBuffer, 0)
            if (size < 0) {
              decoder.queueInputBuffer(inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
              inputDone = true
            } else {
              decoder.queueInputBuffer(inIndex, 0, size, extractor.sampleTime, 0)
              extractor.advance()
            }
          }
        }
        val outIndex = decoder.dequeueOutputBuffer(bufferInfo, timeoutUs)
        when {
          outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> Unit
          outIndex >= 0 -> {
            val isEof = bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
            if (bufferInfo.size > 0 && !isEof) {
              val image = reader.acquireLatestImage()
              if (image != null) {
                try { deliver(image, bufferInfo.presentationTimeUs) } catch (e: Exception) {
                  try { image.close() } catch (_: Exception) {}
                  try { decoder.releaseOutputBuffer(outIndex, false) } catch (_: Exception) {}
                  throw e
                }
                // deliver() has closed the image; returning the codec buffer
                // is still required or the decoder stalls after a few frames.
                try { decoder.releaseOutputBuffer(outIndex, false) } catch (_: Exception) {}
              } else {
                decoder.releaseOutputBuffer(outIndex, false)
              }
            } else {
              decoder.releaseOutputBuffer(outIndex, false)
            }
            if (isEof) outputEof = true
          }
        }
      }
      // Targets past the last decoded frame (e.g. seek landed after them):
      // caller falls back to sparse for anything missing by checking count.
      if (targetIdx < timestamps.size && !state.cancelled.get()) {
        // Signal incompleteness via exception only if nothing was produced
        // sequentially; partial maps are completed by the sparse path for the
        // remaining indices in runBatch (files already exist are skipped
        // there by overwrite).
        if (targetIdx == 0) throw FlutterError("decode_failed", "Sequential decode produced no frames.", null)
        // Fill the tail with sparse seeks.
        val opts2 = opts
        for (idx in targetIdx until timestamps.size) {
          if (state.cancelled.get()) break
          val outPath = File(outDir, request.fileNames[idx]).absolutePath
          extractFrameSparse(request.source, timestamps[idx], opts2.exact, opts2.format, opts2.quality, opts2.maxWidth, opts2.maxHeight, outPath)
          onFrame(idx, outPath, timestamps[idx])
        }
      }
    } finally {
      try { codec?.stop() } catch (_: Exception) {}
      try { codec?.release() } catch (_: Exception) {}
      try { reader?.close() } catch (_: Exception) {}
      extractor.release()
    }
  }

  /** YUV_420_888 (BT.709 limited range, BT.601 for SD) to ARGB [Bitmap]. */
  private fun yuvImageToBitmap(image: Image): Bitmap? {
    val width = image.width
    val height = image.height
    val yPlane = image.planes[0]
    val uPlane = image.planes[1]
    val vPlane = image.planes[2]
    val yBuffer = yPlane.buffer
    val uBuffer = uPlane.buffer
    val vBuffer = vPlane.buffer
    val argb = IntArray(width * height)
    val use709 = height > 576
    var p = 0
    for (row in 0 until height) {
      val yRow = row * yPlane.rowStride
      val uvRow = (row / 2) * uPlane.rowStride
      for (col in 0 until width) {
        val y = (yBuffer.get(yRow + col).toInt() and 0xFF)
        val uIdx = uvRow + (col / 2) * uPlane.pixelStride
        val vIdx = (row / 2) * vPlane.rowStride + (col / 2) * vPlane.pixelStride
        val u = (uBuffer.get(uIdx).toInt() and 0xFF) - 128
        val v = (vBuffer.get(vIdx).toInt() and 0xFF) - 128
        val yy = maxOf(0, y - 16)
        val r: Int; val g: Int; val b: Int
        if (use709) {
          r = (1.164 * yy + 1.596 * v).toInt()
          g = (1.164 * yy - 0.392 * u - 0.813 * v).toInt()
          b = (1.164 * yy + 2.017 * u).toInt()
        } else {
          r = (1.164 * yy + 1.596 * v).toInt()
          g = (1.164 * yy - 0.813 * v - 0.391 * u).toInt()
          b = (1.164 * yy + 2.018 * u).toInt()
        }
        argb[p++] = (0xFF shl 24) or
          (r.coerceIn(0, 255) shl 16) or
          (g.coerceIn(0, 255) shl 8) or
          b.coerceIn(0, 255)
      }
    }
    return Bitmap.createBitmap(argb, width, height, Bitmap.Config.ARGB_8888)
  }
}
