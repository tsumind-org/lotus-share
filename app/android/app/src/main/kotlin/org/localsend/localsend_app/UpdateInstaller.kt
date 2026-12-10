package org.localsend.localsend_app

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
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

/// Mã lỗi trả về Dart (khớp `AndroidInstallResult`).
private const val ERROR_BUSY = "UPDATE_BUSY"
private const val ERROR_REJECTED = "UPDATE_REJECTED"
private const val ERROR_CANCELLED = "UPDATE_CANCELLED"
private const val ERROR_STORAGE = "UPDATE_STORAGE"
private const val ERROR_FAILED = "UPDATE_FAILED"

class UpdateInstaller(context: Context) {
    private val context = context.applicationContext
    private val main = Handler(Looper.getMainLooper())
    private var done: ((String?) -> Unit)? = null
    private var receiver: BroadcastReceiver? = null

    /// Phiên đã `commit`, đang chờ người dùng xác nhận.
    @Volatile
    private var pendingSession: Int? = null

    /// Kiến trúc theo mô tả gói; `null` = không có gói cho máy này.
    fun arch(): String? = when (Build.SUPPORTED_ABIS.firstOrNull()) {
        "arm64-v8a" -> "arm64"
        "armeabi-v7a" -> "armv7"
        "x86_64" -> "x64"
        else -> null
    }

    /// Gọi trên luồng chính. [onDone] nhận `null` khi hệ điều hành báo đã cài, ngược lại là mã lỗi.
    /// Cài đè chính mình thì tiến trình thường bị dừng trước khi kịp nhận kết quả.
    fun install(path: String, sha256: String, onDone: (String?) -> Unit) {
        if (done != null) {
            // Màn xác nhận bị bỏ đi (phím Home...) thì Android không báo gì: Thử lại phải thay được phiên đang chờ.
            val stale = pendingSession
            if (stale == null) {
                onDone(ERROR_BUSY)
                return
            }
            complete(ERROR_CANCELLED)
            runCatching { context.packageManager.packageInstaller.abandonSession(stale) }
        }
        done = onDone
        Thread {
            try {
                val apk = File(path).canonicalFile
                val updateDir = File(context.cacheDir, "update").canonicalFile
                if (apk.parentFile != updateDir || !isAcceptable(apk)) {
                    finish(ERROR_REJECTED)
                } else {
                    commit(apk, sha256)
                }
            } catch (e: IOException) {
                finish(ERROR_STORAGE)
            } catch (e: Exception) {
                finish(ERROR_FAILED)
            }
        }.start()
    }

    private fun finish(error: String?) {
        main.post { complete(error) }
    }

    /// Chỉ gọi trên luồng chính.
    private fun complete(error: String?) {
        receiver?.let { context.unregisterReceiver(it) }
        receiver = null
        pendingSession = null
        val callback = done
        done = null
        callback?.invoke(error)
    }

    /// Đúng gói của chính app, `versionCode` lớn hơn bản đang chạy, người ký duy nhất là chứng thư đã ghim.
    private fun isAcceptable(apk: File): Boolean {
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

    private fun commit(apk: File, sha256: String) {
        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(context.packageName)
        params.setSize(apk.length())
        val sessionId = installer.createSession(params)
        var committed = false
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
                if (hex(digest.digest()) != sha256) {
                    finish(ERROR_REJECTED)
                    return
                }
                registerReceiver(sessionId)
                // Hệ điều hành điền thêm extra vào PendingIntent nên phải "mutable"; intent chỉ gửi trong chính gói này.
                val intent = Intent(ACTION_INSTALL_STATUS).setPackage(context.packageName)
                var flags = PendingIntent.FLAG_UPDATE_CURRENT
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
                session.commit(PendingIntent.getBroadcast(context, sessionId, intent, flags).intentSender)
                committed = true
                pendingSession = sessionId
            }
        } finally {
            if (!committed) {
                installer.abandonSession(sessionId)
            }
        }
    }

    private fun registerReceiver(sessionId: Int) {
        val statusReceiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                if (intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != sessionId) return
                when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
                    // Màn xác nhận bắt buộc của Android; kết quả cuối về sau qua chính receiver này.
                    PackageInstaller.STATUS_PENDING_USER_ACTION -> confirm(ctx, intent)
                    PackageInstaller.STATUS_SUCCESS -> finish(null)
                    PackageInstaller.STATUS_FAILURE_ABORTED -> finish(ERROR_CANCELLED)
                    PackageInstaller.STATUS_FAILURE_STORAGE -> finish(ERROR_STORAGE)
                    else -> finish(ERROR_FAILED)
                }
            }
        }
        val filter = IntentFilter(ACTION_INSTALL_STATUS)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(statusReceiver, filter, null, main, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(statusReceiver, filter, null, main)
        }
        receiver = statusReceiver
    }

    private fun confirm(ctx: Context, status: Intent) {
        @Suppress("DEPRECATION")
        val confirmation = status.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
        if (confirmation == null) {
            finish(ERROR_FAILED)
            return
        }
        try {
            ctx.startActivity(confirmation.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (e: Exception) {
            finish(ERROR_FAILED)
        }
    }

    private fun hex(bytes: ByteArray): String = bytes.joinToString("") { "%02x".format(it) }
}
