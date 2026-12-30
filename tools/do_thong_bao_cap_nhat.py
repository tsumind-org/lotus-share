"""Đo thông báo "đã cập nhật, chạm để mở" trên máy ảo Android có root (google_apis): cài đè lặp lại, huỷ thông báo ngay sau khi hiện, xem có hiện lại.

Chỉ chạy trên máy ảo. Đặt APK đối chứng ở `t/cu.apk` và APK debug của bản cần thử ở `t/sua.apk`, `adb` trong PATH.
"""
import subprocess
import time


def adb(*a: str) -> str:
    r = subprocess.run(["adb", *a], capture_output=True, text=True, timeout=180)
    return r.stdout + r.stderr


def sh(lenh: str) -> str:
    return adb("shell", lenh)


N = 8
adb("root"); time.sleep(3); adb("wait-for-device")
for ten, tep, CU in (("da-phat-hanh", "t/cu.apk", "com.tsudev.lotusshare"), ("ban-sua", "t/sua.apk", "com.tsumind.lotusshare.debug")):
    print(ten, adb("install", tep).strip()[-80:])
    sh(f"pm grant {CU} android.permission.POST_NOTIFICATIONS")
    vc = sh(f"dumpsys package {CU} | grep -m1 versionCode").split("versionCode=")[1].split()[0]
    # App chưa mở lần nào còn ở trạng thái "stopped": Android không gửi MY_PACKAGE_REPLACED.
    sh(f"monkey -p {CU} -c android.intent.category.LAUNCHER 1"); time.sleep(25)
    sh("input keyevent HOME"); time.sleep(3)
    d = f"/data/data/{CU}/shared_prefs"
    x = f'<map><long name="expected_version_code" value="{vc}" /></map>'
    sh(f"mkdir -p {d}; echo '{x}' > {d}/lotus_share_update.xml; chown -R $(stat -c %u:%g /data/data/{CU}) {d}; chmod 771 {d}; chmod 660 {d}/*; restorecon -R {d}")
    adb("push", tep, "/data/local/tmp/x.apk")
    dat = huy = 0
    for i in range(N):
        sh("logcat -b all -c")
        # Chờ thông báo MỚI được gửi rồi huỷ ngay (INotificationManager.cancelAllNotifications = mã 1), như hệ điều hành làm.
        kq = sh(f"pm install -r -i {CU} /data/local/tmp/x.apk; n=0; while [ $n -lt 60 ]; do "
                f"if logcat -b events -d | grep notification_enqueue | grep -q '{CU},'; then service call notification 1 s16 {CU} i32 0 >/dev/null; echo da-huy; break; fi; "
                "n=$((n+1)); sleep 0.1; done").replace("\n", " ").strip()
        time.sleep(9)
        c = any("NotificationRecord(" in z and f"pkg={CU} " in z and "id=53421" in z for z in sh("dumpsys notification --noredact").splitlines())
        nk = [z for z in sh("logcat -b events -d -v time").splitlines() if CU in z]
        g = sum("notification_enqueue" in z for z in nk); h = sum("notification_canceled" in z for z in nk)
        if i < 2: print("\n".join(nk[-6:]))
        dat += c; huy += h > 0
        print(f"  {i} {kq} còn thông báo: {c} | gửi {g} huỷ {h}", flush=True)
    print(sh(f"dumpsys package {CU} | grep -E 'stopped=|installerPackageName|lastUpdateTime|versionCode'"))
    print(sh(f"ls -lZ {d}; cat {d}/lotus_share_update.xml"))
    print(sh("logcat -d | grep -E 'MY_PACKAGE_REPLACED|LotusShareUpdate|UpdateReplacedReceiver' | tail -8"))
    print(f"KẾT QUẢ {ten}: còn {dat}/{N}, bị huỷ ít nhất một lần {huy}/{N}", flush=True)
