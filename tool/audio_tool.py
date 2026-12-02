#!/usr/bin/env python3
"""Offline-audio build & verification tooling for sermons_almawi.

Commands:
  python3 tool/audio_tool.py fetch
      Downloads all 26 sermons into assets/audio/ and verifies:
      - lib/data/sermons_data.dart matches audio_manifest.json
      - remote list.json matches all 26 numbers & titles
      - every file matches its exact byte size, valid MP4/M4A structure,
        duration, and embedded title tag

  python3 tool/audio_tool.py apk <path/to/app-release.apk>
      Verifies the built APK contains all 26 audio files uncompressed
      (ZIP_STORED) and byte-for-byte identical (SHA-256) to assets/audio/.
"""
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import time
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(ROOT, "audio_manifest.json")
DART_DATA = os.path.join(ROOT, "lib", "data", "sermons_data.dart")
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")
EXPECTED_COUNT = 26


def fail(msg):
    print(f"::error::{msg}")
    print(f"FAILED: {msg}")
    sys.exit(1)


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def curl(url, out):
    last = ""
    for attempt in range(1, 6):
        r = subprocess.run(
            ["curl", "-fsSL", "--retry", "3", "--max-time", "600", "-o", out, url],
            capture_output=True,
            text=True,
        )
        if r.returncode == 0:
            return
        last = r.stderr.strip()
        print(f"  attempt {attempt} failed: {last}")
        time.sleep(3 * attempt)
    fail(f"could not download {url}: {last}")


def _boxes(data, start, end):
    pos = start
    while pos + 8 <= end:
        size, typ = struct.unpack(">I4s", data[pos : pos + 8])
        hdr = 8
        if size == 1:
            size = struct.unpack(">Q", data[pos + 8 : pos + 16])[0]
            hdr = 16
        elif size == 0:
            size = end - pos
        if size < hdr:
            return
        yield typ, pos + hdr, pos + size
        pos += size


def inspect_m4a(path):
    """Returns (duration_seconds, embedded_title) using MP4 box parsing."""
    with open(path, "rb") as f:
        head = f.read(12)
    if len(head) < 12 or head[4:8] != b"ftyp":
        raise ValueError("missing ftyp box (not an MP4/M4A file)")

    size = os.path.getsize(path)
    moov = None
    with open(path, "rb") as f:
        pos = 0
        while pos + 8 <= size:
            f.seek(pos)
            h = f.read(16)
            bsize, typ = struct.unpack(">I4s", h[:8])
            hdr = 8
            if bsize == 1:
                bsize = struct.unpack(">Q", h[8:16])[0]
                hdr = 16
            elif bsize == 0:
                bsize = size - pos
            if bsize < hdr:
                raise ValueError("corrupt box size")
            if typ == b"moov":
                f.seek(pos + hdr)
                moov = f.read(bsize - hdr)
                break
            pos += bsize
    if moov is None:
        raise ValueError("missing moov box")

    duration = None
    title = None
    for typ, s, e in _boxes(moov, 0, len(moov)):
        if typ == b"mvhd":
            ver = moov[s]
            if ver == 1:
                ts, dur = struct.unpack(">IQ", moov[s + 20 : s + 32])
            else:
                ts, dur = struct.unpack(">II", moov[s + 12 : s + 20])
            duration = dur / ts
        elif typ == b"udta":
            for t2, s2, e2 in _boxes(moov, s, e):
                if t2 != b"meta":
                    continue
                for t3, s3, e3 in _boxes(moov, s2 + 4, e2):
                    if t3 != b"ilst":
                        continue
                    for t4, s4, e4 in _boxes(moov, s3, e3):
                        if t4 == b"\xa9nam":
                            for t5, s5, e5 in _boxes(moov, s4, e4):
                                if t5 == b"data":
                                    title = moov[s5 + 8 : e5].decode("utf-8", "replace")
    if duration is None:
        raise ValueError("missing mvhd")
    return round(duration, 3), (title or "")


def norm(s):
    s = re.sub(r"[\u064B-\u065F\u0670\u0640]", "", s)
    s = s.replace("أ", "ا").replace("إ", "ا").replace("آ", "ا")
    s = s.replace("ى", "ي").replace("ة", "ه").replace("ؤ", "و").replace("ئ", "ي")
    return re.sub(r"\s+", " ", s).strip()


