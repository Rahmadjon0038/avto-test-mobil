package uz.roadtest.app

import android.content.Context
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

/** Ochilish ekrani ilovada oxirgi tanlangan yorug'/qorong'i rejimda chiqadi. */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (isDarkChosen()) window.setBackgroundDrawableResource(R.color.launch_background_dark)
        rememberSplashTheme()
    }

    // Rejim ilova ichida almashtirilgan bo'lishi mumkin: keyingi ochilish uchun yangilanadi.
    override fun onStop() {
        rememberSplashTheme()
        super.onStop()
    }

    private fun rememberSplashTheme() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setSplashScreenTheme(if (isDarkChosen()) R.style.LaunchThemeDark else R.style.LaunchTheme)
        }
    }

    // Flutter'ning shared_preferences saqlagan joyi (lib/services/theme_mode_store.dart).
    private fun isDarkChosen(): Boolean =
        getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString("flutter.road_test_theme_mode", "light") == "dark"
}
