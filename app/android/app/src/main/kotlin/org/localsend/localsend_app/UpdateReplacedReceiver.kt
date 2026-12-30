package org.localsend.localsend_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper

/// lotus-share: hệ điều hành báo app vừa được thay bằng bản mới. Chỉ hiện thông báo dự phòng ([Relaunch.notifyIfSelfUpdated]).
///
/// Khi cài đè, Android huỷ mọi thông báo của gói (REASON_PACKAGE_CHANGED), có lúc SAU khi receiver này đã hiện thông báo: đo trên
/// Android 14 mất 3 trên 12 lượt, muộn nhất gần 1 giây. Vì vậy hiện ngay rồi kiểm lại, bị huỷ thì hiện lại.
/// Giới hạn: người dùng vuốt bỏ trong 6 giây đầu thì thông báo cũng hiện lại (tối đa ba lần).
class UpdateReplacedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        if (!Relaunch.notifyIfSelfUpdated(context)) return
        // Giữ tiến trình tới lần kiểm cuối; tổng thời gian dưới hạn 10 giây của broadcast.
        val result = goAsync()
        val handler = Handler(Looper.getMainLooper())
        for (delay in RECHECK_MS) {
            handler.postDelayed({ Relaunch.restoreNotification(context) }, delay)
        }
        handler.postDelayed({ result.finish() }, RECHECK_MS.last() + 200)
    }

    private companion object {
        val RECHECK_MS = longArrayOf(1500, 3500, 6000)
    }
}
