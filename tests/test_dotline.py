"""Automated unit, integration, config, QML, and security-invariant tests for Dotline OS."""

from __future__ import annotations

import configparser
import json
import os
import pathlib
import re
import stat
import subprocess
import xml.etree.ElementTree as ET

import pytest
import yaml

REPO = pathlib.Path(__file__).resolve().parent.parent
BIN = REPO / "files/system/usr/bin"
RECIPES = REPO / "recipes"


def _lum(rgb: tuple[int, int, int]) -> float:
    def ch(v: int) -> float:
        x = v / 255.0
        return x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4

    return 0.2126 * ch(rgb[0]) + 0.7152 * ch(rgb[1]) + 0.0722 * ch(rgb[2])


def _contrast(fg: tuple[int, int, int], bg: tuple[int, int, int]) -> float:
    la, lb = _lum(fg), _lum(bg)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def test_all_recipes_valid_and_pinned() -> None:
    expected = {
        "dotline-core.yml",
        "dotline-core-nvidia.yml",
        "dotline-turbo.yml",
        "dotline-legacy.yml",
        "dotline-vault.yml",
    }
    found = {p.name for p in RECIPES.glob("dotline-*.yml")}
    assert found == expected

    for name in sorted(expected):
        path = RECIPES / name
        raw = path.read_text(encoding="utf-8")
        assert "image-version: latest" not in raw
        data = yaml.safe_load(raw)
        assert data["image-version"] == 45
        assert "\n" not in data["description"], f"{name} description must be single-line for BlueBuild LABEL"
        from_files = [m["from-file"] for m in data["modules"] if "from-file" in m]
        for rel in from_files:
            assert (RECIPES / rel).is_file(), f"{name} references missing {rel}"
        if name == "dotline-vault.yml":
            assert "common/gaming-common.yml" not in from_files
        if name in {"dotline-turbo.yml", "dotline-legacy.yml"}:
            assert not any(m.get("type") == "akmods" for m in data["modules"])


def test_sysctl_integrity_and_module_preload() -> None:
    sysctl_path = REPO / "files/system/usr/lib/sysctl.d/90-dotline.conf"
    preload_path = REPO / "files/system/etc/modules-load.d/dotline-net.conf"
    preloaded = {
        line.strip()
        for line in preload_path.read_text(encoding="utf-8").splitlines()
        if line.strip() and not line.strip().startswith("#")
    }
    assert {"tcp_bbr", "sch_cake"}.issubset(preloaded)

    kv: dict[str, str] = {}
    for line in sysctl_path.read_text(encoding="utf-8").splitlines():
        s = line.strip()
        if not s or s.startswith("#"):
            continue
        key, val = [x.strip() for x in s.split("=", 1)]
        assert key not in kv, f"Duplicate sysctl key: {key}"
        kv[key] = val

    assert kv["vm.swappiness"] == "120"
    assert kv["vm.dirty_background_bytes"] == "67108864"
    assert kv["vm.dirty_bytes"] == "268435456"
    assert "vm.dirty_ratio" not in kv
    assert kv["kernel.perf_event_paranoid"] == "2"
    assert kv["net.ipv4.conf.all.rp_filter"] == "2"
    assert kv["kernel.sysrq"] == "176"
    assert kv["net.ipv4.tcp_congestion_control"] == "bbr"
    assert kv["net.core.default_qdisc"] == "cake"


def test_upstream_desktop_sections() -> None:
    kwin = configparser.ConfigParser()
    kwin.optionxform = str
    kwin.read(REPO / "files/system/etc/xdg/kwinrc", encoding="utf-8")
    assert kwin["Compositing"]["AllowTearing"] == "true"
    assert "AllowTearing" not in kwin["Windows"]

    breeze_text = (REPO / "files/system/etc/xdg/breezerc").read_text(encoding="utf-8")
    assert "CornerRadius" not in breeze_text
    breeze = configparser.ConfigParser()
    breeze.optionxform = str
    breeze.read_string(breeze_text)
    assert breeze["Common"]["ShadowSize"] == "ShadowNone"

    foot_text = (REPO / "files/system/etc/xdg/foot/foot.ini").read_text(encoding="utf-8")
    assert "[colors-dark]" in foot_text
    assert "[colors-light]" in foot_text
    assert "\n[colors]\n" not in foot_text

    rc_xml = (REPO / "files/system/etc/xdg/labwc/rc.xml").read_text(encoding="utf-8")
    root = ET.fromstring(rc_xml)
    keys = {el.attrib["key"] for el in root.findall(".//keybind")}
    assert "A-Space" in keys and "W-Space" in keys
    snaps = [el for el in root.findall(".//action") if el.attrib.get("name") == "SnapToEdge"]
    assert len(snaps) == 4
    assert all(el.attrib.get("combine") == "yes" for el in snaps)


