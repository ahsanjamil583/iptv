#Flutter Wrapper
-keep class org.videolan.libvlc.** { *; }

# Keep all app models (Hive, JSON serialization)
-keep class com.nimdechavest.iptvplayer.** { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Keep Hive models and adapters
-keep class * extends io.flutter.plugins.** { *; }
-keep class * implements androidx.annotation.Keep { *; }
-keepattributes *Annotation*

# Keep GetX controllers and view models
-keep class * extends io.flutter.** { *; }
-keep class * extends get.** { *; }

# Keep all model classes (prevents Hive issues)
-keep class ** implements androidx.annotation.Keep
-keep @androidx.annotation.Keep class * { *; }

# Keep isolate entry points (critical for EPG data parsing)
-keep class io.flutter.view.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.embedding.** { *; }

# Keep all fields and methods accessed via reflection
-keepclassmembers class * {
    native <methods>;
}
-keepclassmembers class * {
    public <init>(...);
}

# Prevent obfuscation of enums
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Keep serializable classes
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# Keep Parcelable implementations
-keep class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator *;
}

# Firebase Crashlytics
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# Better Player
-keep class com.google.android.exoplayer2.** { *; }

# RevenueCat
-keep class com.revenuecat.** { *; }

# Google Play Core (deferred components)
-keep class com.google.android.play.core.splitcompat.** { *; }
-keep class com.google.android.play.core.splitinstall.** { *; }
-keep class com.google.android.play.core.tasks.** { *; }
-dontwarn com.google.android.play.core.**