#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# MSX 打包机节能配置脚本（macOS / GitLab Runner 常驻 MBP）
# ============================================================
# 用途：
#   打包机必须保持 GitLab Runner 常驻以接收打包任务，因此系统"永不睡眠"；
#   省电靠"显示器/硬盘快速休眠"实现，同时开启网络唤醒与断电自启保证稳定性。
#
# 执行方式（在打包机上）：
#   bash setup_energy_saver.sh
#   （需要 sudo，会提示输入密码）
#
# 配置说明：
#   sleep 0          系统永不睡眠 —— Runner 常驻的前提，整套方案的根基
#   displaysleep 5   显示器 5 分钟自动关闭（省电大头：屏幕 + GPU 渲染）
#   disksleep 10     硬盘 10 分钟休眠（无任务时磁盘零读写）
#   standby 0        关闭深度待机写盘（配合 sleep 0，减少睡眠镜像磁盘写入）
#   hibernatemode 0  关闭 hibernation 写盘
#   powernap 0       关闭 Power Nap 后台周期性唤醒耗电
#   womp 1           网络唤醒（系统异常睡死时可通过局域网/远程唤醒）
#   tcpkeepalive 1   保持网络连接（SSH 远程维护不掉线）
#   ttyskeepawake 1  保持终端会话唤醒
#   autorestart 1    断电恢复后自动开机（无人值守稳定性）
#
# 注意（MBP 合盖）：
#   sleep 0 只防系统主动睡眠，合盖仍可能触发 clamshell 休眠。
#   请保持开盖放置，或合盖 + 外接显示器/键鼠；无头合盖需额外工具。
#
# 不建议：开启低电量模式（lowpowermode），会限制 CPU 性能拖慢打包；
#   空闲时 macOS 本身会自动降频，无需手动干预。
# ============================================================

# 仅支持 macOS
if [ "$(uname -s)" != "Darwin" ]; then
  echo "错误：本脚本仅适用于 macOS 打包机" >&2
  exit 1
fi

# 检查 sudo 可用性（非 root 时先验证授权，避免中途失败）
if [ "$(id -u)" -ne 0 ]; then
  echo "需要 sudo 权限执行节能设置……"
  sudo -v || { echo "sudo 授权失败，无法继续" >&2; exit 1; }
fi

echo "===== 修改前关键节能项 ====="
pmset -g custom | grep -E "^\s*(sleep|displaysleep|disksleep|standby|hibernatemode|powernap|womp|tcpkeepalive|ttyskeepawake|autorestart)" | sed 's/^/  /'

echo
echo "===== 开始应用节能配置 ====="
apply() {
  local key="$1" value="$2"
  echo "  sudo pmset -a $key $value"
  sudo pmset -a "$key" "$value"
}

apply sleep 0          # 系统永不睡眠（Runner 常驻前提）
apply displaysleep 5   # 显示器 5 分钟关闭
apply disksleep 10     # 硬盘 10 分钟休眠
apply standby 0        # 关闭深度待机写盘
apply hibernatemode 0  # 关闭 hibernation 写盘
apply powernap 0       # 关闭 Power Nap 周期性唤醒
apply womp 1           # 网络唤醒
apply tcpkeepalive 1   # 保持网络连接
apply ttyskeepawake 1  # 保持终端会话唤醒
apply autorestart 1    # 断电恢复自动开机

echo
echo "===== 修改后确认 ====="
pmset -g custom | grep -E "^\s*(sleep|displaysleep|disksleep|standby|hibernatemode|powernap|womp|tcpkeepalive|ttyskeepawake|autorestart)" | sed 's/^/  /'

echo
echo "✅ 节能配置完成。预期状态：系统不休眠、显示器 5 分钟关闭、硬盘 10 分钟休眠。"
echo "验证方式："
echo "  1) pmset -g custom 复查各项值"
echo "  2) pmset -g assertions 确认无任务时无进程阻止睡眠"
echo "  3) GitLab 手动触发一个打包任务，确认 Runner 正常接收并执行"
echo "提醒：MBP 请保持开盖，或合盖 + 外接显示器/键鼠，避免 clamshell 休眠导致 Runner 失联。"
