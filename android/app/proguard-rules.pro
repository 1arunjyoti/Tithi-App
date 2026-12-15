# Geolocator - Keep all geolocator classes
-keep class com.baseflow.geolocator.** { *; }

# Android Location classes
-keep class android.location.** { *; }

# OkHttp (used by HTTP clients for API calls)
-dontwarn okhttp3.**
-dontwarn okio.**
-keep class okhttp3.** { *; }
-keep interface okhttp3.** { *; }

# Flutter Local Notifications
-keep class com.dexterous.** { *; }

# WorkManager background callback isolate support
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**

# Nominatim Geocoding
-keep class com.nominatim.** { *; }

# General Flutter rule
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Prevent stripping of model classes used in JSON serialization
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Keep enums
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Google Play Core: the Flutter engine classes kept above
# (FlutterPlayStoreSplitApplication, PlayStoreDeferredComponentManager)
# reference Play Core, but the proprietary play-core libraries are not
# depended on. Deferred components are never enabled, so those classes are
# never loaded at runtime; suppress R8's missing-class errors for them.
-dontwarn com.google.android.play.core.**
