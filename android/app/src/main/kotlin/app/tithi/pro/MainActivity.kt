package app.tithi.pro

import android.content.res.Configuration
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        // Before super so the window is already laid out edge-to-edge for the
        // very first frame, including the launch-theme window.
        applyEdgeToEdge()
        super.onCreate(savedInstanceState)
        applyLaunchSystemBarIcons()
    }

    override fun onPostResume() {
        super.onPostResume()
        // Flutter's non-edge-to-edge fallback restores the decor-view flags on
        // every resume. `SystemUiMode.edgeToEdge` (requested from Dart in
        // AppBootstrap) makes the engine re-apply the modern API itself from
        // API 29 up, but below that the mode is unsupported, so keep the
        // window behind the navigation bar here.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            applyEdgeToEdge()
        }
    }

    /**
     * Edge-to-edge opt-in equivalent to `androidx.activity.enableEdgeToEdge()`.
     *
     * `FlutterActivity` extends `android.app.Activity`, not
     * `ComponentActivity`, so the ActivityX extension cannot be called. Both
     * system bars are transparent and, from API 29, their automatic contrast
     * scrim is disabled: the app's background paints through the gesture and
     * 3-button navigation area instead of showing a bar behind it.
     */
    private fun applyEdgeToEdge() {
        // Below API 30 this only adds the LAYOUT_* flags; it leaves the
        // SYSTEM_UI_FLAG_LIGHT_* bits alone, so the bar icon colours Dart set
        // through SystemChrome survive a re-apply on resume.
        WindowCompat.setDecorFitsSystemWindows(window, false)

        window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS)
        window.statusBarColor = Color.TRANSPARENT
        // Dark navigation icons (`SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR`) only
        // exist from API 26, so a transparent bar would hide the buttons over
        // light content below that. Older devices keep the platform bar.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            window.navigationBarColor = Color.TRANSPARENT
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isStatusBarContrastEnforced = false
            window.isNavigationBarContrastEnforced = false
        }
    }

    /**
     * Match the system bar icons to the launch theme before Flutter's first
     * frame. Dart re-applies the effective app theme in `AppBootstrap`.
     */
    private fun applyLaunchSystemBarIcons() {
        val nightMode = resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK
        val lightIcons = nightMode == Configuration.UI_MODE_NIGHT_YES
        WindowCompat.getInsetsController(window, window.decorView).apply {
            isAppearanceLightStatusBars = !lightIcons
            isAppearanceLightNavigationBars = !lightIcons
        }
    }
}