def dart_str(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


def render_dart(entries):
    lines = [
        "// GENERATED from audio_manifest.json - do not edit by hand.",
        "// CI verifies this file matches audio_manifest.json before building.",
        "import '../models/sermon.dart';",
        "",
        "const List<Sermon> kSermons = <Sermon>[",
    ]
    for e in entries:
        lines.append(
            f"  Sermon(n: {e['n']}, title: {dart_str(e['title'])}, "
            f"ext: 'm4a', sizeBytes: {e['size']}),"
        )
    lines.append("];")
    lines.append("")
    return "\n".join(lines)


def load_manifest():
    with open(MANIFEST, encoding="utf-8") as f:
        m = json.load(f)
    if m["count"] != EXPECTED_COUNT or len(m["sermons"]) != EXPECTED_COUNT:
        fail(f"manifest does not contain exactly {EXPECTED_COUNT} sermons")
    return m


def cmd_fetch():
    m = load_manifest()
    entries = m["sermons"]

    with open(DART_DATA, encoding="utf-8") as f:
        current_dart = f.read()
    if current_dart != render_dart(entries):
        fail("lib/data/sermons_data.dart does not match audio_manifest.json")
    print("OK  lib/data/sermons_data.dart matches audio_manifest.json")

    os.makedirs(AUDIO_DIR, exist_ok=True)
    tmp_list = os.path.join(AUDIO_DIR, "_list.json")
    curl(m["list_url"], tmp_list)
    with open(tmp_list, encoding="utf-8") as f:
        remote = json.load(f)
    os.remove(tmp_list)

    remote_map = {s["n"]: s["title"].strip() for s in remote["sermons"]}
    if remote.get("ext") != m["ext"] or remote.get("base_url") != m["base_url"]:
        fail("remote list.json changed base_url or ext")
    if sorted(remote_map) != list(range(1, EXPECTED_COUNT + 1)):
        fail(f"remote list.json numbers are not exactly 1..{EXPECTED_COUNT}")
    for e in entries:
        if remote_map[e["n"]] != e["title"]:
            fail(
                f"title of #{e['n']} changed remotely: "
                f"{remote_map[e['n']]!r} != {e['title']!r}"
            )
    print(f"OK  remote list.json matches manifest ({EXPECTED_COUNT} sermons)")

    for e in entries:
        n = e["n"]
        dest = os.path.join(AUDIO_DIR, f"{n}.m4a")
        print(f"#{n}: {e['title']}")
        curl(f"{m['base_url']}{n}.m4a", dest)
        size = os.path.getsize(dest)
        if size != e["size"]:
            fail(f"#{n} size {size} != expected {e['size']}")
        try:
            dur, tag = inspect_m4a(dest)
        except Exception as ex:
            fail(f"#{n} is not a valid m4a: {ex}")
        if abs(dur - e["duration"]) > 0.1:
            fail(f"#{n} duration {dur} != expected {e['duration']}")
        if tag.strip() != e["embedded_title"]:
            fail(f"#{n} embedded title {tag.strip()!r} != expected {e['embedded_title']!r}")
        if e["title_inside_embedded"] and norm(e["title"]) not in norm(tag):
            fail(f"#{n} embedded title does not contain list title")
        print(f"   ok  {size} bytes  {dur}s  tag matches")

    present = sorted(f for f in os.listdir(AUDIO_DIR) if f.endswith(".m4a"))
    want = sorted(f"{n}.m4a" for n in range(1, EXPECTED_COUNT + 1))
    if present != want:
        fail(f"assets/audio contains unexpected files: {present}")
    print(f"ALL {EXPECTED_COUNT} AUDIO FILES FETCHED AND VERIFIED")


def cmd_apk(apk_path):
    m = load_manifest()
    with zipfile.ZipFile(apk_path) as z:
        info = {i.filename: i for i in z.infolist()}
        for e in m["sermons"]:
            n = e["n"]
            name = f"assets/flutter_assets/assets/audio/{n}.m4a"
            if name not in info:
                fail(f"APK is missing {name}")
            i = info[name]
            if i.file_size != e["size"]:
                fail(f"APK {name}: {i.file_size} bytes != {e['size']}")
            if i.compress_type != zipfile.ZIP_STORED:
                fail(f"APK {name} is compressed (must be stored uncompressed)")
            local_file = os.path.join(AUDIO_DIR, f"{n}.m4a")
            if os.path.exists(local_file):
                h = hashlib.sha256()
                with z.open(i) as f:
                    for chunk in iter(lambda: f.read(1 << 20), b""):
                        h.update(chunk)
                if h.hexdigest() != sha256_of(local_file):
                    fail(f"APK {name}: sha256 differs from assets/audio/{n}.m4a")
        extra = [
            fn
            for fn in info
            if fn.startswith("assets/flutter_assets/assets/audio/") and fn.endswith(".m4a")
        ]
        if len(extra) != EXPECTED_COUNT:
            fail(f"APK holds {len(extra)} audio files, expected {EXPECTED_COUNT}")
    print(f"APK OK: all {EXPECTED_COUNT} audio files verified uncompressed and intact")


if __name__ == "__main__":
    if len(sys.argv) == 2 and sys.argv[1] == "fetch":
        cmd_fetch()
    elif len(sys.argv) == 3 and sys.argv[1] == "apk":
        cmd_apk(sys.argv[2])
    else:
        print(__doc__)
        sys.exit(2)
