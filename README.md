# WorkBuddy Skills 合集

个人在 WorkBuddy 中创建、打磨的 Skill 汇总仓库。每个 Skill 自包含、可直接复制回 `~/.workbuddy/skills/<name>/` 使用。

## 目录约定

```text
.
├── README.md                      # 总索引（由 scripts/sync_from_workbuddy.sh 自动维护）
├── CONTRIBUTING.md                # 新增 / 更新 Skill 的规范
├── LICENSE                        # MIT
├── scripts/
│   └── sync_from_workbuddy.sh     # 从本机 ~/.workbuddy/skills 同步并刷新索引
├── templates/skill-template/      # 新 Skill 骨架
└── skills/
    └── <skill-name>/
        ├── SKILL.md               # WorkBuddy 规范：frontmatter name + description
        ├── scripts/               # 可执行脚本（可选）
        ├── lib/                   # 随 Skill 分发的依赖（可选）
        └── references/            # 参考文档（可选）
```

**设计原则**：`skills/<name>/` 与本机 `~/.workbuddy/skills/<name>/` 保持 1:1 目录结构，复制回去零适配；每个 Skill 自带全部脚本与依赖，不依赖本仓库其他目录。

## Skill 索引

| Skill | 说明 | 平台 | 安装 |
|---|---|---|---|
| [wechat-channels-video-extract](skills/wechat-channels-video-extract/SKILL.md) | 从 macOS 本机提取微信视频号（Channels）原视频为可播放 mp4。适用于用户给出 weixin.qq.com/sph/... 视频号分享链接并要求下载/提取视频的场景；使用开源 mitmproxy 被动抓包 + 微信官方 WASM 解密，不操作微信 GUI、不录屏、不用手机。 | macOS | `cp -R skills/wechat-channels-video-extract ~/.workbuddy/skills/` |

<!-- INDEX_END：同步脚本会替换此标记以上的表格内容 -->

## 快速开始

```bash
# 安装单个 Skill
cp -R skills/<skill-name> ~/.workbuddy/skills/

# 从本机同步一个刚做好的 Skill 到本仓库并刷新索引
./scripts/sync_from_workbuddy.sh <skill-name>

# 从模板创建新的 Skill
cp -R templates/skill-template ~/.workbuddy/skills/<new-skill-name>
```

## 视频号提取 Skill 使用要点

`wechat-channels-video-extract` 依赖一个**必要前提**：必须在**这台 Mac 的微信客户端**里实际打开并播放一次目标视频（手机微信或 WorkBuddy 预览面板不走本机代理）。播放后本机 IndexedDB 会写入该视频的 `seed` 与 `encfilekey`，脚本才能解密。

```bash
cp -R skills/wechat-channels-video-extract ~/.workbuddy/skills/
bash ~/.workbuddy/skills/wechat-channels-video-extract/scripts/extract.sh \
  ~/Desktop/video.mp4 90 9090 [目标 encfilekey 前缀]
```

- 脚本自动临时停 Shadowrocket VPN、设置系统代理、被动抓包、解密并恢复环境；不用 computer-use 操作微信，不录屏、不用手机。
- **先起抓包脚本，再首次播放**：已缓存视频重播可能不再发 CDN 请求。
- 未传第 4 参数时自动优先选取「本机已有 seed」的请求；若微信自动连播串视频，可从播放后 IndexedDB 最新记录取目标 `encfilekey` 前 40 字符作为第 4 参数精确等待（详见该 Skill 的 `SKILL.md`）。

**已实测通过的案例**

| 视频 | 时长 / 大小 | 解密路径 |
|---|---|---|
| 淘宝闪购 × 李诞 年终回馈季 | 86.06s / 6.29 MB | 本地缓存块解密头 + 下载流明文拼接 |
| Seulsshine × 维斯塔潘乐高 | 14.38s / 1.38 MB | 直接解密下载流 |

**离线自测**（验证 WASM 密钥流与 XOR 链路，不依赖微信/抓包）：

```bash
bash skills/wechat-channels-video-extract/scripts/selftest.sh
```

**排障速查**

| 现象 | 原因与处理 |
|---|---|
| 等待超时无 `20302` 请求 | 不是在 Mac 微信客户端播放；或视频已缓存、重播不发请求；或 VPN 隧道未停 |
| 抓到别的视频 | 自动连播串流，传目标 `encfilekey` 前缀作为第 4 参数 |
| `No matching seed found` | 未在本机微信首次播放该视频，IndexedDB 无 seed；先播放再抓 |
| 解密后无 `ftyp` | seed 与加密流不配对，确认 URL 与 seed 来自同一次播放 |

## 合规说明

各 Skill 仅用于个人合法授权场景；涉及抓包/隐私工具时请遵循对应平台服务条款，用完及时清理临时证书与代理设置。
