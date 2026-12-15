package org.localsend.localsend_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/// lotus-share: hệ điều hành báo app vừa được thay bằng bản mới. Chỉ hiện thông báo dự phòng ([Relaunch.notifyIfSelfUpdated]).
class UpdateReplacedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) Relaunch.notifyIfSelfUpdated(context)
    }
}
