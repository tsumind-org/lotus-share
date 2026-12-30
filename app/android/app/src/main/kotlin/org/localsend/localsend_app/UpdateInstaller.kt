package org.localsend.localsend_app

import android.app.ActivityOptions
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import java.io.File
import java.io.IOException
import java.security.MessageDigest

/// lotus-share: cài APK cập nhật bằng phiên `PackageInstaller` (ADR-0004 mục 2.6).
///
/// Gói đã được lõi Rust kiểm chữ ký mô tả + SHA-256. Ở đây kiểm thêm đúng gói, đúng chứng thư, không hạ cấp, và băm lại
/// trên chính luồng ghi vào phiên - tệp bị tráo giữa lúc kiểm và lúc ghi thì phiên bị huỷ.

/// Tên gói cũ, dùng tới bản 26.12.2701. Ứng dụng mang tên mới chỉ tìm gói này để nhắc gỡ.
private const val PREDECESSOR_PACKAGE = "com.tsudev.lotusshare"

/// SHA-256 chứng thư ký tên gói cũ [PREDECESSOR_PACKAGE].
private const val PINNED_CERT_SHA256 = "ad1be603b39b0c211c3ac4c4f890e1c85509209807a029380738089399be1f45"

/// Tên gói đang phát hành (Phase TM7b, ADR-0004 mục 2.10). Bản mang tên cũ cài nó thành ứng dụng mới bên cạnh, vì Android không
/// cho cài đè khi tên gói khác nhau.
private const val SUCCESSOR_PACKAGE = "com.tsumind.lotusshare"

/// SHA-256 chứng thư ký tên gói mới (ADR-0008) - cùng giá trị `ANDROID_CERT_SHA256` của `release-lotus.yml` (test Dart chặn lệch).
/// Mỗi tên gói chỉ nhận đúng khoá của nó.
private const val SUCCESSOR_CERT_SHA256 = "cbc4239d29c0f27b31576e58ea978b60ae63784cd18fb89123542af7b4c0f01c"

/// Mã lỗi trả về Dart (khớp `AndroidInstallResult`).
private const val ERROR_BUSY = "UPDATE_BUSY"
private const val ERROR_REJECTED = "UPDATE_REJECTED"
private const val ERROR_CANCELLED = "UPDATE_CANCELLED"
private const val ERROR_STORAGE = "UPDATE_STORAGE"
private const val ERROR_FAILED = "UPDATE_FAILED"

/// Phiên đã `commit` mà không có kết quả sau chừng này thời gian app ở trước mặt ⇒ coi như kẹt (KN-0063, APP_INTEGRITY.md 2.7.2).
private const val STUCK_TIMEOUT_MS = 60_000L

/// Mọi trạng thái chỉ đọc/ghi trên luồng chính; luồng nền chỉ kiểm và chép tệp rồi đăng kết quả về.
/// Một đối tượng cho cả tiến trình: Activity tạo lại không được mở lượt cài song song.
object UpdateInstaller {
    /// Gói đã qua phép kiểm: của chính app, hoặc của [SUCCESSOR_PACKAGE].
    private class Accepted(val packageName: String, val versionCode: Long)

    private class Attempt(val context: Context, val onDone: (String?) -> Unit) {
        /// Khác `null` sau khi phiên đã `commit`, đang chờ hệ điều hành/người dùng.
        var sessionId: Int? = null

        /// Đã ghi xong nhưng app đang ở nền: Android chặn im lặng màn xác nhận khi `commit` lúc này (KN-0063) ⇒ giữ phiên,
        /// `commit` khi [MainActivity] trở lại RESUMED.
        var waiting: Pair<Int, Accepted>? = null
    }

    private val main = Handler(Looper.getMainLooper())
    private var current: Attempt? = null

    /// [MainActivity] đang RESUMED (chỉ đọc/ghi trên luồng chính).
    private var resumed = false
    private val giveUp = Runnable { giveUpStuckSession() }

