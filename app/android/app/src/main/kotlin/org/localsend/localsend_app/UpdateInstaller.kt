package org.localsend.localsend_app

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import java.io.File
import java.io.IOException
import java.security.MessageDigest

/// lotus-share: cài APK cập nhật bằng phiên `PackageInstaller` (ADR-0004 mục 2.6).
///
/// Gói đã được lõi Rust kiểm chữ ký mô tả + SHA-256. Ở đây kiểm thêm đúng gói, đúng chứng thư, không hạ cấp, và băm lại
/// trên chính luồng ghi vào phiên - tệp bị tráo giữa lúc kiểm và lúc ghi thì phiên bị huỷ.

/// SHA-256 chứng thư ký APK phát hành - cùng giá trị `ANDROID_CERT_SHA256` của `release-lotus.yml` (test Dart chặn lệch).
private const val PINNED_CERT_SHA256 = "ad1be603b39b0c211c3ac4c4f890e1c85509209807a029380738089399be1f45"
private const val ACTION_INSTALL_STATUS = "org.localsend.localsend_app.UPDATE_INSTALL_STATUS"

/// Khai ở `AndroidManifest.xml` (`protectionLevel="signature"`).
private const val STATUS_PERMISSION_SUFFIX = ".permission.UPDATE_STATUS"

/// Mã lỗi trả về Dart (khớp `AndroidInstallResult`).
private const val ERROR_BUSY = "UPDATE_BUSY"
private const val ERROR_REJECTED = "UPDATE_REJECTED"
private const val ERROR_CANCELLED = "UPDATE_CANCELLED"
private const val ERROR_STORAGE = "UPDATE_STORAGE"
private const val ERROR_FAILED = "UPDATE_FAILED"

/// Mọi trạng thái chỉ đọc/ghi trên luồng chính; luồng nền chỉ kiểm và chép tệp rồi đăng kết quả về.
/// Một đối tượng cho cả tiến trình: Activity tạo lại không được mở lượt cài song song.
object UpdateInstaller {
    private class Attempt(val context: Context, val onDone: (String?) -> Unit) {
        /// Khác `null` sau khi phiên đã `commit`, đang chờ hệ điều hành/người dùng.
        var sessionId: Int? = null
        var receiver: BroadcastReceiver? = null
    }

    private val main = Handler(Looper.getMainLooper())
    private var current: Attempt? = null

    /// Kiến trúc theo mô tả gói; `null` = không có gói cho máy này.
    fun arch(): String? = when (Build.SUPPORTED_ABIS.firstOrNull()) {
        "arm64-v8a" -> "arm64"
        "armeabi-v7a" -> "armv7"
        "x86_64" -> "x64"
        else -> null
    }

    /// Gọi trên luồng chính. [onDone] nhận `null` khi hệ điều hành báo đã cài, ngược lại là mã lỗi.
    /// Cài đè chính mình thì tiến trình thường bị dừng trước khi kịp nhận kết quả.
    fun install(context: Context, path: String, sha256: String, onDone: (String?) -> Unit) {
        val running = current
        if (running != null) {
            // Màn xác nhận bị bỏ đi (phím Home...) thì Android không báo gì: Thử lại phải thay được phiên đang chờ.
            if (running.sessionId == null) {
                onDone(ERROR_BUSY)
                return
            }
            complete(running, ERROR_CANCELLED)
        }
        val attempt = Attempt(context.applicationContext, onDone)
        current = attempt
        Thread {
            try {
                abandonLeftovers(attempt.context)
                val apk = File(path).canonicalFile
                val updateDir = File(attempt.context.cacheDir, "update").canonicalFile
                if (apk.parentFile != updateDir || !isAcceptable(attempt.context, apk)) {
                    finish(attempt, ERROR_REJECTED)
                } else {
                    writeSession(attempt, apk, sha256)
                }
            } catch (e: IOException) {
                finish(attempt, ERROR_STORAGE)
            } catch (e: Exception) {
                finish(attempt, ERROR_FAILED)
            }
        }.start()
    }

    /// Phiên bỏ dở (tiến trình bị dừng, màn xác nhận bị bỏ) còn giữ bản chép APK.
    private fun abandonLeftovers(context: Context) {
        val installer = context.packageManager.packageInstaller
        for (session in installer.mySessions) {
            runCatching { installer.abandonSession(session.sessionId) }
        }
    }

    private fun finish(attempt: Attempt, error: String?) {
        main.post { complete(attempt, error) }
    }

    /// Chỉ gọi trên luồng chính. Kết quả của lượt đã bị thay không được rơi vào lượt mới.
    private fun complete(attempt: Attempt, error: String?) {
        if (current !== attempt) return
        current = null
        attempt.receiver?.let { attempt.context.unregisterReceiver(it) }
        attempt.receiver = null
        attempt.onDone(error)
    }