def test_qml_dotclock_static() -> None:
    qml = (
        REPO / "files/system/usr/share/plasma/plasmoids/org.dotline.dotclock/contents/ui/main.qml"
    ).read_text(encoding="utf-8")
    assert "import QtQuick\n" in qml
    assert "import org.kde.plasma.plasmoid" in qml
    assert "PlasmoidItem {" in qml
    assert "compactRepresentation:" in qml
    assert "fullRepresentation:" in qml
    assert 'font.family: "Doto"' in qml
    assert qml.count("{") == qml.count("}")
    assert qml.count("(") == qml.count(")")
    assert not re.search(r"import QtQuick\s+2\.", qml), "Legacy QtQuick 2.x import found"


def test_wcag_aa_contrast() -> None:
    for scheme in sorted((REPO / "files/system/usr/share/color-schemes").glob("*.colors")):
        cfg = configparser.ConfigParser()
        cfg.optionxform = str
        cfg.read(scheme, encoding="utf-8")
        for sec in (
            "Colors:Window",
            "Colors:View",
            "Colors:Button",
            "Colors:Selection",
            "Colors:Tooltip",
            "Colors:Complementary",
            "Colors:Header",
        ):
            bg = tuple(int(v) for v in cfg[sec]["BackgroundNormal"].split(","))
            for key in ("ForegroundNormal", "ForegroundActive", "ForegroundLink"):
                fg = tuple(int(v) for v in cfg[sec][key].split(","))
                r = _contrast(fg, bg)
                assert r >= 4.5, f"{scheme.name} [{sec}] {key} contrast {r:.2f}:1 < 4.5:1"


def test_svg_9patch_hints() -> None:
    required_ids = {
        "topleft",
        "top",
        "topright",
        "left",
        "center",
        "right",
        "bottomleft",
        "bottom",
        "bottomright",
        "hint-stretch-borders",
        "hint-top-margin",
        "hint-bottom-margin",
        "hint-left-margin",
        "hint-right-margin",
    }
    for rel in (
        "files/system/usr/share/plasma/desktoptheme/dotline/widgets/panel-background.svg",
        "files/system/usr/share/plasma/desktoptheme/dotline/dialogs/background.svg",
    ):
        root = ET.fromstring((REPO / rel).read_text(encoding="utf-8"))
        ids = {el.attrib["id"] for el in root.iter() if "id" in el.attrib}
        missing = required_ids - ids
        assert not missing, f"{rel} missing SVG IDs: {sorted(missing)}"


def test_no_crlf_or_stray_gitkeep_in_rootfs() -> None:
    for p in (REPO / "files").rglob("*"):
        if not p.is_file():
            continue
        if p.name == ".gitkeep" and "files/system/" in p.as_posix():
            pytest.fail(f"Stray .gitkeep in rootfs overlay: {p}")
        if p.suffix not in {".ttf", ".otf", ".png", ".jpg", ".webp"}:
            assert b"\r\n" not in p.read_bytes(), f"CRLF found in {p}"


def test_doto_font_bundled_and_licensed() -> None:
    ttf = REPO / "files/system/usr/share/fonts/doto/Doto[ROND,wght].ttf"
    ofl = REPO / "files/system/usr/share/fonts/doto/OFL.txt"
    assert ttf.is_file() and ttf.stat().st_size > 100_000
    assert ttf.read_bytes()[:4] in {b"\x00\x01\x00\x00", b"true", b"OTTO"}
    assert "SIL Open Font License" in ofl.read_text(encoding="utf-8")
    for p in (REPO / "files/system/usr/share/fonts").rglob("*"):
        lower = p.name.lower()
        assert "ndot" not in lower and "ntype" not in lower and "lettera" not in lower


