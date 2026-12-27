Pod::Spec.new do |s|
  s.name             = 'frame_video'
  s.version          = '0.1.0'
  s.summary          = 'Writes RGBA frames into an H.264 MP4.'
  s.homepage         = 'https://github.com/weaamokok/photo_zone'
  s.license          = { :type => 'Proprietary' }
  s.author           = 'Photo Zone'
  s.source           = { :path => '.' }
  s.source_files     = 'frame_video/Sources/frame_video/**/*.swift'
  s.dependency 'Flutter'
  s.frameworks       = 'AVFoundation', 'Accelerate', 'CoreMedia', 'CoreVideo'
  s.platform         = :ios, '13.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version    = '5.0'
end