    /// Đúng gói của chính app, `versionCode` lớn hơn bản đang chạy, người ký duy nhất là chứng thư đã ghim.
    private fun isAcceptable(context: Context, apk: File): Boolean {
        val pm = context.packageManager
        @Suppress("DEPRECATION")
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES or PackageManager.GET_SIGNATURES
        } else {
            PackageManager.GET_SIGNATURES
        }
        val next = pm.getPackageArchiveInfo(apk.path, flags) ?: return false
        val current = pm.getPackageInfo(context.packageName, 0)
        if (next.packageName != context.packageName || versionCode(next) <= versionCode(current)) {
            return false
        }
        // Một số bản Android trả `signingInfo` rỗng cho tệp APK chưa cài - khi đó đọc `signatures`; cả hai rỗng thì từ chối.
        @Suppress("DEPRECATION")
        val signers = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) next.signingInfo?.apkContentsSigners else null)
            ?: next.signatures
        val signer = signers?.singleOrNull() ?: return false
        return hex(MessageDigest.getInstance("SHA-256").digest(signer.toByteArray())) == PINNED_CERT_SHA256
    }

    private fun versionCode(info: PackageInfo): Long {
        @Suppress("DEPRECATION")
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else info.versionCode.toLong()
    }

    private fun writeSession(attempt: Attempt, apk: File, sha256: String) {
        val context = attempt.context
        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(context.packageName)
        params.setSize(apk.length())
        val sessionId = installer.createSession(params)
        var written = false
        try {
            installer.openSession(sessionId).use { session ->
                val digest = MessageDigest.getInstance("SHA-256")
                apk.inputStream().use { input ->
                    session.openWrite("base.apk", 0, apk.length()).use { output ->
                        val buffer = ByteArray(64 * 1024)
                        while (true) {
                            val n = input.read(buffer)
                            if (n < 0) break
                            digest.update(buffer, 0, n)
                            output.write(buffer, 0, n)
                        }
                        session.fsync(output)
                    }
                }
                written = hex(digest.digest()) == sha256
            }
        } finally {
            if (!written) {
                installer.abandonSession(sessionId)
            }
        }
        if (written) {
            main.post { commit(attempt, sessionId) }
        } else {
            finish(attempt, ERROR_REJECTED)
        }
    }

    private fun commit(attempt: Attempt, sessionId: Int) {
        val context = attempt.context
        val installer = context.packageManager.packageInstaller
        if (current !== attempt) {
            runCatching { installer.abandonSession(sessionId) }
            return
        }
        try {
            registerReceiver(attempt, sessionId)
            // Hệ điều hành điền thêm extra vào PendingIntent nên phải "mutable"; intent chỉ gửi trong chính gói này.
            val intent = Intent(ACTION_INSTALL_STATUS).setPackage(context.packageName)
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
            installer.openSession(sessionId).use {
                it.commit(PendingIntent.getBroadcast(context, sessionId, intent, flags).intentSender)
            }
            attempt.sessionId = sessionId
        } catch (e: Exception) {
            runCatching { installer.abandonSession(sessionId) }
            complete(attempt, ERROR_FAILED)
        }
    }

    private fun registerReceiver(attempt: Attempt, sessionId: Int) {
        val context = attempt.context
        val statusReceiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                if (intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != sessionId) return
                when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
                    // Màn xác nhận bắt buộc của Android; kết quả cuối về sau qua chính receiver này.
                    PackageInstaller.STATUS_PENDING_USER_ACTION -> confirm(attempt, intent)
                    PackageInstaller.STATUS_SUCCESS -> complete(attempt, null)
                    PackageInstaller.STATUS_FAILURE_ABORTED -> complete(attempt, ERROR_CANCELLED)
                    PackageInstaller.STATUS_FAILURE_STORAGE -> complete(attempt, ERROR_STORAGE)
                    else -> complete(attempt, ERROR_FAILED)
                }
            }
        }
        val filter = IntentFilter(ACTION_INSTALL_STATUS)
        // Dưới Android 13 receiver đăng ký động mở cho mọi app: chỉ nhận người gửi giữ quyền chữ ký của chính app.
        val permission = context.packageName + STATUS_PERMISSION_SUFFIX
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(statusReceiver, filter, permission, main, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(statusReceiver, filter, permission, main)
        }
        attempt.receiver = statusReceiver
    }

    /// Chỉ mở màn xác nhận của ứng dụng hệ thống, không kèm quyền đọc/ghi URI nào của Lotus Share.
    private fun confirm(attempt: Attempt, status: Intent) {
        @Suppress("DEPRECATION")
        val confirmation = status.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
        val target = confirmation?.let { attempt.context.packageManager.resolveActivity(it, 0)?.activityInfo }
        if (confirmation == null || target == null || target.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM == 0) {
            complete(attempt, ERROR_FAILED)
            return
        }
        confirmation.component = ComponentName(target.packageName, target.name)
        confirmation.flags = Intent.FLAG_ACTIVITY_NEW_TASK
        try {
            attempt.context.startActivity(confirmation)
        } catch (e: Exception) {
            complete(attempt, ERROR_FAILED)
        }
    }

    private fun hex(bytes: ByteArray): String = bytes.joinToString("") { "%02x".format(it) }
}