    /// Gọi từ [MainActivity.onResume]: `commit` phiên đang chờ, hoặc đếm lại hết giờ cho phiên đã `commit`.
    fun onResumed() {
        resumed = true
        val attempt = current ?: return
        val waiting = attempt.waiting
        if (waiting != null) {
            attempt.waiting = null
            commit(attempt, waiting.first, waiting.second)
        } else if (attempt.sessionId != null) {
            armTimeout()
        }
    }

    /// Gọi từ [MainActivity.onPause]: màn xác nhận của Android che app cũng làm app tạm dừng - không đếm giờ lúc đó.
    fun onPaused() {
        resumed = false
        main.removeCallbacks(giveUp)
    }

    private fun armTimeout() {
        main.removeCallbacks(giveUp)
        main.postDelayed(giveUp, STUCK_TIMEOUT_MS)
    }

    /// Màn xác nhận bị chặn hoặc bị bỏ (phím Home) thì Android không báo gì: huỷ phiên, trả modal về để bấm lại.
    private fun giveUpStuckSession() {
        val attempt = current ?: return
        val sessionId = attempt.sessionId ?: return
        val installer = attempt.context.packageManager.packageInstaller
        // Đã bấm "Cập nhật", hệ điều hành đang cài (tiến độ > 0,8 là giai đoạn cài sau khi ghi) ⇒ chờ thêm, không huỷ ngang.
        val progress = runCatching { installer.getSessionInfo(sessionId)?.progress }.getOrNull()
        if (progress != null && progress > 0.8f) {
            armTimeout()
            return
        }
        runCatching { installer.abandonSession(sessionId) }
        Relaunch.clearExpected(attempt.context)
        complete(attempt, ERROR_CANCELLED)
    }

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
                val next = accepted(attempt.context, apk)
                if (next == null) {
                    finish(attempt, ERROR_REJECTED)
                } else {
                    writeSession(attempt, apk, sha256, next)
                }
            } catch (e: IOException) {
                finish(attempt, ERROR_STORAGE)
            } catch (e: Exception) {
                finish(attempt, ERROR_FAILED)
            }
        }.start()
    }

    /// Gói đã tải cập nhật chính app (`self`) hay là ứng dụng mang tên mới (`successor`)? `null` = không qua phép kiểm.
    /// Chỉ để chọn lời hướng dẫn; [install] tự kiểm lại từ đầu. Gọi và trả kết quả trên luồng chính.
    fun inspect(context: Context, path: String, onDone: (String?) -> Unit) {
        val app = context.applicationContext
        Thread {
            val next = runCatching { accepted(app, File(path).canonicalFile) }.getOrNull()
            val kind = when (next?.packageName) {
                null -> null
                app.packageName -> "self"
                else -> "successor"
            }
            main.post { onDone(kind) }
        }.start()
    }

    /// Ứng dụng mang tên mới đã cài và đúng chứng thư ghim (gói lạ trùng tên thì không tính).
    fun successorInstalled(context: Context): Boolean {
        if (context.packageName == SUCCESSOR_PACKAGE) return false
        return runCatching {
            signedByPinned(context.packageManager.getPackageInfo(SUCCESSOR_PACKAGE, signatureFlags())) == true
        }.getOrDefault(false)
    }

    /// Mở ứng dụng mang tên mới; `false` = chưa cài hoặc không mở được.
    fun openSuccessor(activity: Context): Boolean {
        if (!successorInstalled(activity)) return false
        val intent = activity.packageManager.getLaunchIntentForPackage(SUCCESSOR_PACKAGE) ?: return false
        return runCatching { activity.startActivity(intent) }.isSuccess
    }

    /// Bản mang tên cũ còn trên máy và đúng chứng thư của nó. Chỉ có nghĩa ở ứng dụng mang tên mới.
    fun predecessorInstalled(context: Context): Boolean {
        if (context.packageName != SUCCESSOR_PACKAGE) return false
        return runCatching {
            signedByPinned(context.packageManager.getPackageInfo(PREDECESSOR_PACKAGE, signatureFlags())) == true
        }.getOrDefault(false)
    }

    /// Trang thông tin ứng dụng của bản cũ, nơi có nút Gỡ cài đặt; `false` = không còn trên máy hoặc không mở được.
    fun openPredecessorDetails(activity: Context): Boolean {
        if (!predecessorInstalled(activity)) return false
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", PREDECESSOR_PACKAGE, null))
        return runCatching { activity.startActivity(intent) }.isSuccess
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
        main.removeCallbacks(giveUp)
        attempt.waiting?.let { waiting ->
            attempt.waiting = null
            runCatching { attempt.context.packageManager.packageInstaller.abandonSession(waiting.first) }
        }
        attempt.onDone(error)
    }

    /// Nằm trong thư mục đệm cập nhật, mang tên của chính app hoặc [SUCCESSOR_PACKAGE], `versionCode` lớn hơn bản đang chạy,
    /// người ký duy nhất là chứng thư ghim cho tên gói đó. `null` = từ chối.
    private fun accepted(context: Context, apk: File): Accepted? {
        if (apk.parentFile != File(context.cacheDir, "update").canonicalFile) return null
        val pm = context.packageManager
        val next = pm.getPackageArchiveInfo(apk.path, signatureFlags()) ?: return null
        val current = pm.getPackageInfo(context.packageName, 0)
        if (next.packageName != context.packageName && next.packageName != SUCCESSOR_PACKAGE) return null
        if (versionCode(next) <= versionCode(current)) return null
        return if (signedByPinned(next) == true) Accepted(next.packageName, versionCode(next)) else null
    }

    @Suppress("DEPRECATION")
    private fun signatureFlags(): Int = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
        PackageManager.GET_SIGNING_CERTIFICATES or PackageManager.GET_SIGNATURES
    } else {
        PackageManager.GET_SIGNATURES
    }

    /// Bản đang chạy có đúng chứng thư phát hành không (APP_INTEGRITY 2.3, HD-0211): `official`, `unofficial`, hoặc
    /// `unknown` khi không đọc được chữ ký - Dart coi `unknown` như `unofficial` (đóng an toàn).
    fun selfSignature(context: Context): String {
        return try {
            val info = context.packageManager.getPackageInfo(context.packageName, signatureFlags())
            when (signedByPinned(info)) {
                true -> "official"
                false -> "unofficial"
                null -> "unknown"
            }
        } catch (e: Exception) {
            "unknown"
        }
    }

    /// Người ký duy nhất là chứng thư ghim cho tên gói của [info]? `null` = không đọc được người ký nào.
    /// Một số bản Android trả `signingInfo` rỗng cho tệp APK chưa cài - khi đó đọc `signatures`.
    private fun signedByPinned(info: PackageInfo): Boolean? {
        @Suppress("DEPRECATION")
        val signers = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.signingInfo?.apkContentsSigners else null)
            ?.takeIf { it.isNotEmpty() }
            ?: info.signatures?.takeIf { it.isNotEmpty() }
            ?: return null
        val signer = signers.singleOrNull() ?: return false
        val pinned = if (info.packageName == SUCCESSOR_PACKAGE) SUCCESSOR_CERT_SHA256 else PINNED_CERT_SHA256
        return hex(MessageDigest.getInstance("SHA-256").digest(signer.toByteArray())) == pinned
    }

    internal fun versionCode(info: PackageInfo): Long {
        @Suppress("DEPRECATION")
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else info.versionCode.toLong()
    }

    private fun writeSession(attempt: Attempt, apk: File, sha256: String, next: Accepted) {
        val context = attempt.context
        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(next.packageName)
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
            main.post { commitWhenResumed(attempt, sessionId, next) }
        } else {
            finish(attempt, ERROR_REJECTED)
        }
    }

    private fun commitWhenResumed(attempt: Attempt, sessionId: Int, next: Accepted) {
        if (current === attempt && !resumed) {
            attempt.waiting = Pair(sessionId, next)
        } else {
            commit(attempt, sessionId, next)
        }
    }

    private fun commit(attempt: Attempt, sessionId: Int, next: Accepted) {
        val context = attempt.context
        val installer = context.packageManager.packageInstaller
        if (current !== attempt) {
            runCatching { installer.abandonSession(sessionId) }
            return
        }
        try {
            // Ứng dụng mang tên mới không thay tiến trình này: không có gì để tự mở lại.
            if (next.packageName == context.packageName) Relaunch.expect(context, next.versionCode) else Relaunch.clearExpected(context)
            // Kết quả về activity trung chuyển (không xuất ra ngoài): cài đè chính app thì receiver động chết theo tiến trình cũ.
            // Hệ điều hành điền thêm extra nên PendingIntent phải "mutable"; intent chỉ đích danh activity của chính gói này.
            val intent = Intent(context, UpdateStatusActivity::class.java)
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
            installer.openSession(sessionId).use {
                it.commit(PendingIntent.getActivity(context, sessionId, intent, flags, creatorOptions()).intentSender)
            }
            attempt.sessionId = sessionId
            if (resumed) armTimeout()
        } catch (e: Exception) {
            runCatching { installer.abandonSession(sessionId) }
            complete(attempt, ERROR_FAILED)
        }
    }

    /// Hệ điều hành gửi PendingIntent mà KHÔNG cho mượn quyền mở màn hình; app nhắm Android 15+ mặc định cũng không cho ⇒ phải
    /// cho phép rõ ràng, nếu không màn xác nhận cài bị chặn im lặng kể cả khi app đang mở. Intent chỉ đích danh activity nội bộ.
    private fun creatorOptions(): Bundle? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return null
        @Suppress("DEPRECATION")
        return ActivityOptions.makeBasic()
            .setPendingIntentCreatorBackgroundActivityStartMode(ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED)
            .toBundle()
    }

    /// Kết quả phiên cài, do [UpdateStatusActivity] chuyển tới (luồng chính). [activity] đang ở trên cùng nên mở được màn xác
    /// nhận của Android và mở lại app.
    fun onStatus(activity: Context, intent: Intent) {
        val sessionId = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1)
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)
        val attempt = current
        if (attempt == null || attempt.sessionId != sessionId) {
            // Tiến trình mới sau khi cài đè chính mình: không còn lượt nào đang chờ.
            if (status == PackageInstaller.STATUS_SUCCESS) Relaunch.openIfSelfUpdated(activity, "install-status")
            return
        }
        when (status) {
            // Màn xác nhận bắt buộc của Android; kết quả cuối về sau qua chính activity này.
            PackageInstaller.STATUS_PENDING_USER_ACTION -> confirm(activity, attempt, intent)
            PackageInstaller.STATUS_SUCCESS -> complete(attempt, null)
            PackageInstaller.STATUS_FAILURE_ABORTED -> complete(attempt, ERROR_CANCELLED)
            PackageInstaller.STATUS_FAILURE_STORAGE -> complete(attempt, ERROR_STORAGE)
            else -> complete(attempt, ERROR_FAILED)
        }
        if (status != PackageInstaller.STATUS_PENDING_USER_ACTION && status != PackageInstaller.STATUS_SUCCESS) {
            Relaunch.clearExpected(activity)
        }
    }

    /// Chỉ mở màn xác nhận của ứng dụng hệ thống, không kèm quyền đọc/ghi URI nào của Lotus Share.
    private fun confirm(activity: Context, attempt: Attempt, status: Intent) {
        @Suppress("DEPRECATION")
        val confirmation = status.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
        val target = confirmation?.let { attempt.context.packageManager.resolveActivity(it, 0)?.activityInfo }
        if (confirmation == null || target == null || target.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM == 0) {
            complete(attempt, ERROR_FAILED)
            return
        }
        confirmation.component = ComponentName(target.packageName, target.name)
        // CLEAR_TASK: trình cài của lượt trước (bị bỏ bằng phím Home, hoặc còn trang "Cho phép từ nguồn này") vẫn giữ tác vụ của nó;
        // chỉ NEW_TASK thì Android đưa màn cũ đó lên thay vì mở màn xác nhận của phiên này.
        confirmation.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        try {
            activity.startActivity(confirmation)
        } catch (e: Exception) {
            complete(attempt, ERROR_FAILED)
        }
    }

    private fun hex(bytes: ByteArray): String = bytes.joinToString("") { "%02x".format(it) }
}
