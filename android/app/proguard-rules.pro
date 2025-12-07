# Flutter & Dart rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.embedding.engine.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }

# Do not obfuscate Flutter JNI methods
-keepclasseswithmembers class * {
    native <methods>;
}

# InAppWebView plugin
-keep class com.pichillilorenzo.flutter_inappwebview.** { *; }
-dontwarn com.pichillilorenzo.**

# AndroidX WebKit
-keep class androidx.webkit.** { *; }
-dontwarn androidx.webkit.**

# WebView internal reflection
-keepclassmembers class android.webkit.** {
    *;
}

# Prevent stripping of annotations (needed for permissions, JS interfaces)
-keepattributes *Annotation*

# OkHttp/Networking (used by WebView & plugins)
-dontwarn okhttp3.**
-keep class okhttp3.** { *; }

# Gson (used internally in some Flutter plugins)
-keep class com.google.gson.** { *; }
-dontwarn com.google.gson.**

# Keep enums (important for settings & config)
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Prevent obfuscation of SharedPreferences
-keep class android.content.SharedPreferences$Editor { *; }
-keep class android.content.SharedPreferences { *; }

# Keep Google Play Core classes
-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# Keep Flutter deferred components
-keep class io.flutter.embedding.engine.deferredcomponents.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# Google Mobile Ads
-keep class com.google.android.gms.ads.** { *; }

# Play Core
-keep class com.google.android.play.core.** { *; }
