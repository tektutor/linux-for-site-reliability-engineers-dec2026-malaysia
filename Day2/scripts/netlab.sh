#!/usr/bin/env bash
# netlab.sh up|down : private test network 10.10.0.1 <-> 10.10.0.2 (namespace backend)
set -e
if [ "$1" = down ]; then
  ip netns pids backend 2>/dev/null | xargs -r kill
  ip link del veth-app 2>/dev/null || true
  ip netns del backend 2>/dev/null || true
  exit 0
fi
ip netns add backend
ip link add veth-app type veth peer name veth-be
ip link set veth-be netns backend
ip addr add 10.10.0.1/24 dev veth-app
ip link set veth-app up
ip netns exec backend ip addr add 10.10.0.2/24 dev veth-be
ip netns exec backend ip link set veth-be up
ip netns exec backend ip link set lo up
mkdir -p /tmp/www; head -c 20000 /dev/urandom > /tmp/www/item.bin
ip netns exec backend nohup python3 -m http.server 9090 --bind 10.10.0.2 --directory /tmp/www >/dev/null 2>&1 &
ip netns exec backend nohup iperf3 -s -B 10.10.0.2 >/dev/null 2>&1 &
sleep 1
echo "backend ready on 10.10.0.2 (http 9090, iperf3 5201)"
