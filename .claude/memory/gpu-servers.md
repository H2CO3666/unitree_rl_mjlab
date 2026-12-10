---
name: gpu-servers
description: "GPU server SSH endpoints, GPU layout, repo paths, sshfs mount, and interpreters"
metadata:
  node_type: memory
  type: reference
  originSessionId: 39970e58-c43f-4647-acfd-e2f44b18606c
  modified: 2026-12-07T13:39:35.678Z
---

GPU 资源（2026-12-07 实测）：

- 主训练机：`ssh root@10.0.8.114 -p 30514`，2×RTX 4090（每卡 49140 MiB），免密可用，主机名 `nb-g0e3mqbxqvpc-0`。
- 备用机：`ssh root@10.0.8.114 -p 31802`，1×RTX 4090（49140 MiB），免密可用。
- 第二台：`ssh root@10.0.8.114 -p 30715`，1×RTX 4090 D 24GB，当前 publickey denied；口令位置见 `~/.claude/secrets/unitree_gpu.txt`，不要把口令写入记忆或文档。
- 本地 `/home/unitree/Software/GPUTrainDateVolume` 是 sshfs 挂载的 `root@10.0.8.114:/root/epfs`（端口 30514）；本地改文件等于改服务器，`logs/` 与 checkpoint 实时可见。
- 常用解释器：`/root/miniconda3/envs/isaaclab/bin/python`（Python 3.10.22）。SuperMimic 训练使用独立 uv 环境（Python 3.13），见 [[supermimic-learning-env]]。
- 仓库：`/root/epfs/unitree_rl_mjlab`（git 仓库，当前 main；`origin/supermimic` 分支含 SuperMimic/H2X 训练与部署）。另有 `/root/epfs/unitree_rl_lab`，不要混用。
- 主训练机：128 核 / 503 GB RAM；根盘 50 GB（约 2 GB 可用），`/root/epfs` 146 TB（约 8.2 TB 可用）。uv 缓存应放到 `/root/epfs`，避免撑爆根盘。
- 30514 驱动 550.90.12（CUDA 12.4）；SuperMimic 环境用 `/root/venvs/supermimic`（torch 2.11+cu128 / warp 1.17）绕过 CUDA 13 限制，详见 [[supermimic-learning-env]]。
- 30514 的 6006 端口已有别人的 TensorBoard 服务；看 SuperMimic 曲线用 6007。
- 30715 免密待修；未得到用户明确要求前不要改它的 `authorized_keys`。
