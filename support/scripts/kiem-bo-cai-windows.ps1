<#
.SYNOPSIS
  Kiểm bộ cài Inno theo người dùng + bước chuyển từ bản cài cũ (CN2, ADR-0004) trên máy Windows dùng một lần (runner CI).

.DESCRIPTION
  CÀI THẬT vào máy đang chạy (HKCU, HKLM, tường lửa, Start Menu) - chỉ chạy trên runner CI, KHÔNG chạy trên máy người dùng.
  Ca 1: bản cũ cài theo người dùng ở {userpf}\Lotus Share + khoá Run + lối tắt Gửi tới => bản mới cài ngầm chuyển sang
        {userpf}\TsuMIND\Lotus Share, gỡ bản cũ, ghi lại khoá Run/Gửi tới trỏ tới .exe mới, không đụng HKLM/tường lửa.
  Ca 2: cập nhật ngầm cùng thư mục => không bước chuyển, không bước nâng quyền.
  Ca 3: gỡ ngầm => sạch thư mục, khoá gỡ cài đặt, khoá Run.
  Ca 4: bản cũ cài theo máy ({commonpf}\Lotus Share, có quy tắc tường lửa) => bản mới cài ngầm gỡ bản theo máy và tạo quy
        tắc tường lửa cho .exe mới trong MỘT bước nâng quyền (runner không bật hộp thoại UAC).
  Ca 5: còn bản theo máy (lần trước từ chối UAC) + đã có bản ở chỗ mới => cập nhật ngầm không bước nâng quyền.
  Ca 6: cập nhật ngầm có /MOLAI=1 (app gọi) => chạy lại lotus_share.exe; không có cờ (ca 2) => không chạy.
  Ca 8: thư mục cài qua /DIR= có dấu cách, ' và ’ => bước nâng quyền vẫn đúng tệp; khoá Run trỏ thư mục bản theo máy được chuyển;
        lối tắt Gửi tới trỏ chỗ khác giữ nguyên.
  Ca 7: đã cài bản mới hơn => bộ cài cũ hơn chạy ngầm thoát mã 1, không đè (chống hạ cấp lần hai).
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory)] [string]$OldSetup,
  [Parameter(Mandatory)] [string]$NewSetup,
  # Bộ cài cùng mã, phiên bản cao hơn (iscc /DMyAppVersion=...), cho ca 7.
  [Parameter(Mandatory)] [string]$HigherSetup
)

$ErrorActionPreference = 'Stop'
$AppKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{21D09887-EE8E-478B-B43F-BD492DE6EFE3}_is1'
$RunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$OldUserDir = Join-Path $env:LOCALAPPDATA 'Programs\Lotus Share'
$NewDir = Join-Path $env:LOCALAPPDATA 'Programs\TsuMIND\Lotus Share'
$NewExe = Join-Path $NewDir 'lotus_share.exe'
$Programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$SendTo = Join-Path $env:APPDATA 'Microsoft\Windows\SendTo\lotus-share.lnk'
$script:loi = 0
$LogDir = Join-Path $env:RUNNER_TEMP 'inno-log'
New-Item -ItemType Directory -Force $LogDir | Out-Null
$script:soLog = 0
# Runner mới có thể chưa có khoá Run / thư mục SendTo (máy người dùng luôn có).
if (-not (Test-Path $RunKey)) { New-Item -Path $RunKey -Force | Out-Null }
New-Item -ItemType Directory -Force (Split-Path $SendTo) | Out-Null

function Dat([bool]$ok, [string]$m) {
  if ($ok) { Write-Host "  ĐẠT  $m" } else { Write-Host "  TRƯỢT $m" -ForegroundColor Red; $script:loi++ }
}

function Chay([string]$exe, [string[]]$thamSo) {
  $p = Start-Process -FilePath $exe -ArgumentList $thamSo -Wait -PassThru
  if ($p.ExitCode -ne 0) { throw "$exe $($thamSo -join ' ') thoát mã $($p.ExitCode)" }
}

