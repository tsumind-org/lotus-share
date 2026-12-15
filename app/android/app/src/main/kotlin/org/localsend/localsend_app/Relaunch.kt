package org.localsend.localsend_app

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log

/// lotus-share: tự mở lại app đúng một lần sau cập nhật một chạm (APP_INTEGRITY.md 2.7.2, HD-0214; mẫu tsuscan `Relaunch.kt`).
///
/// Chỉ mở lại khi chính [UpdateInstaller] gây ra lần cập nhật này: nó ghi [expect] (`versionCode` của gói đã kiểm) ngay trước
/// `commit`, hệ điều hành ghi Lotus Share là bên cài, và lần cập nhật vừa xong. Cài qua adb, trình quản lý tệp, cửa hàng
/// không qua đây ⇒ không tự bật app. Màn hình đang dùng được Dart lưu trước khi cài và mở lại ở lần khởi động này.
object Relaunch {
    private const val TAG = "LotusShareUpdate"
    private const val PREFS = "lotus_share_update"
    private const val KEY_EXPECTED = "expected_version_code"
    private const val KEY_HANDLED = "handled_update_time"

    /// Cửa sổ thời gian sau khi cài xong mà app còn được tự mở lại.
    private const val WINDOW_MS = 5 * 60 * 1000L

    /// Hàm thuần của luật mở lại (dễ đối chiếu với tsuscan `UpdateRules.shouldRelaunch`).
    fun shouldRelaunch(
        installer: String?,
        ownPackage: String,
        versionCode: Long,
        expectedVersionCode: Long,
        lastUpdateTime: Long,
        now: Long,
        handledUpdateTime: Long,
    ): Boolean = installer == ownPackage &&
        expectedVersionCode > 0 &&
        versionCode == expectedVersionCode &&
        lastUpdateTime > 0 &&
        now - lastUpdateTime in 0..WINDOW_MS &&
        handledUpdateTime != lastUpdateTime

    /// Ghi đồng bộ (`commit`): cài đè chính app dừng tiến trình ngay, `apply` có thể chưa kịp xuống đĩa.
    @SuppressLint("ApplySharedPref")
    fun expect(context: Context, versionCode: Long) {
        prefs(context).edit().putLong(KEY_EXPECTED, versionCode).commit()
    }

    fun clearExpected(context: Context) {
        prefs(context).edit().remove(KEY_EXPECTED).apply()
    }

    /// Gọi từ [UpdateStatusActivity] (đang ở trên cùng, được phép mở activity). Lỗi chỉ ghi nhật ký cục bộ.
    fun openIfSelfUpdated(context: Context, source: String) {
        val app = context.applicationContext
        val state = installState(app) ?: return
        val prefs = prefs(app)
        val ok = shouldRelaunch(
            installer = state.installer,
            ownPackage = app.packageName,
            versionCode = state.versionCode,
            expectedVersionCode = prefs.getLong(KEY_EXPECTED, 0),
            lastUpdateTime = state.lastUpdateTime,
            now = System.currentTimeMillis(),
            handledUpdateTime = prefs.getLong(KEY_HANDLED, 0),
        )
        if (!ok) return
        // Đánh dấu TRƯỚC khi mở: không bao giờ mở hai lần cho cùng một lần cập nhật.
        prefs.edit().putLong(KEY_HANDLED, state.lastUpdateTime).remove(KEY_EXPECTED).apply()
        try {
            context.startActivity(
                Intent(app, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            )
            Log.i(TAG, "mở lại sau cập nhật: $source")
        } catch (e: Exception) {
            Log.w(TAG, "không mở lại được ($source): ${e.javaClass.simpleName}")
        }
    }

    /// Gọi khi `MainActivity` tạo xong: lần cập nhật hiện tại coi như đã mở (kể cả khi người dùng tự bấm biểu tượng).
    fun markHandled(context: Context) {
        val app = context.applicationContext
        val state = installState(app) ?: return
        val prefs = prefs(app)
        if (prefs.getLong(KEY_HANDLED, 0) != state.lastUpdateTime) {
            prefs.edit().putLong(KEY_HANDLED, state.lastUpdateTime).apply()
        }
    }

    private class InstallState(val installer: String?, val versionCode: Long, val lastUpdateTime: Long)

    private fun prefs(context: Context) = context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun installState(app: Context): InstallState? = try {
        val pm = app.packageManager
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageInfo(app.packageName, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(app.packageName, 0)
        }
        val installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            pm.getInstallSourceInfo(app.packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            pm.getInstallerPackageName(app.packageName)
        }
        InstallState(installer, UpdateInstaller.versionCode(info), info.lastUpdateTime)
    } catch (e: Exception) {
        null
    }
}
