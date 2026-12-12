-keep class ai.onnxruntime.** { *; }

# Firebase discovers ML Kit registrars by name and calls their no-arg constructors
# reflectively. Keeping the class name alone lets R8 strip those constructors.
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    public <init>();
}

# PrivacyCam uses share_handler only for incoming media. Its optional
# recordSentMessage API creates Android conversation shortcuts and decodes a
# caller-supplied icon at full size. Declaring that unused API side-effect-free
# lets R8 remove its bitmap decoder from release builds.
-assumenosideeffects class com.shoutsocial.share_handler.ShareHandlerPlugin {
    void recordSentMessage(com.shoutsocial.share_handler.Messages$SharedMedia);
}

# google_mlkit_text_recognition exposes optional script recognizers through one
# bridge. PrivacyCam bundles the Latin recognizer only, so R8 may safely ignore
# the absent optional modules.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
