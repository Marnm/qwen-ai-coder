#!/bin/bash

# Kafka集群停止脚本

set -e

KAFKA_HOME=/opt/kafka

echo "=========================================="
echo "Kafka Cluster Shutdown Script"
echo "=========================================="

# 停止Kafka Broker
echo "[$(date)] Stopping Kafka Broker..."
${KAFKA_HOME}/bin/kafka-server-stop.sh
sleep 10

# 停止Zookeeper
echo "[$(date)] Stopping Zookeeper..."
${KAFKA_HOME}/bin/zookeeper-server-stop.sh
sleep 5

# 检查进程是否已停止
if jps | grep -qE "(QuorumPeerMain|Kafka)"; then
    echo "Warning: Some processes may still be running"
    jps | grep -E "(QuorumPeerMain|Kafka)"
else
    echo "All Kafka and Zookeeper processes stopped successfully"
fi

echo "=========================================="
echo "Shutdown Complete!"
echo "=========================================="
