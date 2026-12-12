package app.privacycam.photo.redactor

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var videoBridge: PrivacyCamVideoBridge? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Android 15 enforces edge-to-edge for target SDK 35+. Enabling it
        // explicitly keeps the same inset behavior on older Android versions,
        // while Flutter's SafeArea widgets protect interactive content.
        WindowCompat.setDecorFitsSystemWindows(window, false)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        videoBridge = PrivacyCamVideoBridge(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger,
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        videoBridge?.dispose()
        videoBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
