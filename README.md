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

## 合规说明

各 Skill 仅用于个人合法授权场景；涉及抓包/隐私工具时请遵循对应平台服务条款，用完及时清理临时证书与代理设置。
