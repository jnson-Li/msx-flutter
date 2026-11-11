#!/usr/bin/env python3
"""Authenticate an MSX diagnostic archive and extract only its JSON files."""

import argparse
import io
import os
from pathlib import Path, PurePosixPath, PureWindowsPath
import re
import shutil
import stat
import sys
import zipfile

from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM


MAX_ARCHIVE_BYTES = 320 * 1024 * 1024
MAX_JSON_BYTES = 320 * 1024 * 1024
MAX_MEMBERS = 10_000


def read_key(key_format):
    if key_format == "legacy":
        passphrase = os.environ.get("USER_BEHAVIOR_LOG_PASSPHRASE", "").encode("utf-8")
        if not passphrase:
            raise ValueError("请设置 USER_BEHAVIOR_LOG_PASSPHRASE")
        return (passphrase * ((32 + len(passphrase) - 1) // len(passphrase)))[:32]

    key_hex = os.environ.get("USER_BEHAVIOR_LOG_AES_KEY", "")
    if not re.fullmatch(r"[0-9a-fA-F]{64}", key_hex):
        raise ValueError("请设置 64 位十六进制的 USER_BEHAVIOR_LOG_AES_KEY")
    return bytes.fromhex(key_hex)


def extract_json(payload, output):
    with zipfile.ZipFile(io.BytesIO(payload)) as archive:
        members = archive.infolist()
        if len(members) > MAX_MEMBERS:
            raise ValueError("归档条目数量超限")
        files = {}
        total = 0
        for member in members:
            path = PurePosixPath(member.filename)
            if (path.is_absolute() or ".." in path.parts
                    or PureWindowsPath(member.filename).drive
                    or "\\" in member.filename
                    or stat.S_ISLNK(member.external_attr >> 16)):
                raise ValueError("归档含不安全的文件路径")
            if member.is_dir() or path.suffix.lower() != ".json":
                continue
            if path in files:
                raise ValueError("归档含重复 JSON 路径")
            files[path] = member
            total += member.file_size
        if not files or total > MAX_JSON_BYTES:
            raise ValueError("归档无 JSON 日志或解压大小超限")

        output.mkdir(mode=0o700)
        try:
            for path, member in files.items():
                target = output.joinpath(*path.parts)
                target.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
                with archive.open(member) as source, target.open("xb") as destination:
                    shutil.copyfileobj(source, destination)
        except BaseException:
            shutil.rmtree(output)
            raise
        return len(files)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="加密日志包 .zip.enc")
    parser.add_argument("--output", "-o", type=Path, required=True,
                        help="尚不存在的输出目录，父目录需已存在")
    parser.add_argument("--key-format", choices=("legacy", "hex"), default="legacy",
                        help="旧包用 legacy，新包用 hex")
    args = parser.parse_args()
    try:
        key = read_key(args.key_format)
        with args.input.open("rb") as source:
            encrypted = source.read(MAX_ARCHIVE_BYTES + 1)
        if not 28 < len(encrypted) <= MAX_ARCHIVE_BYTES:
            raise ValueError("加密归档大小不在允许范围内")
        payload = AESGCM(key).decrypt(encrypted[:12], encrypted[12:], None)
        count = extract_json(payload, args.output)
    except InvalidTag:
        print("解密失败：密钥不匹配或文件已损坏。", file=sys.stderr)
        return 1
    except (OSError, ValueError, RuntimeError, zipfile.BadZipFile) as error:
        print(f"处理失败：{error}", file=sys.stderr)
        return 1
    print(f"已解密并提取 {count} 个 JSON 文件。")
    return 0


if __name__ == "__main__":
    sys.exit(main())
