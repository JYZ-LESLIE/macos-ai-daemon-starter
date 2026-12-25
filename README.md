# macos-ai-daemon-starter

在 Mac (Apple Silicon) 本机用原生 `launchd` 常驻运行 24×7 AI Agent 守护进程的最小防坑骨架：**绕开 iCloud/Desktop TCC `exit 127` 静默假死** + **三层省钱路由（砍掉 ~90% 云端 API 轮询账单）** + **每日预算硬熔断与原子写盘**。

## 为什么做这个小工具？

在 Mac 上长期挂 20+ 个全天候自动化 Agent（盯价格异动、收件箱单据归档、多源情报巡检）最常踩两个大坑：

1. **`launchd` 读 iCloud 目录静默假死 (`exit 127`)**：在交互终端手动跑 `python3` 一切正常，一旦写进 `~/Library/LaunchAgents/*.plist` 指向 `~/Library/Mobile Documents`（iCloud 同步盘）或 `~/Desktop`，macOS TCC 权限会直接拦截后台 `/bin/zsh` 报 `can't open input file (exit 127)`。解法是通过 `install_launchd.sh` 将运行态自动增量同步到 `~/.local/share/<daemon>/` 独立目录。
2. **无脑用旗舰大模型轮询烧爆 `$80` API 上限**：把每次定时唤醒拆成**物理隔离的三层漏斗**：
   - **Tier 1 (`0 Token / $0`)**：纯 Python SHA-256 快照与数值分位比对，无实质变化 15ms 内直接 `exit 0`；
   - **Tier 2 (`本机 Ollama GPU / $0`)**：调用 Apple Silicon 本地常驻模型（显式锁 `num_ctx: 4096` 防 20GB+ 模型冷加载超时）过滤 90% 页面噪音与误报；
   - **Tier 3 (`云端大模型 + 预算熔断器`)**：仅前 `<5%` 高价值异动唤醒云端 Frontier API，配 `tempfile + os.replace` 原子日预算账本（`--max-daily-usd`）与 `mkdir` 原子目录锁防止重叠并发脑裂。

## 30 秒上手体验

```bash
git clone https://github.com/JYZ-LESLIE/macos-ai-daemon-starter.git
cd macos-ai-daemon-starter

# 1. 运行本地三层省钱漏斗基准演示（零外部依赖，仅需 Python 3.9+）
python3 daemon_guard.py --demo

# 2. 一键将守护进程部署到 ~/.local/share/ 独立 TCC 安全目录并交由 launchd 托管
chmod +x install_launchd.sh
./install_launchd.sh my-price-patrol 600
```

## License

MIT
