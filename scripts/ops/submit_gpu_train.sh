#!/usr/bin/env bash
# submit_gpu_train.sh —— 直接调 GitLab 流水线 API 起一次 unitree_rl_mjlab 训练(2026-12-10)
#
# 不点页面、不改 CI：复用共享仓库的 tools/submit.py 提交 pipeline。
# 前提：本机已装 glab 并登录 git.unitree.com；submit.py 已就绪。
#
# 用法:
#   bash scripts/ops/submit_gpu_train.sh <TASK> [GPU] [MAX_IT] [NUM_ENVS] [SEED]
#
# 例:
#   bash scripts/ops/submit_gpu_train.sh Unitree-G1-Tracking-No-State-Estimation 1 30000 4096 42
#
# 环境变量:
#   MOTION_FILE   可选，动作 .npz/.csv；Tracking 任务不填时 CI 内自动生成 dance1 npz
#   RESUME / LOAD_RUN / CHECKPOINT / RESTORE_FROM
#                 续训参数，含义见 scripts/ops/ci_train.sh 头部注释
#   PROJECT_ID    默认 1215(unitree/rd/os/robot_mde_alj)
#   REF           默认 supermimic（本项目日常训练分支）
#   IMAGE         默认 dockerhub.unitree.com/ota-ci/unitree-mjlab:train-cuda12.6-py311
#   CI_TOOL       默认 ~/.local/share/gpu-training-pipeline/tools/submit.py
#   RECORD        默认 /tmp/gpu-run-<时间戳>.json
#
# 产物: 共享盘 /data/training/branch/<ref>/pipeline-<ID>/job-<ID>/data/
#       （容器内就是 logs/rsl_rl/）
set -euo pipefail

TASK=${1:?用法: submit_gpu_train.sh <TASK> [GPU] [MAX_IT] [NUM_ENVS] [SEED]}
GPU=${2:-1}
MAX_IT=${3:-30000}
NUM_ENVS=${4:-4096}
SEED=${5:-42}

PROJECT_ID=${PROJECT_ID:-1215}
REF=${REF:-supermimic}
IMAGE=${IMAGE:-dockerhub.unitree.com/ota-ci/unitree-mjlab:train-cuda12.6-py311}
CI_TOOL=${CI_TOOL:-$HOME/.local/share/gpu-training-pipeline/tools/submit.py}
RECORD=${RECORD:-/tmp/gpu-run-$(date +%Y%m%d-%H%M%S).json}

[ -f "$CI_TOOL" ] || { echo "!! 找不到 $CI_TOOL（需共享仓库 tools/submit.py）" >&2; exit 2; }
command -v glab >/dev/null 2>&1 || { echo "!! 未安装 glab（需要 glab auth login --hostname git.unitree.com）" >&2; exit 2; }

# 在训练容器内由 ci_train.sh 展开；这里只传环境变量前缀，避免命令过长。
# 可选变量仅在有值时拼接，避免空串覆盖脚本默认值。
CMD="TASK=$TASK GPU=$GPU NUM_ENVS=$NUM_ENVS MAX_IT=$MAX_IT SEED=$SEED"
for name in MOTION_FILE RESUME LOAD_RUN CHECKPOINT RESTORE_FROM; do
  value=${!name:-}
  if [ -n "$value" ]; then
    CMD+=" $name=$value"
  fi
done
CMD+=" bash scripts/ops/ci_train.sh"

echo "== submit task=$TASK gpu=$GPU project=$PROJECT_ID ref=$REF"
echo "== command: $CMD"
python3 "$CI_TOOL" --host git.unitree.com --project "$PROJECT_ID" \
  start --ref "$REF" --gpu "$GPU" --gpu-type rtx4090 --image "$IMAGE" \
  --record "$RECORD" --command "$CMD"

echo "== record: $RECORD"
echo "== 状态: python3 $CI_TOOL --host git.unitree.com --project $PROJECT_ID status --run $RECORD"
echo "== 取消: python3 $CI_TOOL --host git.unitree.com --project $PROJECT_ID stop --run $RECORD"
