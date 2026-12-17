#!/usr/bin/env bash
# 生成 Linux 发行包：tar.gz 与 deb（含命令行 + 图形界面）
# 用法：./make-packages.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

VERSION=2.0.0
PKG=gpustress-x
ARCH=amd64
BIN="$HERE/gpustress-x"
GUI="$HERE/gui/gpustress-x-gui"
HTML="$HERE/gui/gui.html"
ICON="$HERE/gui/gpustress-x.png"
DESK="$HERE/gui/gpustress-x-gui.desktop"
for f in "$BIN" "$GUI" "$HTML" "$ICON" "$DESK"; do
    [ -e "$f" ] || { echo "[x] 缺少 $f"; exit 2; }
done
[ -x "$BIN" ] || { echo "[x] 先构建 gpustress-x"; exit 2; }
mkdir -p packages
# 用一次性临时目录暂存，不在 packages/ 里留 stage
STAGE="${TMPDIR:-/tmp}/gpustress-x-pkgstage-$$"
mkdir -p "$STAGE"

# ---------------------------------------------------------------- 文档
mkdir -p "$STAGE/doc"
cp "$HERE/src/README.md" "$STAGE/doc/README.md"
cp "$HERE/README.md" "$STAGE/doc/README-LINUX.md"

cat > "$STAGE/doc/gpustress-x.1" <<'EOF'
.TH GPUSTRESS-X 1 "2026-12-16" "gpustress-x 2.0.0" "User Commands"
.SH NAME
gpustress-x \- GPU compute stress test with CPU verification
.SH SYNOPSIS
.B gpustress-x
[\fIOPTIONS\fR]
.SH DESCRIPTION
.B gpustress-x
burns the GPU with FP32/FP64/INT64 plus narrow formats (FP16, BF16, TF32,
FP8, INT8, INT4) and memory bandwidth loads. Every result is recomputed on the
CPU and compared, so "pressed the card without checking" is never reported as
a pass.
.PP
It talks to the NVIDIA driver through the driver API only (no CUDA runtime is
linked) and carries its own machine code per architecture (sm_50 ~ sm_121), so
the target machine needs only a working NVIDIA driver and an x86-64 Linux
system. No CUDA Toolkit is needed on the machine running the test.
.SH OPTIONS
.TP
.B \-l, --list
List GPUs with live temperature / power readings, then exit.
.TP
.B \-t, --time N
Duration in seconds (default 60). 0 means run until Ctrl+C.
.TP
.B \-m, --mem P
Percent of free VRAM to occupy (5..98, default 80).
.TP
.B \-g, --gpu N
Stress only GPU N (default: all GPUs).
.TP
.B --mode M
\fBstress\fR (default), \fBmemtest\fR (VRAM cell patterns), \fBfill\fR
(write-only VRAM saturation), \fBbench\fR (peak numbers, no verification),
or \fBgfx\fR (Direct3D 11 raster load; Windows only).
.TP
.B --loads LIST
Run only the listed loads (comma separated): fp32, fp64, int64, fp16, bf16,
tf32, fp8, int8, int4.
.TP
.B --fp64 / --no-fp64
Force FP64 on or off (by default only full-rate datacenter cards get it).
.TP
.B --no-lowp
Skip the six narrow-format loads.
.TP
.B --preflight
Check driver API, NVML, devices, embedded cubin and VRAM allocation, then exit.
.TP
.B --selftest
About 3 seconds of load plus verification.
.TP
.B --csv PATH
Write the result as CSV.
.TP
.B --json PATH
Write the result as JSON.
.TP
.B \-h, --help
Show usage.
.SH EXIT STATUS
.TP
.B 0
Test passed.
.TP
.B 1
Verification found errors.
.TP
.B 2
Environment or argument problem.
.SH NOTES
The 3D graphics mode (\fB--mode gfx\fR) and the Direct3D companion load in
\fBstress\fR require Direct3D 11 and are Windows only; on Linux gpustress-x runs
all CUDA loads and reports the 3D companion as off.
.SH SEE ALSO
.BR gpustress-x-gui (1),
.I /usr/share/doc/gpustress-x/README-LINUX.md
and
.I /usr/share/doc/gpustress-x/README.md
for the full manual.
EOF
gzip -9 -n -c "$STAGE/doc/gpustress-x.1" > "$STAGE/doc/gpustress-x.1.gz"

