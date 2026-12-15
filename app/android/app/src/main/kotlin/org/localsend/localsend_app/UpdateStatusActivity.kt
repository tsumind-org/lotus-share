package org.localsend.localsend_app

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/// lotus-share: activity trung chuyển trong suốt, nhận kết quả phiên `PackageInstaller` (ADR-0004 mục 2.6, APP_INTEGRITY.md
/// 2.7.2). Không xuất ra ngoài (`exported="false"`): chỉ PendingIntent do chính app tạo, hệ điều hành gửi, mở được nó.
/// Hệ điều hành gửi intent nên activity mở được cả khi app ở nền (receiver động thì Android 10+ chặn mở màn hình im lặng).
class UpdateStatusActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Tạo lại sau khi xoay màn hình/khôi phục: kết quả đã xử lý ở lần đầu.
        if (savedInstanceState == null) {
            UpdateInstaller.onStatus(this, intent)
        }
        finish()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        UpdateInstaller.onStatus(this, intent)
        finish()
    }
}
