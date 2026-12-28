package com.glowlapse.frame_video

import android.media.Image
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** The channel side: every call runs on one thread, so frames reach the
 * encoder in order and the main thread never waits on it. */
class FrameVideoPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var worker: ExecutorService? = null
    private val main = Handler(Looper.getMainLooper())
    private var video: Mp4Video? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        worker = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, "frame_video").also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        worker?.execute { video?.cancel(); video = null }
        worker?.shutdown()
        worker = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val worker = worker ?: return result.error("write_failed", "Detached", null)
        worker.execute {
            try {
                when (call.method) {
                    "start" -> {
                        video?.cancel()
                        video = Mp4Video(
                            path = call.argument<String>("path")!!,
                            width = call.argument<Int>("width")!!,
                            height = call.argument<Int>("height")!!,
                            fps = call.argument<Int>("fps")!!,
                            bitRate = call.argument<Int>("bitRate")!!,
                        )
                    }
                    "addFrame" -> {
                        val video = video ?: error("Not started")
                        video.append(
                            call.argument<ByteArray>("rgba")!!,
                            call.argument<Int>("repeat") ?: 1,
                        )
                    }
                    "finish" -> {
                        val video = video ?: error("Not started")
                        this.video = null
                        video.finish()
                    }
                    "cancel" -> {
                        video?.cancel()
                        video = null
                    }
                    else -> {
                        main.post { result.notImplemented() }
                        return@execute
                    }
                }
                main.post { result.success(null) }
            } catch (e: Exception) {
                video?.cancel()
                video = null
                main.post { result.error("write_failed", e.toString(), null) }
            }
        }
    }
}

/** One MP4 being written: H.264, a fixed frame rate, no audio. */
private class Mp4Video(
    private val path: String,
    private val width: Int,
    private val height: Int,
    private val fps: Int,
    bitRate: Int,
) {
    private val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
    private val muxer: MediaMuxer
    private val info = MediaCodec.BufferInfo()
    private var track = -1
    private var frame = 0L
    private var released = false

    init {
        File(path).delete()
        muxer = MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, width, height).apply {
            setInteger(
                MediaFormat.KEY_COLOR_FORMAT,
                MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible,
            )
            setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
            setInteger(MediaFormat.KEY_FRAME_RATE, fps)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        }
        codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        codec.start()
    }

    fun append(rgba: ByteArray, repeat: Int) {
        require(rgba.size == width * height * 4) {
            "Frame is ${rgba.size} bytes, expected ${width * height * 4}"
        }
        val yuv = Yuv420.from(rgba, width, height)
        repeat(repeat) {
            val index = nextInput()
            yuv.copyInto(codec.getInputImage(index)!!)
            codec.queueInputBuffer(index, 0, width * height * 3 / 2, frame * 1_000_000L / fps, 0)
            frame++
            drain(endOfStream = false)
        }
    }

    fun finish() {
        val index = nextInput()
        codec.queueInputBuffer(
            index, 0, 0, frame * 1_000_000L / fps, MediaCodec.BUFFER_FLAG_END_OF_STREAM,
        )
        drain(endOfStream = true)
        release()
        if (track < 0) error("No frames were written")
    }

    fun cancel() {
        release()
        File(path).delete()
    }

    private fun nextInput(): Int {
        while (true) {
            val index = codec.dequeueInputBuffer(10_000)
            if (index >= 0) return index
            drain(endOfStream = false)
        }
    }

    /** Moves encoded frames into the file. At the end, waits for the last. */
    private fun drain(endOfStream: Boolean) {
        while (true) {
            val index = codec.dequeueOutputBuffer(info, if (endOfStream) 10_000 else 0)
            when {
                index == MediaCodec.INFO_TRY_AGAIN_LATER -> if (!endOfStream) return
                index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                    track = muxer.addTrack(codec.outputFormat)
                    muxer.start()
                }
                index >= 0 -> {
                    val data = codec.getOutputBuffer(index)!!
                    val isConfig = (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0
                    if (!isConfig && info.size > 0 && track >= 0) {
                        data.position(info.offset)
                        data.limit(info.offset + info.size)
                        muxer.writeSampleData(track, data, info)
                    }
                    codec.releaseOutputBuffer(index, false)
                    if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) return
                }
            }
        }
    }

    private fun release() {
        if (released) return
        released = true
        runCatching { codec.stop() }
        runCatching { codec.release() }
        runCatching { if (track >= 0) muxer.stop() }
        runCatching { muxer.release() }
    }
}

/** A frame converted once to BT.601 YUV 4:2:0, then copied into each
 * encoder input image however that encoder lays out its planes. */
private class Yuv420(
    private val width: Int,
    private val height: Int,
    private val y: ByteArray,
    private val u: ByteArray,
    private val v: ByteArray,
) {
    fun copyInto(image: Image) {
        val planes = image.planes
        copyPlane(y, width, height, planes[0])
        copyPlane(u, width / 2, height / 2, planes[1])
        copyPlane(v, width / 2, height / 2, planes[2])
    }

    private fun copyPlane(source: ByteArray, w: Int, h: Int, plane: Image.Plane) {
        val buffer = plane.buffer
        val rowStride = plane.rowStride
        val pixelStride = plane.pixelStride
        for (row in 0 until h) {
            val start = row * rowStride
            if (pixelStride == 1) {
                buffer.position(start)
                buffer.put(source, row * w, w)
            } else {
                for (col in 0 until w) {
                    buffer.put(start + col * pixelStride, source[row * w + col])
                }
            }
        }
    }

    companion object {
        fun from(rgba: ByteArray, width: Int, height: Int): Yuv420 {
            val y = ByteArray(width * height)
            val u = ByteArray(width * height / 4)
            val v = ByteArray(width * height / 4)
            for (row in 0 until height) {
                for (col in 0 until width) {
                    val i = (row * width + col) * 4
                    val r = rgba[i].toInt() and 0xff
                    val g = rgba[i + 1].toInt() and 0xff
                    val b = rgba[i + 2].toInt() and 0xff
                    y[row * width + col] = (((66 * r + 129 * g + 25 * b + 128) shr 8) + 16).toByte()
                    if (row % 2 == 0 && col % 2 == 0) {
                        val c = (row / 2) * (width / 2) + col / 2
                        u[c] = (((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128).toByte()
                        v[c] = (((112 * r - 94 * g - 18 * b + 128) shr 8) + 128).toByte()
                    }
                }
            }
            return Yuv420(width, height, y, u, v)
        }
    }
}
