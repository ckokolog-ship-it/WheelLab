#!/bin/bash
# deploy.sh -- on the server of k3s (k3s1), as root (sudo): WheelLab in the cluster (wheellab.yaml), its image
# localhost/wheellab/wheellab:<tag> (k3s/ship.sh took it to every node). No database, no passwords. k3s/README.md.
#
#   sudo ./deploy.sh <tag>                   apply, and wait for the rollout
#   sudo ./deploy.sh --status                the pod (on which node), the service
#   sudo ./deploy.sh --undo                  back to the version before
#   sudo ./deploy.sh --delete                WheelLab out of the cluster (the namespace)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
K="/usr/local/bin/k3s kubectl"
[ -x /usr/local/bin/k3s ] || K=kubectl
N=wheellab
die() { echo "== $*" >&2; exit 1; }
status() {
  $K -n $N get pods -o wide
  $K -n $N get svc wheellab
  # the address of this node (on appdr 192.168.182.211, not the lab)
  IP=$(hostname -I 2>/dev/null | awk '{print $1}')
  echo "== WheelLab: http://${IP:-<this node>}:8200/ (or any node of this cluster)"
}
case ${1:-} in
  --status) status; exit 0 ;;
  --undo) $K -n $N rollout undo deploy/wheellab; $K -n $N rollout status deploy/wheellab --timeout=300s; status; exit 0 ;;
  --delete)
    read -rp "Το WheelLab έξω από το cluster (namespace $N); (ναι/όχι) " ok
    [ "$ok" = ναι ] || [ "$ok" = nai ] || exit 1
    $K delete namespace $N; exit 0 ;;
  ''|-h|--help) sed -n '2,9p' "$0"; exit 0 ;;
esac
TAG=$1
[[ $TAG =~ ^[0-9a-f]{4,40}$ ]] || die "the tag: the commit that ship.sh wrote (e.g. 1a2b3c4)"
[ "$(id -u)" = 0 ] || [ -r /etc/rancher/k3s/k3s.yaml ] || die "as root: sudo $0 $*"
sed -e "s#@TAG@#$TAG#g" "$HERE/wheellab.yaml" | $K apply -f -
$K -n $N rollout status deploy/wheellab --timeout=300s
status
