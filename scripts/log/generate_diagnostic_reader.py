#!/usr/bin/env python3
"""从已解密 JSON 生成离线诊断阅读器，不改变 App 采集或解密规则。"""

import argparse
import json
import os
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit

KINDS = {"api_request", "api_request_error", "WS信息",
         "page_view", "button_click", "normal_event"}


def safe_label(value):
    if not isinstance(value, str) or not re.fullmatch(r"[\w .:/()\-]{1,120}", value):
        return ""
    return re.sub(r"\d{6,}|[0-9a-fA-F]{16,}", "[ID]", value)


def safe_path(value):
    try:
        path = urlsplit(value if isinstance(value, str) else "").path
    except ValueError:
        return ""
    return "/".join(safe_label(part) if re.fullmatch(r"[A-Za-z_][\w.-]{0,47}", part)
                    else "[ID]" if part else "" for part in path.split("/"))


# 仅展示已知连接状态和业务数值，不把 extra_data 中的任意文本带入可分享的 HTML。
# 字符串金额原样保留，读取 JSON 小数时也保留十进制文本，避免浮点二次舍入。
WS_LABELS = {"manager", "action", "source_action", "type", "scheme", "state", "status", "symbol", "coin", "error_type"}
WS_NUMBERS = {
    "queue_size", "max_queue_size", "channels_count", "ping_interval", "code", "reason_length", "fieldCount", "suppressed_count",
    "positionType", "positionSide", "contractType", "underlyingType", "positionSize",
    "closeOrderSize", "availableCloseSize", "entryPrice", "openOrderSize", "isolatedMargin",
    "openOrderMarginFrozen", "realizedProfit", "leverage", "triggerPriceType",
    "triggerProfitPrice", "triggerStopPrice", "closeProfit", "totalFee", "totalFundFee",
    "availableBalance", "walletBalance", "crossedMargin", "bonus", "coupon",
}
WS_FLAGS = {"is_user", "is_connected", "is_user_disconnected", "autoMargin", "welfareAccount"}


def ws_details(event):
    extra = event.get("extra_data")
    if not isinstance(extra, dict):
        return None
    result = {}
    for key, value in extra.items():
        if key in {"first_at", "last_at"} and isinstance(value, str) and re.fullmatch(
                r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?", value):
            result[key] = value
        elif key in WS_LABELS and isinstance(value, str):
            label = safe_label(value)
            if label:
                result[key] = label
        elif key in WS_NUMBERS and (
                type(value) is int or isinstance(value, str)
                and re.fullmatch(r"-?[0-9]{1,24}(?:\.[0-9]{1,18})?", value)):
            result[key] = value
        elif key in WS_FLAGS and type(value) in (bool, int):
            result[key] = value
    return result or None


def collect_rows(source):
    # 阅读器不从缺失数据推断服务端响应；HTTP 与 WS 使用各自真实采集字段。
    rows = []
    for file in sorted(source.rglob("*.json")):
        events = json.loads(file.read_text(encoding="utf-8"), parse_float=str)
        if not isinstance(events, list):
            raise ValueError("日志文件必须为事件数组")
        for event in events:
            if not isinstance(event, dict):
                continue
            kind = event.get("event_type")
            time = event.get("timestamp", "")
            if (not isinstance(kind, str) or kind not in KINDS
                    or not isinstance(time, str)
                    or not re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?", time)):
                continue
            method = str(event.get("method", "")).upper()
            status = event.get("status_code")
            details, note = None, ""
            if kind.startswith("api_request"):
                target = safe_path(event.get("api_path"))
                details = event.get("diagnostic_response")
            else:
                target = safe_label(event.get("page_name") or event.get("event_name")
                                    or event.get("button_name") or event.get("topic"))
                if kind == "WS信息":
                    details = ws_details(event)
                    extra = event.get("extra_data")
                    if isinstance(extra, dict) and set(extra) == {"fieldCount"}:
                        note = "仅记录字段数量，未采集消息正文"
            rows.append([
                time, kind,
                method if method in {"GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "OPTIONS"} else "",
                target, status if type(status) is int and 100 <= status <= 599 else "",
                details, note,
            ])
    rows.sort(key=lambda row: row[0], reverse=True)
    return rows


def generate(source, output):
    rows = collect_rows(source)
    payload = json.dumps(rows, ensure_ascii=False, allow_nan=False).replace("<", "\\u003c")
    template = Path(__file__).with_name("diagnostic_reader.html").read_text(encoding="utf-8")
    # 排他创建并限制明文阅读器权限，避免覆盖已有排障产物。
    descriptor = os.open(output, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(descriptor, "w", encoding="utf-8") as stream:
        stream.write(template.replace("__DATA__", payload))
    return len(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="解密后的 JSON 日志目录")
    parser.add_argument("output", type=Path, help="尚不存在的输出 HTML 文件")
    args = parser.parse_args()
    try:
        if not args.input.is_dir():
            raise ValueError("输入必须为已存在的 JSON 日志目录")
        count = generate(args.input, args.output)
    except (OSError, ValueError, TypeError):
        # 不打印 JSON 解码上下文，避免日志内容或身份信息进入终端。
        print("生成失败：请检查 JSON 格式、输入目录及输出文件是否已存在。", file=sys.stderr)
        return 1
    print(f"已生成 {count} 条事件：{args.output}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
