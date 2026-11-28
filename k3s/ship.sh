#!/bin/bash
# ship.sh -- on forms1, as root (sudo, from the user who has the ssh key of the nodes, e.g. chris): the image of
# WheelLab (the Dockerfile: Node and Maven inside Docker) built, taken to the containerd of every node of k3s (no
# registry: ssh, k3s ctr images import), and the files of k3s/ to the first node; then the command to run there.
# k3s/README.md.
#
#   sudo ./k3s/ship.sh                       the nodes 192.168.178.211 .212 .213
#   sudo ./k3s/ship.sh --no-build 192.168.178.211
#
# The tag: the commit (git rev-parse --short HEAD): every version its own, a rollout to it and back.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
BUILD=1
NODES=()
for a in "$@"; do
  case $a in
    --no-build) BUILD= ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) NODES+=("$a") ;;
  esac
done
[ ${#NODES[@]} -gt 0 ] || NODES=(192.168.178.211 192.168.178.212 192.168.178.213)
die() { echo "== $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die "as root: sudo $0 $*"
U=${SUDO_USER:-root}
OWNER=$(stat -c %U "$ROOT")
TAG=$(runuser -u "$OWNER" -- git -C "$ROOT" rev-parse --short HEAD)
IMAGE=localhost/wheellab/wheellab:$TAG
command -v docker >/dev/null || die "no Docker on this machine"
ssh_n() { runuser -u "$U" -- ssh -o BatchMode=yes -o ConnectTimeout=10 "$@"; }

if [ -n "$BUILD" ]; then
  echo "== the image $IMAGE (the first time npm and Maven download: some minutes)"
  docker build -q -t "$IMAGE" "$ROOT" >/dev/null
fi
docker image inspect "$IMAGE" >/dev/null 2>&1 || die "no image $IMAGE (without --no-build)"
TAR=$(mktemp /tmp/wheellab-XXXXXX.tar)
trap 'rm -f "$TAR"' EXIT
docker save -o "$TAR" "$IMAGE"
for n in "${NODES[@]}"; do
  echo "== to $n"
  ssh_n "$n" 'sudo -n /usr/local/bin/k3s ctr images import -' < "$TAR" >/dev/null
done

N1=${NODES[0]}
echo "== k3s/ to $N1:wheellab-k3s/"
ssh_n "$N1" 'mkdir -p wheellab-k3s'
for f in wheellab.yaml deploy.sh; do ssh_n "$N1" "cat > wheellab-k3s/$f" < "$HERE/$f"; done
ssh_n "$N1" 'chmod +x wheellab-k3s/deploy.sh'
echo "== now on $N1:  sudo ~/wheellab-k3s/deploy.sh $TAG"
