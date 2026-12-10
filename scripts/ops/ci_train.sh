#!/usr/bin/env bash
# ci_train.sh —— unitree_rl_mjlab 的 GPU 训练流水线入口(2026-12-10)
#
# 在共享流水线(unitree/rd/base-environment/pipeline@gpu)的 train Job 容器里执行：
# 业务仓库已 checkout 到 $CI_PROJECT_DIR，镜像为 unitree-mjlab:train-cuda12.6-py311
# (Python 3.11 / torch cu126 / mjlab 1.6 / mujoco-warp / rsl-rl，venv 已在 PATH)。
#
# 参数全部走环境变量，可在 GitLab Run pipeline 页面加变量，或用
# tools/submit.py --command 覆盖：
#
#   TASK         必填，任务注册名，如 Unitree-G1-Tracking-No-State-Estimation
#                (兼容页面变量名 TRAIN_TASK)
#   NUM_ENVS     每 rank 并行环境数，默认 4096；总环境数 = NUM_ENVS × GPU 数
#   MAX_IT       默认 30000
#   SEED         默认 42
#   RUN_NAME     默认 ci-p<流水线ID>-j<JobID>
#   MOTION_FILE  可选，动作文件(.npz)或原始 .csv；Tracking 任务不填时自动用
#                仓库自带 dance1_subject2.csv 生成 npz
#   RESUME       默认 false；true 时续训（配合 LOAD_RUN / CHECKPOINT）
#   LOAD_RUN     可选，续训来源 run 目录名（默认 .* 取最新）
#   CHECKPOINT   可选，续训 checkpoint 文件名（默认 model_.*.pt 取最新）
#   RESTORE_FROM 可选，续训前把共享盘上的历史产物目录(即上次 Job 的 data/)同步回
#                logs/rsl_rl/，例如 /data/training/branch/main/pipeline-1/job-2/data
#
# 产物写入 logs/rsl_rl/（即 .gitlab-ci.yml 的 data-dir），
# 由流水线每 10 秒增量同步到项目共享盘 /data/training/branch/<分支>/pipeline-<ID>/job-<ID>/data/。
set -euo pipefail

TASK=${TASK:-${TRAIN_TASK:-}}
if [ -z "$TASK" ]; then
  echo "!! 未设置 TASK。示例：" >&2
  echo "   页面：Run pipeline -> 变量 TRAIN_TASK=Unitree-G1-Tracking-No-State-Estimation" >&2
  echo "   命令行：scripts/ops/submit_gpu_train.sh Unitree-G1-Tracking-No-State-Estimation 1 30000 4096 42" >&2
  exit 2
fi

NUM_ENVS=${NUM_ENVS:-4096}
MAX_IT=${MAX_IT:-30000}
SEED=${SEED:-42}
RUN_NAME=${RUN_NAME:-ci-p${CI_PIPELINE_ID:-0}-j${CI_JOB_ID:-0}}
GPU=${GPU:-1}
RESUME=${RESUME:-false}
LOAD_RUN=${LOAD_RUN:-}
CHECKPOINT=${CHECKPOINT:-}
RESTORE_FROM=${RESTORE_FROM:-}
MOTION_FILE=${MOTION_FILE:-}

mkdir -p logs/rsl_rl

# ---- 运行环境预检 ----
# 镜像 venv 已在 PATH；这里确认关键依赖可导入并打印版本，版本漂移时先看清楚。
echo "== $(date -u) task=$TASK gpu=$GPU num_envs=$NUM_ENVS max_it=$MAX_IT run=$RUN_NAME"
python3 - <<'PY' || { echo "!! 训练依赖导入失败，见上方错误" >&2; exit 4; }
import importlib.metadata as md
import sys

for pkg, module in (
    ("mjlab", "mjlab"),
    ("mujoco", "mujoco"),
    ("mujoco-warp", "mujoco_warp"),
    ("warp-lang", "warp"),
    ("rsl-rl-lib", "rsl_rl"),
    ("torch", "torch"),
):
    try:
        __import__(module)
    except Exception as error:  # noqa: BLE001
        print(f"!! import {module} failed: {error}", file=sys.stderr)
        sys.exit(1)
    try:
        version = md.version(pkg)
    except Exception:  # noqa: BLE001
        version = "unknown"
    print(f"   {pkg} {version}")