cat > "$STAGE/doc/gpustress-x-gui.1" <<'EOF'
.TH GPUSTRESS-X-GUI 1 "2026-12-16" "gpustress-x 2.0.0" "User Commands"
.SH NAME
gpustress-x-gui \- desktop front end for gpustress-x
.SH SYNOPSIS
.B gpustress-x-gui
[\fI--port N\fR] [\fI--no-browser\fR] [\fI--browser MODE\fR]
.SH DESCRIPTION
.B gpustress-x-gui
starts a small local web server on 127.0.0.1 (Python 3 standard library only)
and opens the page in a chromeless Firefox application window. The window has
the same controls as the Windows GUI: test mode, duration, VRAM percent,
temperature guard, per-load toggles, live telemetry (NVML), live throughput
from the stress process output, history chart, coloured log, verdict card and
CSV/JSON report downloads.
.PP
The page only drives the
.B gpustress-x
binary (preflight, then the same command line a user would type), so the GUI,
the CLI and the reports always agree.
.SH OPTIONS
.TP
.B --port N
Listen on a fixed port (default: a free port chosen at start).
.TP
.B --no-browser
Do not open a window; print the URL instead.
.TP
.B --browser MODE
\fBfirefox\fR (default: Firefox app window, then other browsers),
\fBauto\fR (desktop default browser app window first),
\fBdefault\fR (system default browser tab) or \fBnone\fR (same as
\fB--no-browser\fR).
.SH ENVIRONMENT
.TP
.B GPUX_BIN
Path to the \fBgpustress-x\fR executable.
.TP
.B GPUX_REPORTS
Directory for generated reports (default: ~/gpustress-x-reports).
.SH FILES
.TP
.I /usr/share/gpustress-x/gui.html
The interface page served to the browser.
.SH SEE ALSO
.BR gpustress-x (1),
.I /usr/share/doc/gpustress-x/README-LINUX.md
EOF
gzip -9 -n -c "$STAGE/doc/gpustress-x-gui.1" > "$STAGE/doc/gpustress-x-gui.1.gz"

cat > "$STAGE/doc/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: gpustress-x
Source: local project gpustress-x

Files: *
Copyright: gpustress-x authors
License: distributed as-is by the upstream project
 The gpustress-x source carries no separate license file. This package is a
 repackaging of that source for Linux (prebuilt binary, GUI launcher and
 sources) and adds no restrictions of its own.
EOF

cat > "$STAGE/doc/changelog" <<'EOF'
gpustress-x (2.0.0) unstable; urgency=low

  * Linux build of gpustress-x 2.0.0 (CLI plus graphical front end)
  * gpustress-x-gui: local web app window with live monitor, throughput bars,
    chart, coloured log, temperature guard and report downloads
  * Driver API only, embedded cubins sm_50 ~ sm_121, no CUDA runtime dependency

 -- gpustress-x packager <noreply@localhost>  Wed, 16 Dec 2026 23:30:00 +0800
EOF
gzip -9 -n -c "$STAGE/doc/changelog" > "$STAGE/doc/changelog.gz"

# ---------------------------------------------------------------- tar.gz
TARTOP="$STAGE/tar/${PKG}-${VERSION}-linux-x86_64"
mkdir -p "$TARTOP/src/cubins" "$TARTOP/gui"
cp "$BIN" "$TARTOP/gpustress-x"
cp "$GUI" "$TARTOP/gui/gpustress-x-gui"
cp "$HTML" "$TARTOP/gui/gui.html"
cp "$ICON" "$TARTOP/gui/gpustress-x.png"
cp "$DESK" "$TARTOP/gui/gpustress-x-gui.desktop"
cp "$STAGE/doc/README.md" "$STAGE/doc/README-LINUX.md" "$TARTOP/"
cp "$HERE/src/build.sh" "$HERE/src/gen_header.py" "$HERE/src/gpustress.cpp" \
   "$HERE/src/kernels.cu" "$HERE/src/lowp.h" "$HERE/src/cuda_drv.h" \
   "$HERE/src/runtime_shim.h" "$HERE/src/gui_nvml.h" "$HERE/src/gfx3d.cpp" \
   "$HERE/src/gfx3d.h" "$HERE/src/gpustress.rc" "$HERE/src/gpustress.ico" "$HERE/src/README.md" "$TARTOP/src/"
