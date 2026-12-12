# Flutter/Pigeon keep rules for release (R8).
# Pigeon-generated host APIs are reached by reflection-free channels but the
# generated message classes are instantiated by the codec; keep them.
-keep class com.framesnap.frame_extractor.** { *; }
-dontwarn org.jetbrains.kotlin.**