# Trình gỡ Inno chép mình sang %TEMP%, chạy bản chép rồi thoát ngay: chờ bản chép xoá xong unins000.exe (tối đa 60 giây).
function GoNgam([string]$thuMuc) {
  $un = Join-Path $thuMuc 'unins000.exe'
  Chay $un @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART')
  for ($i = 0; $i -lt 120 -and (Test-Path -LiteralPath $un); $i++) { Start-Sleep -Milliseconds 500 }
  if (Test-Path -LiteralPath $un) { throw "Trình gỡ chưa xong sau 60 giây: $un" }
}

# Cài bản mới, trả đường dẫn log Inno (để kiểm có/không bước nâng quyền theo dấu ASCII [elevate-run]).
function CaiMoi([string[]]$them = @()) {
  $script:soLog++
  $log = Join-Path $LogDir "moi-$script:soLog.log"
  Chay $NewSetup (@('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=`"$log`"") + $them)
  return $log
}

function CoNangQuyen([string]$log) { [bool](Select-String -Path $log -SimpleMatch '[elevate-run]' -Quiet) }

# Log Inno có mục [Run] chạy lotus_share.exe (tải giả không phải .exe thật nên chỉ kiểm bộ cài có chạy hay không).
function CoMoLai([string]$log) {
  # Phân biệt hoa/thường: dòng chép tệp "Dest filename: ..." cũng chứa đường dẫn này.
  [bool](Select-String -Path $log -SimpleMatch '-- Run entry --' -CaseSensitive -Quiet) -and
    [bool](Select-String -Path $log -SimpleMatch "Filename: $NewExe" -CaseSensitive -Quiet)
}

function GiaTriRun() { (Get-ItemProperty $RunKey -Name 'lotus-share' -ErrorAction SilentlyContinue).'lotus-share' }

function KiemRun([string]$mong, [string]$m) {
  $co = GiaTriRun
  Dat ($co -eq $mong) "$m (có: '$co')"
}

function DichLoiTat([string]$lnk) {
  if (-not (Test-Path $lnk)) { return '' }
  return (New-Object -ComObject WScript.Shell).CreateShortcut($lnk).TargetPath
}

function QuyTacTuongLua([string]$exe) {
  @(Get-NetFirewallApplicationFilter -ErrorAction SilentlyContinue | Where-Object { $_.Program -eq $exe })
}

Write-Host '== Ca 1: chuyển từ bản cũ cài theo người dùng, bằng tiếng Anh'
Chay $OldSetup @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CURRENTUSER', '/LANG=english')
$oldExe = Join-Path $OldUserDir 'lotus_share.exe'
if (-not (Test-Path $oldExe)) { throw "Bản cũ không cài vào $OldUserDir" }
if ((Get-ItemProperty "HKCU:\$AppKey")."Inno Setup: Language" -ne 'english') { throw 'Bản cũ không ghi ngôn ngữ english' }
Set-ItemProperty $RunKey -Name 'lotus-share' -Value "`"$oldExe`" --hidden"
$ws = New-Object -ComObject WScript.Shell
$s = $ws.CreateShortcut($SendTo); $s.TargetPath = $oldExe; $s.Save()

$log = CaiMoi
Dat (Test-Path $NewExe) "chương trình ở $NewDir"
Dat (-not (CoNangQuyen $log)) 'không bước nâng quyền (chỉ bản theo người dùng cũ)'
Dat (-not (Test-Path $oldExe)) "bản cũ ở $OldUserDir đã gỡ"
$k = Get-ItemProperty "HKCU:\$AppKey" -ErrorAction SilentlyContinue
Dat ($k -and $k.'Inno Setup: App Path' -eq $NewDir) 'khoá gỡ cài đặt HKCU trỏ thư mục mới'
Dat ($k -and $k.'Inno Setup: Language' -eq 'vietnamese') 'nâng cấp từ bản cài tiếng Anh vẫn dùng tiếng Việt'
Dat (-not (Test-Path "HKLM:\$AppKey")) 'không có khoá gỡ cài đặt HKLM'
Dat (Test-Path (Join-Path $Programs 'TsuMIND\Lotus Share.lnk')) 'lối tắt trong nhóm Start Menu TsuMIND'
Dat (-not (Test-Path (Join-Path $Programs 'Lotus Share.lnk'))) 'không còn lối tắt ở gốc Start Menu'
KiemRun "`"$NewExe`" --hidden" 'khoá tự khởi động trỏ .exe mới, giữ cờ --hidden'
Dat (-not (Select-String -Path $log -SimpleMatch 'Khoá tự khởi động vẫn còn' -Quiet)) 'bộ cài chờ trình gỡ bản cũ xoá xong khoá Run rồi mới ghi lại'
Dat ((DichLoiTat $SendTo) -eq $NewExe) 'lối tắt Gửi tới trỏ .exe mới'
Dat ((QuyTacTuongLua $NewExe).Count -eq 0) 'cài ngầm không chuyển từ bản theo máy => không bước nâng quyền, không quy tắc tường lửa'

Write-Host '== Ca 2: cập nhật ngầm cùng thư mục'
$log = CaiMoi
Dat (Test-Path $NewExe) 'vẫn ở thư mục mới'
Dat (-not (CoNangQuyen $log)) 'log không có bước nâng quyền'
Dat ((QuyTacTuongLua $NewExe).Count -eq 0) 'không bước nâng quyền khi cập nhật ngầm'
KiemRun "`"$NewExe`" --hidden" 'khoá tự khởi động giữ nguyên'
Dat (-not (CoMoLai $log)) 'không có /MOLAI=1 => không tự mở app'

Write-Host '== Ca 6: cập nhật một chạm từ app (/MOLAI=1) tự mở lại'
$script:soLog++
$log = Join-Path $LogDir "moi-$script:soLog.log"
# Tải giả không chạy được => bộ cài báo lỗi mục [Run] (đã chặn hộp thoại); mã thoát không phải điều cần kiểm ở đây.
Start-Process -FilePath $NewSetup -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/MOLAI=1', "/LOG=`"$log`"") -Wait | Out-Null
Dat (CoMoLai $log) 'có /MOLAI=1 => chạy lại lotus_share.exe sau khi cài'

Write-Host '== Ca 7: không hạ cấp khi cập nhật ngầm'
Chay $HigherSetup @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART')
$cao = (Get-ItemProperty "HKCU:\$AppKey").DisplayVersion
$script:soLog++
$log = Join-Path $LogDir "moi-$script:soLog.log"
$p = Start-Process -FilePath $NewSetup -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/MOLAI=1', "/LOG=`"$log`"") -Wait -PassThru
Dat ($p.ExitCode -eq 1) "bộ cài cũ hơn thoát mã 1 (được $($p.ExitCode))"
Dat ((Get-ItemProperty "HKCU:\$AppKey").DisplayVersion -eq $cao) "phiên bản đã cài giữ nguyên $cao"
Dat ([bool](Select-String -Path $log -SimpleMatch '[ha-cap]' -Quiet)) 'log ghi lý do dừng'
Dat ([bool](Select-String -Path $log -SimpleMatch '[mo-lai-ban-cu]' -Quiet)) 'cài bị dừng => mở lại bản đang có, app không biến mất'

Write-Host '== Ca 3: gỡ ngầm'
GoNgam $NewDir
Dat (-not (Test-Path $NewExe)) 'đã xoá chương trình'
Dat (-not (Test-Path "HKCU:\$AppKey")) 'đã xoá khoá gỡ cài đặt'
Dat ($null -eq (Get-ItemProperty $RunKey -Name 'lotus-share' -ErrorAction SilentlyContinue)) 'đã xoá khoá tự khởi động'
Remove-Item $SendTo -ErrorAction SilentlyContinue

Write-Host '== Ca 4: chuyển từ bản cũ cài theo máy'
Chay $OldSetup @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/ALLUSERS', '/TASKS=firewall')
$machineExe = Join-Path $env:ProgramFiles 'Lotus Share\lotus_share.exe'
if (-not (Test-Path $machineExe)) { throw "Bản cũ không cài vào $machineExe" }
if ((QuyTacTuongLua $machineExe).Count -eq 0) { throw 'Bản cũ không tạo quy tắc tường lửa' }

$diDong = 'C:\di-dong\lotus_share.exe'
Set-ItemProperty $RunKey -Name 'lotus-share' -Value "`"$diDong`""
$log = CaiMoi
Dat (CoNangQuyen $log) 'có đúng một bước nâng quyền'
Dat ([bool](Select-String -Path $log -SimpleMatch '[elevate-run] $s=[Environment]::SystemDirectory; $env:PSModulePath=' -Quiet)) 'khối nâng quyền khoá PSModulePath ở đầu (KN-0061)'
Dat (Test-Path $NewExe) "chương trình ở $NewDir"
KiemRun "`"$diDong`"" 'khoá tự khởi động trỏ chỗ khác (bản di động) giữ nguyên'
Dat (-not (Test-Path $machineExe)) 'bản theo máy đã gỡ'
Dat (-not (Test-Path "HKLM:\$AppKey")) 'đã xoá khoá gỡ cài đặt HKLM'
Dat ((QuyTacTuongLua $machineExe).Count -eq 0) 'đã xoá quy tắc tường lửa của bản theo máy'
Dat ((QuyTacTuongLua $NewExe).Count -eq 2) 'quy tắc tường lửa TCP + UDP cho .exe mới'

Write-Host '== Ca 5: bản theo máy còn sót (từng từ chối UAC) + cập nhật ngầm'
Chay $OldSetup @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/ALLUSERS')
if (-not (Test-Path $machineExe)) { throw "Bản cũ không cài vào $machineExe" }
$log = CaiMoi
Dat (-not (CoNangQuyen $log)) 'cập nhật ngầm không hỏi UAC dù còn bản theo máy'
Dat ([bool](Select-String -Path $log -SimpleMatch '[elevate-skip-machine]' -Quiet)) 'log ghi bỏ qua gỡ bản theo máy'
Dat (Test-Path $machineExe) 'bản theo máy chưa bị đụng'

Write-Host '== Ca 8: thư mục cài có nháy đơn thẳng/cong + chuyển từ bản theo máy'
GoNgam $NewDir   # còn bản theo máy từ ca 5
if (-not (Test-Path $machineExe)) { throw 'Ca 8 cần bản theo máy còn lại từ ca 5' }
$dirNhay = Join-Path $env:LOCALAPPDATA ("Programs\Thu 'muc" + [char]0x2019 + ' nhay')
$exeNhay = Join-Path $dirNhay 'lotus_share.exe'
Set-ItemProperty $RunKey -Name 'lotus-share' -Value "`"$machineExe`" --hidden"
$s = $ws.CreateShortcut($SendTo); $s.TargetPath = $diDong; $s.Save()
$log = CaiMoi @("/DIR=`"$dirNhay`"")
Dat (Test-Path -LiteralPath $exeNhay) "chương trình ở $dirNhay"
Dat (CoNangQuyen $log) 'có bước nâng quyền'
Dat (-not (Test-Path $machineExe)) 'bản theo máy đã gỡ'
Dat ((QuyTacTuongLua $exeNhay).Count -eq 2) 'quy tắc tường lửa TCP + UDP đúng đường dẫn có nháy'
KiemRun "`"$exeNhay`" --hidden" 'khoá tự khởi động trỏ bản theo máy được chuyển sang .exe mới'
Dat ((DichLoiTat $SendTo) -eq $diDong) 'lối tắt Gửi tới trỏ chỗ khác giữ nguyên'
GoNgam $dirNhay
Dat (-not (Test-Path -LiteralPath $exeNhay)) 'gỡ ngầm sạch thư mục có nháy'

if ($script:loi -gt 0) {
  Get-ChildItem $LogDir -Filter *.log | ForEach-Object {
    Write-Host "--- $($_.Name)"; Select-String -Path $_.FullName -Pattern 'elevate|Run|khởi động|Gửi tới|Gỡ|gỡ' | ForEach-Object { $_.Line }
  }
}
if ($script:loi -gt 0) { Write-Host "$script:loi ca TRƯỢT" -ForegroundColor Red; exit 1 }
Write-Host 'Bộ cài: mọi ca ĐẠT'
