# Kafka集群健康检查脚本

#!/bin/bash

KAFKA_HOME=/opt/kafka
BOOTSTRAP_SERVER="kafka-node1:9093"

echo "=========================================="
echo "Kafka Cluster Health Check"
echo "=========================================="
echo ""

# 检查Zookeeper
echo "1. Checking Zookeeper..."
if echo "ruok" | nc -w 5 kafka-node1 2181 | grep -q "imok"; then
    echo "   ✓ Zookeeper is healthy"
else
    echo "   ✗ Zookeeper health check failed"
fi
echo ""

# 检查Kafka Broker进程
echo "2. Checking Kafka Broker Processes..."
for node in kafka-node1 kafka-node2 kafka-node3; do
    if ssh $node "jps | grep -q Kafka" 2>/dev/null; then
        echo "   ✓ $node: Kafka running"
    else
        echo "   ✗ $node: Kafka not running"
    fi
done
echo ""

# 检查端口监听
echo "3. Checking Port 9093..."
for node in kafka-node1 kafka-node2 kafka-node3; do
    if ssh $node "netstat -tlnp 2>/dev/null | grep -q ':9093' || ss -tlnp 2>/dev/null | grep -q ':9093'"; then
        echo "   ✓ $node: Port 9093 listening"
    else
        echo "   ✗ $node: Port 9093 not listening"
    fi
done
echo ""

# 检查集群元数据
echo "4. Checking Cluster Metadata..."
${KAFKA_HOME}/bin/kafka-broker-api-versions.sh --bootstrap-server ${BOOTSTRAP_SERVER} \
    --command-config ${KAFKA_HOME}/config/client-sasl.properties > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "   ✓ Cluster metadata accessible"
else
    echo "   ✗ Cannot access cluster metadata"
fi
echo ""

# 列出所有Topic
echo "5. Listing Topics..."
${KAFKA_HOME}/bin/kafka-topics.sh --bootstrap-server ${BOOTSTRAP_SERVER} \
    --command-config ${KAFKA_HOME}/config/client-sasl.properties \
    --list 2>/dev/null
echo ""

# 检查控制器状态
echo "6. Checking Controller Status..."
${KAFKA_HOME}/bin/kafka-metadata.sh --snapshot /var/lib/kafka/logs/__cluster_metadata-0/00000000000000000000.log \
    --command-config ${KAFKA_HOME}/config/client-sasl.properties 2>/dev/null || \
    echo "   (Controller status check requires KRaft mode or manual verification)"
echo ""

echo "=========================================="
echo "Health Check Complete!"
echo "=========================================="
