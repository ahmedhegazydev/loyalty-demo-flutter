# ML Kit finds its components by reflection: keep the library itself (app code stays obfuscated)
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common** { *; }
-keep class com.google.firebase.components.** { *; }