def test_dotline_doctor_json() -> None:
    proc = subprocess.run([str(BIN / "dotline-doctor"), "--json"], check=True, capture_output=True, text=True)
    data = json.loads(proc.stdout)
    required = {
        "kernel",
        "arch",
        "isa_level",
        "recommended_profile",
        "vm_swappiness",
        "vm_dirty_background_bytes",
        "vm_dirty_bytes",
        "vm_max_map_count",
        "fs_inotify_max_user_watches",
        "ulimit_nofile",
        "mglru",
        "thp",
        "tcp_congestion_control",
        "default_qdisc",
        "cve_2026_34078_flatpak",
        "cve_2026_137035_bootc",
    }
    assert required.issubset(data.keys())


def test_dotline_ergonomics_profiles(tmp_path: pathlib.Path) -> None:
    log = tmp_path / "kwrite.log"
    mock = tmp_path / "kwriteconfig6"
    mock.write_text(f"#!/usr/bin/env bash\nprintf '%s\\n' \"$*\" >> '{log}'\n", encoding="utf-8")
    mock.chmod(mock.stat().st_mode | stat.S_IXUSR)
    env = {**os.environ, "PATH": f"{tmp_path}:{os.environ['PATH']}"}

    for prof, expected_scroll in (("macos", "true"), ("windows", "false"), ("dotline", "true")):
        log.write_text("", encoding="utf-8")
        subprocess.run([str(BIN / "dotline-ergonomics"), prof], check=True, env=env, capture_output=True)
        out = log.read_text(encoding="utf-8")
        assert f"XLbInptNaturalScroll {expected_scroll}" in out

    bad = subprocess.run([str(BIN / "dotline-ergonomics"), "invalid"], env=env, capture_output=True)
    assert bad.returncode == 2


def test_dotline_dev_with_mock_distrobox(tmp_path: pathlib.Path) -> None:
    bin_dir = tmp_path / "bin"
    cfg_dir = tmp_path / "cfg"
    bin_dir.mkdir()
    log = tmp_path / "db.log"
    mock = bin_dir / "distrobox"
    mock.write_text(
        f"#!/usr/bin/env bash\nprintf '%s\\n' \"$*\" >> '{log}'\nif [[ \"$1\" == list ]]; then exit 0; fi\n",
        encoding="utf-8",
    )
    mock.chmod(mock.stat().st_mode | stat.S_IXUSR)
    cfg = cfg_dir / "distrobox/distrobox.ini"
    cfg.parent.mkdir(parents=True)
    cfg.write_text("[rust]\nimage=rust:slim\n", encoding="utf-8")
    env = {**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}", "XDG_CONFIG_HOME": str(cfg_dir)}

    subprocess.run([str(BIN / "dotline-dev"), "up", "rust"], check=True, env=env, capture_output=True)
    out = log.read_text(encoding="utf-8")
    assert "assemble create" in out and "--name rust" in out and "enter rust" in out


def test_dotline_game_mode_restores_scheduler_on_failure(tmp_path: pathlib.Path) -> None:
    log = tmp_path / "scx.log"
    scx_dir = tmp_path / "sched_ext"
    scx_dir.mkdir()
    scx = tmp_path / "scxctl"
    scx.write_text(f"#!/usr/bin/env bash\nprintf '%s\\n' \"$*\" >> '{log}'\n", encoding="utf-8")
    scx.chmod(scx.stat().st_mode | stat.S_IXUSR)
    gm = tmp_path / "gamemoderun"
    gm.write_text('#!/usr/bin/env bash\nexec "$@"\n', encoding="utf-8")
    gm.chmod(gm.stat().st_mode | stat.S_IXUSR)
    env = {**os.environ, "PATH": f"{tmp_path}:{os.environ['PATH']}", "DOTLINE_SCHED_EXT_DIR": str(scx_dir)}

    proc = subprocess.run([str(BIN / "dotline-game-mode"), "bash", "-c", "exit 42"], env=env, capture_output=True)
    assert proc.returncode == 42
    lines = log.read_text(encoding="utf-8").splitlines()
    assert lines == ["switch --sched lavd", "switch --sched rusty"]


