# Keep audio_service / just_audio_background / Media3 classes under R8.
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.ryanheise.just_audio.** { *; }
-dontwarn com.ryanheise.audioservice.**
-dontwarn androidx.media3.**
