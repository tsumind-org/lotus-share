//! lotus-share: `lotus-share-cli update` - tự cập nhật một lệnh (ADR-0004 mục 2.7).
//!
//! Tải + kiểm (chữ ký mô tả gói, cỡ, SHA-256, chống hạ cấp) nằm trọn ở lõi `localsend::update`; tệp này chỉ chọn kênh, in
//! tiến trình và đặt tệp đã kiểm vào chỗ tệp đang chạy. Cài qua Scoop thì chỉ in lệnh - không ghi đè tệp của Scoop.

use crate::update_check::{self, DOWNLOAD_URL, Decision};
use anyhow::{Context, bail};
use localsend::update::{self, Target, UpdateError, VerifiedPackage};
use std::io::{IsTerminal, Write};
use std::path::{Path, PathBuf};
use tokio_util::sync::CancellationToken;

const CURRENT: &str = env!("LOTUS_SHARE_VERSION");
/// Thư mục tạm riêng cạnh tệp chạy (cùng ổ đĩa thì đổi tên mới nguyên tử). KHÔNG tải thẳng vào thư mục của tệp chạy:
/// `update::clean` xoá mọi `lotus-share-cli_*` trong thư mục đệm, có thể trúng chính tệp người dùng đang chạy.
const TEMP_PREFIX: &str = ".lotus-share-cap-nhat-";

/// Tệp nằm trong `...\scoop\apps\...` (cả bản cài chung `%ProgramData%\scoop`).
fn is_scoop(exe: &Path) -> bool {
    let parts: Vec<String> = exe
        .components()
        .map(|c| c.as_os_str().to_string_lossy().to_lowercase())
        .collect();
    parts.windows(2).any(|w| w[0] == "scoop" && w[1] == "apps")
}

