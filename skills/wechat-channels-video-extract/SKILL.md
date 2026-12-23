---
name: wechat-channels-video-extract
description: 从 macOS 本机提取微信视频号（Channels）原视频为可播放 mp4。适用于用户给出 weixin.qq.com/sph/... 视频号分享链接并要求下载/提取视频的场景；使用开源 mitmproxy 被动抓包 + 微信官方 WASM 解密，不操作微信 GUI、不录屏、不用手机。
---

# 微信视频号视频本机提取（macOS）

## 核心事实（先读，避免弯路）

1. **公开网页接口拿不到视频流**：`channels.weixin.qq.com/finder-preview/api/feed/get_feed_info` 只返回封面、文案、作者、互动数；伪装微信 UA/请求头无效。
2. **PC 微信不落盘完整视频**：本地只有封面和 512KB~800KB 加密预下载块（`finder_videoCache_*`）+ 对应的 `seed`，翻缓存找完整 mp4 是徒劳。
3. **必须临时停 VPN 隧道**：Shadowrocket 等 `utun` 默认路由会绕过系统 HTTP 代理，导致抓包工具收不到微信流量。结束后务必恢复。
4. **必须拿到完整精确 URL**：从抓包插件写入的文件读取，禁止从 GUI 截断文本抄写或 OCR 转录（会出错导致 400）。
5. **加密规则**：视频号只加密前 `131072` 字节。算法是微信官方 WASM `WxIsaac64(seed)` 生成 131072 字节密钥流 → `reverse()` → 与密文 XOR。seed 存在本地 IndexedDB 的 `finder:videoCache:` 记录里，按 `encfilekey` 匹配。
6. **一次性密钥流**：同一视频每次请求可能用不同密钥流，但 128KB 之后全是明文且内容一致。因此用配对 seed 解密本地缓存块得到正确头部，再与下载流从 128KB 起的明文拼接，即得完整 mp4。
7. **不要用 computer-use 操作微信**：用户可能明确禁止；全程被动等待微信自身请求即可。

## 前置条件（一次性）

```bash
brew install mitmproxy
# 若 brew 在自动化沙箱下受限，可用等价开源安装：
# python3 -m pip install --user mitmproxy
mitmdump --listen-host 127.0.0.1 --listen-port 9090   # 首次运行生成 CA
security add-trusted-cert -r trustRoot \
  -k ~/Library/Keychains/login.keychain-db ~/.mitmproxy/mitmproxy-ca-cert.pem
```

CA 装到用户 login keychain 即可，无需 sudo；用完可 `security delete-certificate -c mitmproxy ~/Library/Keychains/login.keychain-db` 移除。

## 一键执行

```bash
bash ~/.workbuddy/skills/wechat-channels-video-extract/scripts/extract.sh "/path/to/output.mp4" 45 9090
```

脚本会自动：停 Shadowrocket → 起 mitmdump + `mitm_addon.py` → 设置系统代理 → 被动等待 45 秒 → 下载并用 `decrypt.py` 解密拼接 → 恢复代理/VPN/关闭 mitmdump。

**等待期间让用户自己在微信中打开/播放这条视频号视频**（不要通过 computer-use 操作微信）。

## 手动分步（需要精细控制时）

1. 记录并临时停止 Shadowrocket：`scutil --nc stop <UUID>`（UUID 来自 `scutil --nc list`）。
2. 启动抓包并记录完整 URL：
   ```bash
   FINDER_URLS_FILE=/tmp/finder_urls.jsonl mitmdump -p 9090 -s <skill>/scripts/mitm_addon.py
   ```
3. 将 Wi-Fi 等服务的 HTTP/HTTPS 代理设为 `127.0.0.1:9090`。
4. 从 `/tmp/finder_urls.jsonl` 取最新的 `url`，`curl -sS -L -o enc.mp4 "$url"`。
5. 解密：
   ```bash
   python3 <skill>/scripts/decrypt.py -i enc.mp4 -o out.mp4 --url "$url"
   ```
6. 用 `ffprobe` 验证时长/编码，并 `ffmpeg` 抽帧确认画面与目标视频一致。
7. 恢复：关闭系统代理、`kill` mitmdump、`scutil --nc start <UUID>`。

## 关键路径

- IndexedDB seed 索引：`~/Library/Containers/com.tencent.xinWeChat/Data/Documents/app_data/radium/web/profiles/*/IndexedDB/weixin_xworker_0.indexeddb.leveldb/*`
- 预下载缓存块：`~/Library/Containers/com.tencent.xinWeChat/Data/Documents/app_data/radium/users/*/xworker/liteapp/local/assets/tmp/wxalite*/finder/finder_videoCache_*`
- 解密 WASM：`lib/wasm_video_decode.wasm` + `lib/wasm_video_decode.js`（微信官方模块 v1.2.46）

## 合规与隐私

仅用于个人留存已获授权/公开的视频；用完建议从系统钥匙串移除 mitmproxy 测试 CA 证书；尊重创作者版权与平台服务条款。
