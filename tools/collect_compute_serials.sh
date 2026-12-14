#!/bin/sh
# Collects the compute controller serial of each StorageGRID node into the CSV read by
# sgridmon (COMPUTE_SERIALS_FILE, default data/compute_serials.csv).
#
# The Grid Management API does not expose this serial, but every appliance has it in
# /sys/class/dmi/id. Run this script from a host that can ssh to the nodes (typically
# the primary Admin Node, as admin with the grid's ssh key). It only reads files.
#
# Usage:  ./collect_compute_serials.sh nodes.txt > compute_serials.csv
#   nodes.txt: one node hostname or IP per line, e.g.
#     dc1-adm1.grid.example.com
#     dc1-sn1.grid.example.com
# Set SSH_USER (default: admin) and SSH_OPTS as needed. Reading product_serial usually
# needs root, so the remote command runs with sudo -n when not root.
set -eu
NODES_FILE="${1:?usage: $0 nodes.txt}"
SSH_USER="${SSH_USER:-admin}"
SSH_OPTS="${SSH_OPTS:--o BatchMode=yes -o ConnectTimeout=10}"

echo "node,product_name,product_serial,board_serial,chassis_serial,status"
grep -v '^[[:space:]]*\(#\|$\)' "$NODES_FILE" | while read -r host; do
  node="${host%%.*}"
  # shellcheck disable=SC2086
  out=$(ssh $SSH_OPTS -n "$SSH_USER@$host" '
    S=""; [ "$(id -u)" -eq 0 ] || S="sudo -n"
    d=/sys/class/dmi/id
    printf "%s,%s,%s,%s" "$(cat $d/product_name)" "$($S cat $d/product_serial)" \
      "$($S cat $d/board_serial)" "$($S cat $d/chassis_serial)"' 2>/dev/null) \
    && echo "$node,$out,ok" || echo "$node,,,,,error"
done