def test_dotline_run_validation(tmp_path: pathlib.Path) -> None:
    assert subprocess.run([str(BIN / "dotline-run"), "--help"], capture_output=True).returncode == 0
    bad_rw = subprocess.run([str(BIN / "dotline-run"), "--rw", str(tmp_path / "missing"), "true"], capture_output=True)
    assert bad_rw.returncode == 2
    bad_ro = subprocess.run([str(BIN / "dotline-run"), "--ro", str(tmp_path / "missing"), "true"], capture_output=True)
    assert bad_ro.returncode == 2

    log = tmp_path / "bwrap.log"
    mock = tmp_path / "bwrap"
    mock.write_text(f"#!/usr/bin/env bash\nprintf '%s\\n' \"$*\" > '{log}'\n", encoding="utf-8")
    mock.chmod(mock.stat().st_mode | stat.S_IXUSR)
    ro_dir = tmp_path / "ro"
    ro_dir.mkdir()
    env = {**os.environ, "PATH": f"{tmp_path}:{os.environ['PATH']}"}
    subprocess.run([str(BIN / "dotline-run"), "--offline", "--ro", str(ro_dir), "true"], check=True, env=env)
    args = log.read_text(encoding="utf-8")
    assert "--cap-drop ALL" in args
    assert "--unshare-net" in args
    assert f"--ro-bind {ro_dir}" in args


def test_dotline_harden_behavior() -> None:
    assert subprocess.run([str(BIN / "dotline-harden")], capture_output=True).returncode == 2
    assert subprocess.run([str(BIN / "dotline-harden"), "--strict"], capture_output=True).returncode == 2
    ok = subprocess.run([str(BIN / "dotline-harden"), "true"], capture_output=True)
    assert ok.returncode == 0


def test_plasma_layout_and_sddm_qt6_theme() -> None:
    layout = (
        REPO
        / "files/system/usr/share/plasma/look-and-feel/org.dotline.desktop/contents/layouts/org.kde.plasma.desktop-layout.js"
    ).read_text(encoding="utf-8")
    assert 'panel.location = "top"' in layout
    assert "panel.height = 28" in layout
    assert "org.dotline.dotclock" in layout
    assert layout.count("{") == layout.count("}")
    assert layout.count("(") == layout.count(")")

    sddm_conf = (REPO / "files/system/etc/sddm.conf.d/10-dotline.conf").read_text(encoding="utf-8")
    assert "Current=dotline" in sddm_conf

    meta = (REPO / "files/system/usr/share/sddm/themes/dotline/metadata.desktop").read_text(encoding="utf-8")
    assert "QtVersion=6" in meta
    assert "Theme-Id=dotline" in meta

    qml = (REPO / "files/system/usr/share/sddm/themes/dotline/Main.qml").read_text(encoding="utf-8")
    assert "import QtQuick\n" in qml
    assert "TextField" not in qml
    assert "import SddmComponents" not in qml
    assert 'font.family: "Doto"' in qml
    assert qml.count("{") == qml.count("}")
    assert qml.count("(") == qml.count(")")


def test_dotline_ctl_and_iso_config(tmp_path: pathlib.Path) -> None:
    assert subprocess.run([str(BIN / "dotline-ctl"), "--help"], capture_output=True).returncode == 0
    ug = subprocess.run([str(BIN / "dotline-ctl"), "usbguard"], check=True, capture_output=True, text=True)
    assert "generate-policy" in ug.stdout
    bad = subprocess.run([str(BIN / "dotline-ctl"), "bogus"], capture_output=True)
    assert bad.returncode == 2

    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    scx_log = tmp_path / "scx.log"
    scx = bin_dir / "scxctl"
    scx.write_text(f"#!/usr/bin/env bash\nprintf '%s\\n' \"$*\" >> '{scx_log}'\n", encoding="utf-8")
    scx.chmod(scx.stat().st_mode | stat.S_IXUSR)
    env = {**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}"}
    subprocess.run([str(BIN / "dotline-ctl"), "sched", "lavd"], check=True, env=env)
    assert "switch --sched lavd" in scx_log.read_text(encoding="utf-8")

    desktop = (REPO / "files/system/usr/share/applications/dotline-ctl.desktop").read_text(encoding="utf-8")
    assert "[Desktop Entry]" in desktop and "Exec=foot -e dotline-ctl" in desktop

    disk_toml = (REPO / "iso/dotline-disk.toml").read_text(encoding="utf-8")
    assert "[[customizations.filesystem]]" in disk_toml

    strip_sh = (REPO / "files/scripts/strip-plasma.sh").read_text(encoding="utf-8")
    assert "confdir /etc/chrony.d" in strip_sh
    assert "Dotline OS 45" in strip_sh
    assert "/run/unbound" in strip_sh

    for swap_script in ("swap-kernel-cachyos.sh", "swap-kernel-cachyos-lts.sh"):
        txt = (REPO / "files/scripts" / swap_script).read_text(encoding="utf-8")
        assert "chmod 0600" in txt
        assert "chmod 0644" not in txt
        assert "/boot/symvers-*.zst" in txt
        assert "/run/dnf" in txt


