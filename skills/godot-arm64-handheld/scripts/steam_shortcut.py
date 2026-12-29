#!/usr/bin/env python3
"""List / add Steam non-Steam shortcuts in the binary shortcuts.vdf (Armada OS / Odin 3).

  python3 steam_shortcut.py list
  python3 steam_shortcut.py add "Hermes" /var/home/armada/.local/bin/hermes /var/home/armada \
      "/usr/libexec/armada/armada-game-launch %command% desktop --skip-build" \
      --icon /var/home/armada/.local/share/icons/hicolor/256x256/apps/hermes.png

Always STOP Steam before editing and start it again afterwards (Steam rewrites the file on
exit). On Armada Desktop Mode Steam runs from /usr/libexec/armada/launch-steam --desktop
(transient unit app-steam@<hash>.service); after stopping it, relaunch that launcher in
the user session (transient user unit or background process) and wait ~15 s.
"""
import argparse, glob, os, shutil, struct, sys, time, zlib


def default_path():
    hits = glob.glob(os.path.expanduser("~/.local/share/Steam/userdata/*/config/shortcuts.vdf"))
    if not hits:
        sys.exit("shortcuts.vdf not found under ~/.local/share/Steam/userdata")
    return hits[0]


def read_cstr(data, idx):
    end = data.index(b"\x00", idx)
    return data[idx:end].decode("utf-8", "replace"), end + 1


def parse_dict(data, idx):
    d = {}
    while True:
        t = data[idx]; idx += 1
        if t == 0x08:
            return d, idx
        key, idx = read_cstr(data, idx)
        if t == 0x00: val, idx = parse_dict(data, idx)
        elif t == 0x01: val, idx = read_cstr(data, idx)
        elif t == 0x02: val = struct.unpack_from("<i", data, idx)[0]; idx += 4
        elif t == 0x03: val = struct.unpack_from("<f", data, idx)[0]; idx += 4
        elif t == 0x07: val = struct.unpack_from("<Q", data, idx)[0]; idx += 8
        elif t == 0x0A: val = struct.unpack_from("<q", data, idx)[0]; idx += 8
        else: raise ValueError("unknown VDF type %d" % t)
        d[key] = (t, val)


def parse(data):
    assert data[0] == 0x00, "not a binary VDF"
    key, idx = read_cstr(data, 1)
    d, idx = parse_dict(data, idx)
    return key, d, data[idx:]  # Steam leaves a trailing 0x08: keep it


def dump_dict(d):
    out = bytearray()
    for k, (t, v) in d.items():
        kb = k.encode() + b"\x00"
        if t == 0x00: out += b"\x00" + kb + dump_dict(v) + b"\x08"
        elif t == 0x01: out += b"\x01" + kb + v.encode() + b"\x00"
        elif t == 0x02: out += b"\x02" + kb + struct.pack("<i", v)
        elif t == 0x03: out += b"\x03" + kb + struct.pack("<f", v)
        elif t == 0x07: out += b"\x07" + kb + struct.pack("<Q", v)
        elif t == 0x0A: out += b"\x0A" + kb + struct.pack("<q", v)
        else: raise ValueError(t)
    return bytes(out)


def dump(key, d, tail=b""):
    return b"\x00" + key.encode() + b"\x00" + dump_dict(d) + b"\x08" + tail


def s32(v):
    return v - (1 << 32) if v >= (1 << 31) else v


def cmd_list(path):
    key, d, tail = parse(open(path, "rb").read())
    print("%s: %d entries (tail %s)" % (path, len(d), tail.hex()))
    for k, (t, s) in d.items():
        print(k, "|", s.get("AppName", (0, ""))[1], "|", s.get("Exe", (0, ""))[1], "|",
              s.get("LaunchOptions", (0, ""))[1])


def cmd_add(path, name, exe, startdir, opts, icon="", flatpak=""):
    raw = open(path, "rb").read()
    key, d, tail = parse(raw)
    if dump(key, d, tail) != raw:
        sys.exit("parse/dump round-trip differs; refusing to write")
    for k, (t, s) in d.items():
        if s.get("AppName", (0, ""))[1] == name:
            print("already exists:", name, "(index %s)" % k)
            return
    nums = [int(k) for k in d if k.isdigit()]
    idx = str(max(nums) + 1 if nums else 0)
    exe_q = exe if exe.startswith('"') else '"%s"' % exe
    sd_q = startdir if startdir.startswith('"') else '"%s/"' % startdir.rstrip("/")
    appid = (zlib.crc32((exe_q + name).encode("utf-8")) & 0xFFFFFFFF) | 0x80000000
    d[idx] = (0x00, {
        "appid": (0x02, s32(appid)), "AppName": (0x01, name), "Exe": (0x01, exe_q),
        "StartDir": (0x01, sd_q), "icon": (0x01, icon), "ShortcutPath": (0x01, ""),
        "LaunchOptions": (0x01, opts), "IsHidden": (0x02, 0), "AllowDesktopConfig": (0x02, 1),
        "AllowOverlay": (0x02, 1), "OpenVR": (0x02, 0), "Devkit": (0x02, 0),
        "DevkitGameID": (0x01, ""), "DevkitOverrideAppID": (0x02, 0), "LastPlayTime": (0x02, 0),
        "FlatpakAppID": (0x01, flatpak), "sortas": (0x01, ""), "tags": (0x00, {}),
    })
    bak = path + ".bak-" + time.strftime("%Y%m%d-%H%M%S")
    shutil.copy2(path, bak)
    with open(path, "wb") as f:
        f.write(dump(key, d, tail))
    print("added %r index %s appid %d (signed %d); backup %s" % (name, idx, appid, s32(appid), bak))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--file", help="shortcuts.vdf path (default: auto-detect under ~/.local/share/Steam/userdata)")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("list")
    a = sub.add_parser("add")
    a.add_argument("name"); a.add_argument("exe"); a.add_argument("startdir"); a.add_argument("launch_options")
    a.add_argument("--icon", default=""); a.add_argument("--flatpak", default="")
    ns = ap.parse_args()
    path = ns.file or default_path()
    if ns.cmd == "list":
        cmd_list(path)
    else:
        cmd_add(path, ns.name, ns.exe, ns.startdir, ns.launch_options, ns.icon, ns.flatpak)


if __name__ == "__main__":
    main()
