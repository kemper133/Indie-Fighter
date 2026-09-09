"""Install only Godot's Windows x86-64 release template from its TPZ.

The official TPZ contains every export platform and is over 1 GB. ZIP central
directory and HTTP Range support let this helper fetch only the one executable
needed for the offline Windows playtest. No third-party Python packages are
required. Run with the same Python available to Codex, then export normally.
"""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import struct
import urllib.request
import zlib


DEFAULT_URL = (
    "https://downloads.godotengine.org/"
    "?flavor=stable&platform=templates&slug=export_templates.tpz&version=4.7.2"
)
VERSION = "4.7.2.stable"
WANTED_ENTRY = "templates/windows_release_x86_64.exe"
REQUEST_HEADERS = {"User-Agent": "Indie-Fighter-Godot-Template-Installer/1.0"}


def fetch_range(url: str, start: int, end: int) -> bytes:
    headers = dict(REQUEST_HEADERS)
    headers["Range"] = f"bytes={start}-{end}"
    request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request) as response:
        data = response.read()
    expected = end - start + 1
    if len(data) != expected:
        raise RuntimeError(f"Range request returned {len(data)} bytes; expected {expected}")
    return data


def remote_size(url: str) -> int:
    request = urllib.request.Request(url, headers=REQUEST_HEADERS, method="HEAD")
    with urllib.request.urlopen(request) as response:
        value = response.headers.get("Content-Length")
    if value is None:
        raise RuntimeError("Template server did not provide Content-Length")
    return int(value)


def central_directory(url: str, size: int) -> bytes:
    tail_size = min(size, 65557)
    tail = fetch_range(url, size - tail_size, size - 1)
    marker = tail.rfind(b"PK\x05\x06")
    if marker < 0:
        raise RuntimeError("Could not find ZIP end-of-central-directory record")
    record = tail[marker : marker + 22]
    directory_size = struct.unpack_from("<I", record, 12)[0]
    directory_offset = struct.unpack_from("<I", record, 16)[0]
    return fetch_range(url, directory_offset, directory_offset + directory_size - 1)


def find_entry(directory: bytes, wanted: str) -> tuple[int, int, int, int]:
    cursor = 0
    while cursor < len(directory):
        if directory[cursor : cursor + 4] != b"PK\x01\x02":
            raise RuntimeError("Invalid ZIP central-directory header")
        method = struct.unpack_from("<H", directory, cursor + 10)[0]
        compressed_size = struct.unpack_from("<I", directory, cursor + 20)[0]
        uncompressed_size = struct.unpack_from("<I", directory, cursor + 24)[0]
        name_length = struct.unpack_from("<H", directory, cursor + 28)[0]
        extra_length = struct.unpack_from("<H", directory, cursor + 30)[0]
        comment_length = struct.unpack_from("<H", directory, cursor + 32)[0]
        local_offset = struct.unpack_from("<I", directory, cursor + 42)[0]
        name_start = cursor + 46
        name = directory[name_start : name_start + name_length].decode("utf-8")
        if name == wanted:
            return local_offset, compressed_size, uncompressed_size, method
        cursor = name_start + name_length + extra_length + comment_length
    raise RuntimeError(f"ZIP entry not found: {wanted}")


def fetch_entry(
    url: str,
    local_offset: int,
    compressed_size: int,
    uncompressed_size: int,
    method: int,
) -> bytes:
    header = fetch_range(url, local_offset, local_offset + 29)
    if header[:4] != b"PK\x03\x04":
        raise RuntimeError("Invalid ZIP local-file header")
    name_length = struct.unpack_from("<H", header, 26)[0]
    extra_length = struct.unpack_from("<H", header, 28)[0]
    data_start = local_offset + 30 + name_length + extra_length
    compressed = fetch_range(url, data_start, data_start + compressed_size - 1)
    if method == 0:
        result = compressed
    elif method == 8:
        result = zlib.decompress(compressed, -zlib.MAX_WBITS)
    else:
        raise RuntimeError(f"Unsupported ZIP compression method: {method}")
    if len(result) != uncompressed_size:
        raise RuntimeError(
            f"Extracted {len(result)} bytes; expected {uncompressed_size}"
        )
    return result


def default_destination() -> Path:
    appdata = os.environ.get("APPDATA")
    if not appdata:
        raise RuntimeError("APPDATA is not defined")
    return Path(appdata) / "Godot" / "export_templates" / VERSION


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--url", default=DEFAULT_URL)
    parser.add_argument("--destination", type=Path, default=default_destination())
    args = parser.parse_args()

    destination: Path = args.destination
    output = destination / "windows_release_x86_64.exe"
    if output.is_file() and output.stat().st_size > 0:
        print(f"Template already installed: {output}")
        return

    size = remote_size(args.url)
    directory = central_directory(args.url, size)
    entry = find_entry(directory, WANTED_ENTRY)
    binary = fetch_entry(args.url, *entry)
    destination.mkdir(parents=True, exist_ok=True)
    temporary = output.with_suffix(".exe.part")
    temporary.write_bytes(binary)
    temporary.replace(output)
    (destination / "version.txt").write_text(VERSION + "\n", encoding="utf-8")
    print(f"Installed {len(binary)} bytes: {output}")


if __name__ == "__main__":
    main()
