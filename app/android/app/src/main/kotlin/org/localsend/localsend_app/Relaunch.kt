package org.localsend.localsend_app

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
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
    private const val CHANNEL = "lotus_share_update"
    private const val NOTIFICATION_ID = 53421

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

    private fun isPending(app: Context, state: InstallState): Boolean {
        val prefs = prefs(app)
        return shouldRelaunch(
            installer = state.installer,
            ownPackage = app.packageName,
            versionCode = state.versionCode,
            expectedVersionCode = prefs.getLong(KEY_EXPECTED, 0),
            lastUpdateTime = state.lastUpdateTime,
            now = System.currentTimeMillis(),
            handledUpdateTime = prefs.getLong(KEY_HANDLED, 0),
        )
    }

    /// Gọi từ [UpdateStatusActivity] (đang ở trên cùng, được phép mở activity). Lỗi chỉ ghi nhật ký cục bộ.
    fun openIfSelfUpdated(context: Context, source: String) {
        val app = context.applicationContext
        val state = installState(app) ?: return
        if (!isPending(app, state)) return
        // Không đánh dấu ở đây: lệnh mở có thể bị chặn im lặng, khi đó thông báo dự phòng vẫn phải hiện. `MainActivity` mở thật mới
        // gọi [markHandled]; activity này là `singleTask` nên gọi hai lần cũng chỉ có một màn hình.
        try {
            context.startActivity(
                Intent(app, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            )
            Log.i(TAG, "mở lại sau cập nhật: $source")
        } catch (e: Exception) {
            Log.w(TAG, "không mở lại được ($source): ${e.javaClass.simpleName}")
        }
    }

    /// Dự phòng khi Android chặn mở màn hình từ nền: thông báo "đã cập nhật, chạm để mở". Cùng luật [shouldRelaunch]; app mở được
    /// bằng đường nào thì [markHandled] cũng gỡ thông báo. Không tự `startActivity` ở đây (từ nền, Android 10+ chặn im lặng).
    /// Trả về đã gọi gửi thông báo hay chưa (người dùng tắt quyền thông báo thì hệ điều hành bỏ qua, vẫn trả `true`).
    fun notifyIfSelfUpdated(context: Context): Boolean {
        val app = context.applicationContext
        val state = installState(app) ?: return false
        if (!isPending(app, state)) return false
        val manager = app.getSystemService(NotificationManager::class.java) ?: return false
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, app.getString(R.string.update_channel), NotificationManager.IMPORTANCE_HIGH),
            )
            Notification.Builder(app, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(app).setPriority(Notification.PRIORITY_HIGH)
        }
        val open = PendingIntent.getActivity(
            app,
            0,
            Intent(app, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        try {
            manager.notify(
                NOTIFICATION_ID,
                builder.setSmallIcon(R.drawable.ic_update_done)
                    .setContentTitle(app.getString(R.string.update_done_title))
                    .setContentText(app.getString(R.string.update_done_text))
                    .setContentIntent(open)
                    .setAutoCancel(true)
                    .build(),
            )
            return true
        } catch (e: Exception) {
            Log.w(TAG, "không hiện được thông báo đã cập nhật: ${e.javaClass.simpleName}")
            return false
        }
    }

    /// Hiện lại thông báo bị hệ điều hành huỷ ngay sau khi cài đè ([UpdateReplacedReceiver]); app đã mở thì thôi.
    fun restoreNotification(context: Context) {
        val manager = context.applicationContext.getSystemService(NotificationManager::class.java) ?: return
        val shown = runCatching { manager.activeNotifications.any { it.id == NOTIFICATION_ID } }.getOrDefault(true)
        if (!shown) notifyIfSelfUpdated(context)
    }

    /// Gọi khi `MainActivity` tạo xong: lần cập nhật hiện tại coi như đã mở (kể cả khi người dùng tự bấm biểu tượng).
    fun markHandled(context: Context) {
        val app = context.applicationContext
        app.getSystemService(NotificationManager::class.java)?.cancel(NOTIFICATION_ID)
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
