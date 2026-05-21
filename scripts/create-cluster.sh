#!/bin/bash

VM1_IP=$1
VM2_IP=$2
VM3_IP=$3

echo "VM1 IP: $VM1_IP"
echo "VM2 IP: $VM2_IP"
echo "VM3 IP: $VM3_IP"

# Порядок нод гарантирует нужное распределение ролей:
# первые три ноды (порт 6379) становятся мастерами,
# следующие три (порт 6380) — репликами.
# Реплика на vm-2 будет для мастера на vm-3,
# реплика на vm-3 — для мастера на vm-1,
# реплика на vm-1 — для мастера на vm-2.
NODES_LIST="$VM1_IP:6379 $VM2_IP:6379 $VM3_IP:6379 $VM2_IP:6380 $VM3_IP:6380 $VM1_IP:6380"

echo "Creating cluster using nodes: $NODES_LIST"

# Создание кластера
echo "yes" | redis-cli --cluster create $NODES_LIST --cluster-replicas 1

if [ $? -eq 0 ]; then
    echo "========================================="
    echo "Redis Cluster created successfully!"
    echo "========================================="
    
    echo "Cluster nodes:"
    redis-cli -c -h 127.0.0.1 -p 6379 CLUSTER NODES
else
    echo "ERROR: Failed to create Redis Cluster"
    exit 1
fi