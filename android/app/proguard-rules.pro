-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keepattributes JavascriptInterface

-keep class io.flutter.** { *; }
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