chmod +x "$TARTOP/src/build.sh" "$TARTOP/src/gen_header.py"
cp "$HERE/src/cubins/"*.cubin "$HERE/src/cubins/"*.ptx "$TARTOP/src/cubins/"
chmod +x "$TARTOP/gui/gpustress-x-gui"

cat > "$TARTOP/gpustress-x-gui" <<'WRAP'
#!/bin/sh
HERE="$(cd "$(dirname "$0")" && pwd)"
exec "$HERE/gui/gpustress-x-gui" "$@"
WRAP
chmod +x "$TARTOP/gpustress-x-gui"

cat > "$TARTOP/install.sh" <<'EOF'
#!/bin/sh
# 安装 gpustress-x（CLI + GUI）到 /usr/local（可用 PREFIX=... 覆盖）
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
PREFIX="${PREFIX:-/usr/local}"
install -d "$PREFIX/bin" "$PREFIX/share/gpustress-x" \
           "$PREFIX/share/applications" \
           "$PREFIX/share/icons/hicolor/256x256/apps"
install -m 755 "$HERE/gpustress-x" "$PREFIX/bin/gpustress-x"
install -m 755 "$HERE/gui/gpustress-x-gui" "$PREFIX/bin/gpustress-x-gui"
install -m 644 "$HERE/gui/gui.html" "$PREFIX/share/gpustress-x/gui.html"
install -m 644 "$HERE/gui/gpustress-x.png" "$PREFIX/share/icons/hicolor/256x256/apps/gpustress-x.png"
install -m 644 "$HERE/gui/gpustress-x-gui.desktop" "$PREFIX/share/applications/gpustress-x-gui.desktop"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$PREFIX/share/applications" >/dev/null 2>&1 || true
echo "installed: $PREFIX/bin/gpustress-x, $PREFIX/bin/gpustress-x-gui"
echo "run: gpustress-x-gui   (or gpustress-x --help)"
EOF
chmod +x "$TARTOP/install.sh"

cat > "$TARTOP/BUILD-LINUX.md" <<'EOF'
# Linux 构建说明

目标机只需要 NVIDIA 驱动（libcuda.so / libnvidia-ml.so）和 Python 3（GUI 用标准库），
不需要 CUDA Toolkit。重新构建 CLI 需要：CUDA Toolkit（nvcc）、g++（C++17）、python3。

```bash
cd src
./build.sh        # 自动在 /usr/local/cuda*/bin 里找 nvcc，也可先 export PATH=/usr/local/cuda/bin:$PATH
cd ..
./gpustress-x --preflight
./gpustress-x --selftest
./gpustress-x -t 60 -m 80 --csv r.csv --json r.json
./gpustress-x-gui   # 图形界面（需要 Firefox 或任意浏览器；--no-browser 只打印地址）
```

- 二进制内置每个架构一份 cubin（sm_50 ~ sm_121，另有 compute_121 PTX 兜底），
  运行时按显卡计算能力选对应的一份；cubins/ 里预置了 CUDA 13.0 不再支持的旧架构
  （sm_50/52/60/61/70 及 sm_101）cubin，构建时保留，新工具链支持的架构会重新生成。
- 3D 图形模式（`--mode gfx`）与 `stress` 的 Direct3D 伴随负载仅 Windows 可用；
  Linux 版会自动跳过并在日志里说明。
- GUI 由 `gui/gpustress-x-gui`（Python 3 标准库本地服务）+ `gui/gui.html` 组成，
  菜单入口是 `gui/gpustress-x-gui.desktop`，图标 `gui/gpustress-x.png`。
- 退出码：0 通过 / 1 校验发现错误 / 2 环境或参数问题。
EOF

tar -C "$STAGE/tar" --owner=0 --group=0 -czf "$HERE/packages/${PKG}-${VERSION}-linux-x86_64.tar.gz" "${PKG}-${VERSION}-linux-x86_64"

# ---------------------------------------------------------------- deb
DEBROOT="$STAGE/deb"
mkdir -p "$DEBROOT/DEBIAN" "$DEBROOT/usr/bin" "$DEBROOT/usr/share/doc/$PKG" \
         "$DEBROOT/usr/share/man/man1" "$DEBROOT/usr/share/gpustress-x" \
         "$DEBROOT/usr/share/applications" \
         "$DEBROOT/usr/share/icons/hicolor/256x256/apps"
