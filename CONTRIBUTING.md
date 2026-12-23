# 新增 / 更新 Skill 规范

## 1. 在本机 WorkBuddy 中开发并验证

Skill 安装在 `~/.workbuddy/skills/<skill-name>/`，至少包含 `SKILL.md`：

```markdown
---
name: skill-name
description: 一句话说明适用场景与触发条件（WorkBuddy 靠它决定是否调用）
---

# 标题

## 核心事实 / 避坑结论
## 前置条件
## 执行步骤
## 关键路径
## 合规与隐私
```

## 2. 同步到本仓库

```bash
cd <repo>
./scripts/sync_from_workbuddy.sh <skill-name>
git add . && git commit -m "feat(skills): add <skill-name>" && git push
```

脚本会复制整个 Skill 目录并自动更新 `README.md` 的索引表。

## 3. 提交前检查

- 不包含账号密码、token、Cookie、私钥、CA 证书、抓包会话文件
- 不包含个人真实路径（使用 `~`、`$HOME` 或相对路径）
- 脚本有明确的可恢复逻辑（代理、系统设置、临时进程等用 `trap` 还原）
- 在 `SKILL.md` 里写明「核心事实 / 避坑结论」，避免下次重复试错
- 大体积二进制依赖放 `lib/` 并在 README 说明来源与许可证

## 4. 命名规范

- 目录与 `SKILL.md` 的 `name` 一致，全小写、连字符分隔
- 目录自包含，不跨 Skill 引用脚本
