# frame_video

Writes RGBA frames into an H.264 MP4 at a fixed frame rate, with the
phone's own encoder: AVAssetWriter on iOS, MediaCodec and MediaMuxer on
Android. No FFmpeg.

```dart
final writer = FrameVideoWriter();
await writer.start(path: out, width: 1080, height: 1440, fps: 30);
await writer.addFrame(rgba, repeat: 21); // one picture held for 21 frames
await writer.finish();
```

Frames are straight RGBA, `width * height * 4` bytes, top row first: what
`ui.Image.toByteData(format: ImageByteFormat.rawRgba)` gives for an opaque
image. One video is written at a time.