install -m 755 "$BIN" "$DEBROOT/usr/bin/gpustress-x"
install -m 755 "$GUI" "$DEBROOT/usr/bin/gpustress-x-gui"
install -m 644 "$HTML" "$DEBROOT/usr/share/gpustress-x/gui.html"
install -m 644 "$ICON" "$DEBROOT/usr/share/icons/hicolor/256x256/apps/gpustress-x.png"
install -m 644 "$DESK" "$DEBROOT/usr/share/applications/gpustress-x-gui.desktop"
install -m 644 "$STAGE/doc/README.md" "$DEBROOT/usr/share/doc/$PKG/README.md"
install -m 644 "$STAGE/doc/README-LINUX.md" "$DEBROOT/usr/share/doc/$PKG/README-LINUX.md"
install -m 644 "$STAGE/doc/copyright" "$DEBROOT/usr/share/doc/$PKG/copyright"
install -m 644 "$STAGE/doc/changelog.gz" "$DEBROOT/usr/share/doc/$PKG/changelog.Debian.gz"
install -m 644 "$STAGE/doc/gpustress-x.1.gz" "$DEBROOT/usr/share/man/man1/gpustress-x.1.gz"
install -m 644 "$STAGE/doc/gpustress-x-gui.1.gz" "$DEBROOT/usr/share/man/man1/gpustress-x-gui.1.gz"

INSTALLED_KB="$(du -sk "$DEBROOT/usr" | cut -f1)"
cat > "$DEBROOT/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: utils
Priority: optional
Architecture: $ARCH
Depends: python3 (>= 3.8), libc6 (>= 2.34), libstdc++6 (>= 12), libgcc-s1 (>= 3.0)
Recommends: firefox | firefox-esr | chromium | google-chrome-stable, nvidia-driver-580 | nvidia-driver | nvidia-driver-570 | nvidia-driver-550
Suggests: nvidia-utils-580 | nvidia-utils-570 | nvidia-utils-550
Installed-Size: $INSTALLED_KB
Maintainer: thinktus <77876826+thinktus@users.noreply.github.com>
Homepage: https://github.com/thinktus/gpustress-x
Description: GPU compute stress test with CPU verification
 gpustress-x burns the GPU with FP32/FP64/INT64 and narrow-format loads
 (FP16, BF16, TF32, FP8, INT8, INT4) plus memory bandwidth, and verifies
 every result against a CPU reference. It uses the NVIDIA driver API only,
 carries its own per-architecture cubins (sm_50 through sm_121), and needs
 no CUDA runtime or Toolkit on the target machine.
 .
 The package ships the Linux console tool and gpustress-x-gui, a desktop
 front end (local web app opened in a chromeless Firefox window) with live
 telemetry, throughput meters, history chart, coloured log, temperature
 guard and CSV/JSON report downloads. The Direct3D 11 graphics mode of the
 Windows build is not available on Linux.
EOF

cat > "$DEBROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
    if ! ldconfig -p 2>/dev/null | grep -q 'libcuda\.so\.1'; then
        echo "gpustress-x: note - libcuda.so.1 not found now; an NVIDIA driver is required at run time." >&2
    fi
    if ! ldconfig -p 2>/dev/null | grep -q 'libnvidia-ml\.so\.1'; then
        echo "gpustress-x: note - libnvidia-ml.so.1 not found now; temperature/power readings need the NVIDIA driver." >&2
    fi
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
    fi
fi
exit 0
EOF
cat > "$DEBROOT/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e
exit 0
EOF
chmod 755 "$DEBROOT/DEBIAN/postinst" "$DEBROOT/DEBIAN/prerm"
(cd "$DEBROOT" && find usr -type f -exec md5sum {} + | sort -k2 > DEBIAN/md5sums)
chmod 644 "$DEBROOT/DEBIAN/md5sums" "$DEBROOT/DEBIAN/control"

dpkg-deb --root-owner-group -Zxz --build "$DEBROOT" "$HERE/packages/${PKG}_${VERSION}_${ARCH}.deb"

echo
ls -lh "$HERE/packages/"*.tar.gz "$HERE/packages/"*.deb
echo "[ok] packages built in $HERE/packages"
