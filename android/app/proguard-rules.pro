# Preserve flutter_local_notifications classes, models, and BroadcastReceivers
-keepattributes Signature,InnerClasses,EnclosingMethod
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep public class * extends android.content.BroadcastReceiver

# Preserve Gson TypeToken subclasses and @SerializedName fields under R8 full mode
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
