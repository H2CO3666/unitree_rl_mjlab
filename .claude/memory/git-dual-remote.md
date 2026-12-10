---
name: git-dual-remote
description: Repo pushes to GitHub origin and internal GitLab robot_mde_alj; git 2.25.1 multi-pushurl quirk
metadata:
  node_type: memory
  type: project
  originSessionId: b30c185b-6cb9-40be-a3cb-5d9bf8970ea3
  modified: 2026-12-10T11:39:15.325Z
---

`unitree_rl_mjlab` 本地仓库（2026-12-10 配置）：

- `origin` fetch 走 GitHub `H2CO3666/unitree_rl_mjlab`；push 同时走 GitHub 和内部 GitLab `unitree/rd/os/robot_mde_alj`（另有 `gitlab` 远端指向后者）。`git push` / `git push origin <branch>` 双推；`git push gitlab <branch>` 只推 GitLab。
- 本机 git 2.25.1 多 pushurl 有 bug：第二个 scp 风格地址（`git@host:path`）会被当成本地路径执行 `git receive-pack`。新增 pushurl 必须用 `ssh://git@git.unitree.com/...` 形式。
- `.gitlab-ci.yml`（GPU 训练接入）已提交到 main 并双推；用户已知晓并接受内网地址出现在公开 GitHub 仓库。
