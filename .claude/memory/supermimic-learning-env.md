---
name: supermimic-learning-env
description: "Working SuperMimic H2X environment on GPU 30514, including the CUDA 12 driver workaround"
metadata:
  node_type: memory
  type: project
  originSessionId: 39970e58-c43f-4647-acfd-e2f44b18606c
  modified: 2026-12-07T13:42:16.203Z
---

SuperMimic 学习环境（2026-12-07 在 30514 配好）：

- worktree：`/root/epfs/unitree_rl_mjlab_supermimic`，分支 `supermimic`；本地 sshfs 路径 `/home/unitree/Software/GPUTrainDateVolume/unitree_rl_mjlab_supermimic`。worktree 的 `.git` 已改成相对 gitdir，本地和服务器都能正常 `git status`。
- venv：`/root/venvs/supermimic`（Python 3.13），`torch 2.11.0+cu128`、`warp-lang 1.17.0`、`mjlab 1.6.0`。30514 驱动 550.90.12（CUDA 12.4）下 CUDA 可用。
- `supermimic_H2X/env.local.sh` 设置 `PY=/root/venvs/supermimic/bin/python`、`UV_PROJECT_ENVIRONMENT`、`UV_CACHE_DIR`，并把 torchinductor/triton 缓存放到 `/root/epfs/.cache`。进入项目后 `source ../env.sh` 即可。
- **不要在 30514 上直接 `uv sync`**：仓库锁文件是 torch 2.15 + CUDA 13 + warp 1.19，需要驱动 ≥580；直接同步会把环境换坏。重建方法见 `doc/supermimic_study_plan.md` 的 30514 说明。
- 已验证：`pytest -q tests` 214 passed；`evaluate.py` 单片段 `walk1_subject1` 成功，normalized_return 0.891；30 迭代训练 smoke 完成并保存 checkpoint（`TORCH_COMPILE_DISABLE=1`，见 `/root/epfs/.sm_train_smoke_eager.log`）。首次 `torch.compile` 较慢，快速实验可先禁用编译。
- 根盘 50 GB 很紧（约 2 GB 可用）；日志、缓存、checkpoint 尽量放 `/root/epfs`。TensorBoard 用 `$PY -m tensorboard.main`（venv 已装）。

相关：[[gpu-servers]]、[[motion-control-focus]]