def test_netinst_iso_kickstart_and_workflow() -> None:
    ks = (REPO / "iso/dotline-netinst.ks.in").read_text(encoding="utf-8")
    directives = "\n".join(line for line in ks.splitlines() if line.strip() and not line.strip().startswith("#"))
    assert 'bootc --source-imgref="registry:ghcr.io/dev-kartik-codes/@PROFILE@:45"' in directives
    assert '--target-imgref="ghcr.io/dev-kartik-codes/@PROFILE@:45"' in directives
    assert "--composefs" not in directives
    assert "rootpw" not in directives and "clearpart" not in directives and "zerombr" not in directives
    assert "reboot --eject" in directives

    script = (REPO / "scripts/build-netinst-iso.sh").read_text(encoding="utf-8")
    assert "42abc36792f91575b2f541db19110cc661864819031e57cd5f5c9ec764ebbddf" in script
    assert "ksvalidator -v F45" in script
    assert "mkksiso" in script

    wf = yaml.safe_load((REPO / ".github/workflows/build-iso.yml").read_text(encoding="utf-8"))
    assert "workflow_dispatch" in wf[True] or "workflow_dispatch" in wf.get("on", {})
    assert "prepare" in wf["jobs"] and "build-netinst" in wf["jobs"]


def test_offline_bootc_iso_contract() -> None:
    ks = (REPO / "iso/interactive-defaults.ks.in").read_text(encoding="utf-8")
    directives = "\n".join(line for line in ks.splitlines() if line.strip() and not line.strip().startswith("#"))
    assert 'bootc --source-imgref="containers-storage:ghcr.io/dev-kartik-codes/@PROFILE@:45"' in directives
    assert '--target-imgref="ghcr.io/dev-kartik-codes/@PROFILE@:45"' in directives
    assert "--composefs" not in directives
    assert "registry:" not in directives
    assert "rootpw" not in directives and "clearpart" not in directives and "zerombr" not in directives

    iso_yaml = (REPO / "iso/iso.yaml.in").read_text(encoding="utf-8")
    rendered = yaml.safe_load(iso_yaml.replace("@PROFILE@", "dotline-core").replace("@ISO_LABEL@", "DOTLINE-45-OFFLINE"))
    assert rendered["label"] == "DOTLINE-45-OFFLINE"
    assert any("Offline" in e["name"] for e in rendered["grub2"]["entries"])
    assert all("enforcing=0" in e["linux"] and "selinux=0" not in e["linux"] for e in rendered["grub2"]["entries"])

    cf = (REPO / "iso/Containerfile.installer").read_text(encoding="utf-8")
    for pkg in ("anaconda", "anaconda-gui", "dracut-live", "grub2-efi-x64-cdboot", "grub2-pc-modules", "shim-x64", "squashfs-tools", "xorriso", "isomd5sum", "fuse-overlayfs"):
        assert pkg in cf, f"Containerfile.installer missing {pkg}"
    assert "/usr/lib/image-builder/bootc/iso.yaml" in cf
    assert "/usr/share/anaconda/interactive-defaults.ks" in cf
    assert "anaconda dmsquash-live livenet" in cf
    assert "var-tmp.mount" in cf
    assert "bootloader-update.service" in cf
    assert "patch-anaconda-offline.py" in cf
    patch_py = (REPO / "iso/patch-anaconda-offline.py").read_text(encoding="utf-8")
    assert "containers-storage:" in patch_py and "network_required" in patch_py

    wf = yaml.safe_load((REPO / ".github/workflows/build-offline-iso.yml").read_text(encoding="utf-8"))
    step_text = (REPO / ".github/workflows/build-offline-iso.yml").read_text(encoding="utf-8")
    assert "osbuild/image-builder-action@a56f95dd77327e604a4f4d9fc06a9641313fda36" in step_text
    assert "image_type: bootc-generic-iso" in step_text
    assert "bootc_default_fs: btrfs" in step_text
    assert "iso-45-offline" in step_text
    assert "SELINUX=Enforcing" in step_text
    assert "build-offline" in wf["jobs"]