import torch  # noqa: E402

print(f"   cuda available={torch.cuda.is_available()} devices={torch.cuda.device_count()}")
if not torch.cuda.is_available():
    print("!! 未检测到可用 GPU", file=sys.stderr)
    sys.exit(1)
PY

nvidia-smi -L 2>/dev/null || true

# ---- 源码导入 ----
# 镜像只提供 Python 依赖，不含仓库源码；脚本在仓库根目录运行，把根目录前置到
# PYTHONPATH，train.py 里的 `import src.tasks` 才能解析。
export PYTHONPATH="$PWD${PYTHONPATH:+:$PYTHONPATH}"

# 单卡/多卡都由 train.py 自己处理：--gpu-ids all 时多卡经 torchrunx 拉起。
export MUJOCO_GL=${MUJOCO_GL:-disable}   # 训练不渲染，避免无 GPU 显示环境时的 GL 初始化

# ---- 续训：从共享盘恢复历史 run ----
if [ -n "$RESTORE_FROM" ]; then
  if [ ! -d "$RESTORE_FROM" ]; then
    echo "!! RESTORE_FROM 不存在：$RESTORE_FROM" >&2
    exit 3
  fi
  echo "== 恢复历史产物 $RESTORE_FROM -> logs/rsl_rl"
  rsync -a "$RESTORE_FROM"/ logs/rsl_rl/
fi

# ---- 动作文件 ----
# 仓库 .gitignore 忽略 *.npz；Tracking 任务不填 MOTION_FILE 时用仓库自带的
# dance1_subject2.csv 现场生成，保证页面直接 Run pipeline 也能跑通。
ROBOT=g1
case "$TASK" in
  *23DOF*|*23dof*) ROBOT=g1_23dof ;;
esac
MOTION_DIR="src/assets/motions/$ROBOT"

case "$MOTION_FILE" in
  "")
    case "$TASK" in
      *Tracking*)
        MOTION_FILE="$MOTION_DIR/dance1_subject2.npz"
        if [ ! -f "$MOTION_FILE" ]; then
          echo "== 未指定 MOTION_FILE，用仓库自带 CSV 生成 $MOTION_FILE"
          python3 scripts/csv_to_npz.py \
            --robot "$ROBOT" \
            --input-file "$MOTION_DIR/dance1_subject2.csv" \
            --output-name "dance1_subject2.npz" \
            --input-fps 30 \
            --output-fps 50
        fi
        ;;
    esac
    ;;
  *.csv)
    CSV_FILE="$MOTION_FILE"
    MOTION_FILE="$MOTION_DIR/$(basename "$CSV_FILE" .csv).npz"
    echo "== 转换动作 CSV：$CSV_FILE -> $MOTION_FILE"
    python3 scripts/csv_to_npz.py \
      --robot "$ROBOT" \
      --input-file "$CSV_FILE" \
      --output-name "$(basename "$MOTION_FILE")" \
      --input-fps 30 \
      --output-fps 50
    ;;
esac

# ---- 组装训练参数 ----
# tyro CLI 同时接受连字符与下划线写法；--env.scene.num-envs 是每个 rank 的环境数。
args=(
  --gpu-ids all
  --env.scene.num-envs "$NUM_ENVS"
  --agent.max-iterations "$MAX_IT"
  --agent.seed "$SEED"
  --agent.run-name "$RUN_NAME"
)
if [ -n "$MOTION_FILE" ]; then
  args+=("--motion_file=$MOTION_FILE")
fi
if [ "$RESUME" = "true" ]; then
  args+=(--agent.resume)
  if [ -n "$LOAD_RUN" ]; then args+=(--agent.load-run "$LOAD_RUN"); fi
  if [ -n "$CHECKPOINT" ]; then args+=(--agent.load-checkpoint "$CHECKPOINT"); fi
fi

echo "== python3 scripts/train.py $TASK ${args[*]}"
exec python3 -u scripts/train.py "$TASK" "${args[@]}"
