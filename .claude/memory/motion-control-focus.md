---
name: motion-control-focus
description: "User's focus is BeyondMimic + SuperMimic for motion control; intentionally not learning AMP"
metadata:
  node_type: memory
  type: user
  originSessionId: 39970e58-c43f-4647-acfd-e2f44b18606c
  modified: 2026-12-07T13:11:20.475Z
---

用户的目标是运控算法开发，主攻 BeyondMimic 与 SuperMimic（参考动作跟踪 / 全身运控），明确表示不学 AMP。

**Why:** 这套组合覆盖参考动作驱动的全身跟踪、世界模型、Sim2Real 与部署；AMP 只是另一条对抗式模仿路线，不是运控的必修底座。

**How to apply:** 讨论能力评估或学习路线时，重点围绕 tracking、world model、sim2real、部署与经典控制栈（MPC/WBC、状态估计、接触/地形、实时系统），不要把“不学 AMP”当成硬缺口；必要时说明 AMP 的适用边界，而不是劝其改学 AMP。相关：[[gpu-servers]]、[[supermimic-learning-env]]。
