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

# Flutter plugins (JNI registration). Do NOT blanket-keep io.flutter.** :
# that pins io.flutter.embedding.engine.deferredcomponents
# .PlayStoreDeferredComponentManager, which references the proprietary
# com.google.android.play.core.* (deferred components / split install —
# unused here) and makes F-Droid's check-apk scanner reject the APK.
# JNI-critical embedding classes are kept by the embedding AAR's own
# consumer ProGuard rules.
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

# Google Play Core: the Flutter embedding references Play Core split-install
# classes for deferred components, which this app never enables, and the
# com.google.android.play group is excluded in build.gradle.kts. Tell R8
# not to warn about the absent references.
-dontwarn com.google.android.play.core.**