/// Đường dẫn để in: bỏ tiền tố `\\?\` mà `canonicalize` thêm trên Windows.
fn shown(path: &Path) -> String {
    let text = path.to_string_lossy();
    text.strip_prefix(r"\\?\").unwrap_or(&text).to_owned()
}

/// Thư mục tạm chỉ chủ tệp vào được; tự xoá khi rời phạm vi (xong, lỗi, huỷ).
struct TempDir(PathBuf);

impl TempDir {
    /// `create_dir` từ chối thư mục/liên kết có sẵn, nên không ai cài trước được chỗ này.
    fn beside(exe: &Path) -> std::io::Result<Self> {
        let parent = exe.parent().ok_or(std::io::ErrorKind::NotFound)?;
        let dir = parent.join(format!("{TEMP_PREFIX}{}", uuid::Uuid::new_v4().simple()));
        #[cfg_attr(not(unix), allow(unused_mut))]
        let mut builder = std::fs::DirBuilder::new();
        #[cfg(unix)]
        std::os::unix::fs::DirBuilderExt::mode(&mut builder, 0o700);
        builder.create(&dir)?;
        Ok(Self(dir))
    }
}

impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

/// Linux: đổi tên đè nguyên tử; tiến trình đang chạy giữ inode cũ. Đặt quyền qua handle đã băm.
#[cfg(unix)]
fn install(new: VerifiedPackage, exe: &Path) -> anyhow::Result<()> {
    use std::os::unix::fs::{MetadataExt, PermissionsExt, fchown};
    let old = std::fs::metadata(exe)?;
    let created = new.file.metadata()?;
    // Chạy bằng sudo: giữ chủ tệp cũ, không thì người dùng mất quyền chạy tệp 0700. Đổi chủ trước, đặt quyền sau.
    // Người dùng thường không đổi chủ được (EPERM) nên bỏ qua.
    if created.uid() == 0 && (old.uid(), old.gid()) != (0, created.gid()) {
        fchown(&new.file, Some(old.uid()), Some(old.gid()))?;
    }
    // Giữ quyền đọc/ghi/chạy của tệp cũ, bỏ setuid/setgid.
    let mode = (old.permissions().mode() & 0o777) | 0o100;
    new.file
        .set_permissions(std::fs::Permissions::from_mode(mode))?;
    std::fs::rename(&new.path, exe)?;
    Ok(())
}

/// Windows: không ghi đè được tệp đang chạy nhưng đổi tên được.
#[cfg(windows)]
fn install(new: VerifiedPackage, exe: &Path) -> anyhow::Result<()> {
    let VerifiedPackage {
        path,
        package,
        file,
    } = new;
    // Handle cấm đổi tên nên phải đóng trước; `swap_via_old` băm lại sau khi đặt vào chỗ để bù khoảng hở này.
    drop(file);
    swap_via_old(&path, exe, |placed| {
        update::open_verified(placed, &package).is_ok()
    })
}

/// Hậu tố riêng: `.old` là tên người dùng hay tự đặt cho bản sao lưu, `clean_previous` không được xoá nhầm.
#[cfg(any(windows, test))]
const OLD_SUFFIX: &str = ".lotus-share-ban-cu";

#[cfg(any(windows, test))]
fn old_path(exe: &Path) -> PathBuf {
    let mut name = exe.file_name().unwrap_or_default().to_os_string();
    name.push(OLD_SUFFIX);
    exe.with_file_name(name)
}

/// `exe` -> [`old_path`], `new` -> `exe`, rồi kiểm lại; sai bước nào thì trả tệp cũ về chỗ.
#[cfg(any(windows, test))]
fn swap_via_old(new: &Path, exe: &Path, verify: impl Fn(&Path) -> bool) -> anyhow::Result<()> {
    let old = old_path(exe);
    if let Err(e) = std::fs::remove_file(&old)
        && e.kind() != std::io::ErrorKind::NotFound
    {
        return Err(e).context(
            "tệp của lần cập nhật trước còn bị khoá, đóng các cửa sổ lotus-share-cli khác",
        );
    }
    std::fs::rename(exe, &old)?;
    let placed = std::fs::rename(new, exe).map_err(anyhow::Error::from);
    let placed = placed.and_then(|()| {
        if verify(exe) {
            Ok(())
        } else {
            let _ = std::fs::remove_file(exe);
            Err(UpdateError::HashMismatch.into())
        }
    });
    if placed.is_err() {
        std::fs::rename(&old, exe)
            .with_context(|| format!("không trả được bản cũ về chỗ, bản cũ ở {}", shown(&old)))?;
    }
    placed
}

/// Xoá bản cũ của lần cập nhật trước (Windows không xoá được tệp của tiến trình đang chạy). Lỗi thì bỏ qua.
pub fn clean_previous() {
    #[cfg(windows)]
    if let Ok(exe) = std::env::current_exe().and_then(|p| p.canonicalize()) {
        let _ = std::fs::remove_file(old_path(&exe));
    }
}

/// In phần trăm trên một dòng; stderr không phải terminal thì im lặng.
fn progress_printer() -> impl FnMut(u64, u64) + Send {
    let show = std::io::stderr().is_terminal();
    let mut last = None;
    move |got, total| {
        let percent = (got * 100).checked_div(total);
        if show && percent != last {
            last = percent;
            eprint!("\rĐang tải: {}%", percent.unwrap_or(0));
            let _ = std::io::stderr().flush();
            if got == total {
                eprintln!();
            }
        }
    }
}

/// Chạy lệnh `update`. Lỗi nào cũng giữ nguyên bản đang dùng.
pub async fn run() -> anyhow::Result<()> {
    let exe = std::env::current_exe()
        .and_then(|p| p.canonicalize())
        .context("không xác định được tệp đang chạy")?;
    if is_scoop(&exe) {
        println!("Bản này cài qua Scoop. Cập nhật bằng lệnh:\n  scoop update lotus-share");
        return Ok(());
    }
    let Some(manifest) = update_check::fetch().await else {
        bail!("Không đọc được thông tin phiên bản. Kiểm tra kết nối Internet rồi chạy lại lệnh.");
    };
    if update_check::decide(update_check::current_build(), Some(&manifest)) == Decision::UpToDate {
        println!("Đang dùng bản mới nhất ({CURRENT}).");
        return Ok(());
    }
    let Some(target) = Target::current_cli() else {
        bail!("Nền tảng này chưa có gói tự cập nhật. Tải bản mới: {DOWNLOAD_URL}");
    };
    let latest = manifest.latest_version;
    println!("Cập nhật Lotus Share CLI {CURRENT} -> {latest}");

    let temp = TempDir::beside(&exe).with_context(|| {
        format!(
            "Không ghi được vào thư mục {}. Chạy lại lệnh bằng tài khoản có quyền ghi, hoặc tải bản mới: {DOWNLOAD_URL}",
            shown(exe.parent().unwrap_or(&exe))
        )
    })?;
    let cancel = CancellationToken::new();
    let on_ctrl_c = cancel.clone();
    let listener = tokio::spawn(async move {
        if tokio::signal::ctrl_c().await.is_ok() {
            on_ctrl_c.cancel();
        }
    });
    let fetched = update::fetch(
        &temp.0,
        target,
        &latest,
        CURRENT,
        &cancel,
        &mut progress_printer(),
    )
    .await;
    let package = match fetched {
        Ok(p) => p,
        Err(UpdateError::Cancelled) => bail!("Đã huỷ cập nhật, vẫn giữ bản {CURRENT}."),
        Err(e) => bail!(
            "Không cập nhật được ({e}), vẫn giữ bản {CURRENT}.\nChạy lại lệnh, hoặc tải bản mới: {DOWNLOAD_URL}"
        ),
    };
    install(package, &exe).with_context(|| {
        format!(
            "Không thay được tệp {}. Tải bản mới: {DOWNLOAD_URL}",
            shown(&exe)
        )
    })?;
    // Còn nghe Ctrl+C tới đây: trên Windows, ngắt giữa hai lần đổi tên là mất tên tệp chạy.
    listener.abort();
    println!("Đã cập nhật lên {latest}.");
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn workdir() -> TempDir {
        TempDir::beside(&std::env::temp_dir().join("x")).unwrap()
    }

    #[test]
    fn scoop_paths() {
        assert!(is_scoop(Path::new(
            "/c/Users/a/Scoop/apps/lotus-share/current/lotus-share-cli.exe"
        )));
        assert!(!is_scoop(Path::new("/home/a/scoop/lotus-share-cli")));
        assert!(!is_scoop(Path::new("/opt/apps/scoop/lotus-share-cli")));
    }

    #[test]
    fn swap_replaces_and_keeps_old_copy() {
        let d = workdir();
        let (exe, new) = (d.0.join("cli.exe"), d.0.join("moi"));
        std::fs::write(&exe, "cu").unwrap();
        std::fs::write(&new, "moi").unwrap();
        std::fs::write(old_path(&exe), "cu hon").unwrap();
        swap_via_old(&new, &exe, |_| true).unwrap();
        assert_eq!(std::fs::read(&exe).unwrap(), b"moi");
        assert_eq!(std::fs::read(old_path(&exe)).unwrap(), b"cu");
        assert!(!new.exists());
    }

    #[test]
    fn swap_restores_old_on_failure() {
        let d = workdir();
        let (exe, new) = (d.0.join("cli.exe"), d.0.join("moi"));
        std::fs::write(&exe, "cu").unwrap();
        // Tệp mới biến mất giữa chừng.
        assert!(swap_via_old(&new, &exe, |_| true).is_err());
        assert_eq!(std::fs::read(&exe).unwrap(), b"cu");
        // Tệp mới bị tráo: băm lại không khớp.
        std::fs::write(&new, "bi trao").unwrap();
        assert!(swap_via_old(&new, &exe, |_| false).is_err());
        assert_eq!(std::fs::read(&exe).unwrap(), b"cu");
        assert!(!old_path(&exe).exists());
    }

    #[cfg(unix)]
    #[test]
    fn install_is_atomic_and_keeps_mode() {
        use std::os::unix::fs::PermissionsExt;
        let d = workdir();
        assert_eq!(
            std::fs::metadata(&d.0).unwrap().permissions().mode() & 0o777,
            0o700
        );
        let (exe, path) = (d.0.join("cli"), d.0.join("moi"));
        std::fs::write(&exe, "cu").unwrap();
        std::fs::set_permissions(&exe, std::fs::Permissions::from_mode(0o4750)).unwrap();
        std::fs::write(&path, "moi").unwrap();
        let file = std::fs::File::open(&path).unwrap();
        let package = update::Package {
            version: "26.12.0101".into(),
            asset: "moi".into(),
            size: 3,
            sha256: String::new(),
        };
        install(
            VerifiedPackage {
                path,
                package,
                file,
            },
            &exe,
        )
        .unwrap();
        assert_eq!(std::fs::read(&exe).unwrap(), b"moi");
        assert_eq!(
            std::fs::metadata(&exe).unwrap().permissions().mode() & 0o7777,
            0o750
        );
    }

    /// Băm lại thật sau khi đặt tệp: gói đúng thì thay, gói bị tráo sau khi đóng handle thì trả bản cũ.
    #[test]
    fn swap_rehashes_the_placed_file() {
        let d = workdir();
        let (exe, new) = (d.0.join("cli.exe"), d.0.join("moi"));
        let package = update::Package {
            version: "26.12.0101".into(),
            asset: "moi".into(),
            size: 3,
            // SHA-256 của "abc" (FIPS 180-2).
            sha256: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad".into(),
        };
        let verify = |p: &Path| update::open_verified(p, &package).is_ok();
        std::fs::write(&exe, "cu").unwrap();
        std::fs::write(&new, "abd").unwrap();
        assert!(swap_via_old(&new, &exe, verify).is_err());
        assert_eq!(std::fs::read(&exe).unwrap(), b"cu");
        std::fs::write(&new, "abc").unwrap();
        let verified = update::open_verified(&new, &package).unwrap();
        #[cfg(windows)]
        install(verified, &exe).unwrap();
        #[cfg(not(windows))]
        {
            drop(verified);
            swap_via_old(&new, &exe, verify).unwrap();
        }
        assert_eq!(std::fs::read(&exe).unwrap(), b"abc");
    }

    /// Đổi tên được chính tệp đang chạy (bản sao của tệp test tự chạy lại) - điều cả cách thay trên Windows dựa vào.
    #[test]
    fn swap_works_while_running() {
        const CHILD: &str = "LOTUS_SHARE_TEST_SWAP_CHILD";
        if let Some(new) = std::env::var_os(CHILD) {
            let exe = std::env::current_exe().unwrap().canonicalize().unwrap();
            swap_via_old(Path::new(&new), &exe, |_| true).unwrap();
            return;
        }
        let d = workdir();
        let exe = d.0.join(format!("cli{}", std::env::consts::EXE_SUFFIX));
        let new = d.0.join("moi");
        std::fs::copy(std::env::current_exe().unwrap(), &exe).unwrap();
        std::fs::write(&new, "moi").unwrap();
        let status = std::process::Command::new(&exe)
            .args(["--exact", "self_update::tests::swap_works_while_running"])
            .env(CHILD, &new)
            .status()
            .unwrap();
        assert!(status.success());
        assert_eq!(std::fs::read(&exe).unwrap(), b"moi");
    }

    #[test]
    fn temp_dir_is_removed() {
        let d = workdir();
        let path = d.0.clone();
        std::fs::write(path.join("a"), "x").unwrap();
        drop(d);
        assert!(!path.exists());
    }
}
