#!/bin/bash

# Kafka集群启动脚本
# 适用于3节点Zookeeper模式集群部署

set -e

KAFKA_HOME=/opt/kafka
CONFIG_DIR=${KAFKA_HOME}/config
LOG_DIR=${KAFKA_HOME}/logs

# 获取当前主机名
HOSTNAME=$(hostname)
NODE_ID=${HOSTNAME##*-}  # 从kafka-node1提取1

echo "=========================================="
echo "Kafka Cluster Startup Script"
echo "Node: ${HOSTNAME}"
echo "=========================================="

# 设置JAAS配置
export KAFKA_OPTS="-Djava.security.auth.login.config=${CONFIG_DIR}/kafka_server_jaas.conf"

# 创建必要的目录
mkdir -p /var/lib/zookeeper
mkdir -p /var/lib/kafka/logs
mkdir -p ${LOG_DIR}

# 检查Zookeeper myid文件
if [ ! -f /var/lib/zookeeper/myid ]; then
    echo "Error: Zookeeper myid file not found!"
    echo "Please create /var/lib/zookeeper/myid with node number (1, 2, or 3)"
    exit 1
fi

# 启动Zookeeper
echo "[$(date)] Starting Zookeeper..."
if [ -f "${CONFIG_DIR}/zookeeper.properties" ]; then
    ${KAFKA_HOME}/bin/zookeeper-server-start.sh -daemon ${CONFIG_DIR}/zookeeper.properties
    echo "Zookeeper started successfully"
else
    echo "Error: zookeeper.properties not found!"
    exit 1
fi

# 等待Zookeeper启动
echo "Waiting for Zookeeper to be ready..."
sleep 10

# 检查Zookeeper是否就绪
if echo "ruok" | nc -w 5 localhost 2181 | grep -q "imok"; then
    echo "Zookeeper is ready"
else
    echo "Warning: Zookeeper may not be fully ready yet"
fi

# 启动Kafka Broker
echo "[$(date)] Starting Kafka Broker..."
CONFIG_FILE="${CONFIG_DIR}/server-node${NODE_ID}.properties"

if [ -f "${CONFIG_FILE}" ]; then
    ${KAFKA_HOME}/bin/kafka-server-start.sh -daemon ${CONFIG_FILE}
    echo "Kafka Broker started successfully"
else
    echo "Error: Configuration file ${CONFIG_FILE} not found!"
    exit 1
fi

# 等待Kafka启动
echo "Waiting for Kafka Broker to be ready..."
sleep 15

# 检查Kafka进程
if jps | grep -q "Kafka"; then
    echo "Kafka Broker process is running"
else
    echo "Warning: Kafka Broker process not found!"
fi

# 检查端口监听
if netstat -tlnp 2>/dev/null | grep -q ":9093" || ss -tlnp 2>/dev/null | grep -q ":9093"; then
    echo "Kafka Broker is listening on port 9093"
else
    echo "Warning: Port 9093 may not be listening yet"
fi

echo "=========================================="
echo "Startup Complete!"
echo "=========================================="
echo ""
echo "Service Status:"
echo "  - Zookeeper: port 2181"
echo "  - Kafka Broker: port 9093"
echo ""
echo "Logs location:"
echo "  - Zookeeper: /var/lib/zookeeper"
echo "  - Kafka: ${LOG_DIR}"
echo ""
echo "To check status:"
echo "  jps | grep -E '(QuorumPeerMain|Kafka)'"
echo "  netstat -tlnp | grep -E '(2181|9093)'"
echo "=========================================="
