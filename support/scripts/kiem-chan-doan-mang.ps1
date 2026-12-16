<#
.SYNOPSIS
  Kiểm chan-doan-mang.ps1 trên runner Windows dùng một lần (đã là quản trị) - KN-0061.

.DESCRIPTION
  1. Tệp phân tích cú pháp được, không còn chạy lại chính tệp ($PSCommandPath) để nâng quyền.
  2. Chạy đúng luồng sửa (-TuDongSua) từ thư mục có dấu cách, ' và ’ (như /DIR= của bộ cài): phần sửa đi qua
     powershell.exe -EncodedCommand và phải tạo đủ hai quy tắc tường lửa TCP + UDP cho đúng tệp chương trình.
  Runner đã là quản trị nên KHÔNG đi qua nhánh Start-Process -Verb RunAs (hộp thoại UAC) - nhánh đó phải thử tay.
  Dọn quy tắc khi xong.
#>
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot 'chan-doan-mang.ps1'

$tokens = $null; $errs = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($src, [ref]$tokens, [ref]$errs)
if ($errs.Count -gt 0) { $errs | ForEach-Object { Write-Host "::error::$($_.Message) (dòng $($_.Extent.StartLineNumber))" }; exit 1 }
if (Select-String -LiteralPath $src -Pattern 'PSCommandPath' -SimpleMatch -Quiet) {
  Write-Host '::error::chan-doan-mang.ps1 còn dùng $PSCommandPath - không được nâng quyền chính tệp trong thư mục người dùng ghi được (KN-0061).'
  exit 1
}

if (Select-String -LiteralPath $src -Pattern 'MyInvocation' -SimpleMatch -Quiet) {
  Write-Host '::error::chan-doan-mang.ps1 không được dùng $MyInvocation để chạy lại chính tệp (KN-0061).'
  exit 1
}
if (-not (Select-String -LiteralPath $src -Pattern '$env:PSModulePath = "$sys\WindowsPowerShell\v1.0\Modules"' -SimpleMatch -Quiet)) {
  Write-Host '::error::Khối nâng quyền phải khoá PSModulePath về thư mục hệ thống (KN-0061).'
  exit 1
}

$dir = Join-Path $env:RUNNER_TEMP ("thu muc 'a" + [char]0x2019 + 'b')
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$exe = Join-Path $dir 'lotus_share.exe'
Copy-Item -LiteralPath (Join-Path $env:SystemRoot 'System32\whoami.exe') -Destination $exe -Force
$copy = Join-Path $dir 'chan-doan-mang.ps1'
Copy-Item -LiteralPath $src -Destination $copy -Force

$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
try {
  & $ps -NoProfile -ExecutionPolicy Bypass -File $copy -NoPause -TuDongSua -Exe $exe
  Write-Host "Mã thoát chẩn đoán: $LASTEXITCODE (1 = có vấn đề, đúng ở lần chạy đầu)"

  $rules = @(Get-NetFirewallApplicationFilter -Program $exe -ErrorAction SilentlyContinue |
    Get-NetFirewallRule -ErrorAction SilentlyContinue |
    Where-Object { $_.Direction -eq 'Inbound' -and $_.Action -eq 'Allow' -and $_.Enabled -eq 'True' })
  $protos = @($rules | ForEach-Object { (Get-NetFirewallPortFilter -AssociatedNetFirewallRule $_).Protocol } | Sort-Object -Unique)
  Write-Host "Quy tắc tạo được: $($rules.Count) ($($protos -join ', '))"
  if ($rules.Count -ne 2 -or ($protos -join ',') -ne 'TCP,UDP') {
    Write-Host '::error::Luồng sửa không tạo đủ hai quy tắc tường lửa TCP + UDP cho tệp chương trình.'
    exit 1
  }
  if (@($rules | Where-Object { $_.DisplayName -ne 'Lotus Share' }).Count -gt 0) {
    Write-Host '::error::Tên quy tắc sai.'
    exit 1
  }
  Write-Host "ĐẠT: phần sửa chạy qua -EncodedCommand, đường dẫn có nháy đơn thẳng và cong giữ nguyên."
} finally {
  & netsh.exe advfirewall firewall delete rule name=all program="$exe" | Out-Null
}
exit 0
