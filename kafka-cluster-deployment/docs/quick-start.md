# 快速部署指南

## 一、环境准备

### 1.1 系统要求
- 操作系统：CentOS 7+ / Ubuntu 18.04+
- JDK版本：OpenJDK 8或11
- 主机名：kafka-node1, kafka-node2, kafka-node3

### 1.2 安装JDK
```bash
# Ubuntu
apt-get update && apt-get install -y openjdk-11-jdk

# CentOS
yum install -y java-11-openjdk
```

### 1.3 配置主机名解析
在所有节点的`/etc/hosts`中添加:
```
192.168.1.101 kafka-node1
192.168.1.102 kafka-node2
192.168.1.103 kafka-node3
```

## 二、安装Kafka

### 2.1 下载安装包（所有节点执行）
```bash
cd /opt
wget https://archive.apache.org/dist/kafka/2.8.2/kafka_2.13-2.8.2.tgz
tar -xzf kafka_2.13-2.8.2.tgz
mv kafka_2.13-2.8.2 kafka
ln -s /opt/kafka /usr/local/kafka
```

### 2.2 创建数据目录
```bash
mkdir -p /var/lib/zookeeper
mkdir -p /var/lib/kafka/logs
chown -R $(whoami):$(whoami) /var/lib/zookeeper /var/lib/kafka
```

## 三、配置文件部署

### 3.1 Zookeeper配置
将`zookeeper.properties`复制到`/opt/kafka/config/`

### 3.2 创建Zookeeper myid文件
```bash
# Node 1
echo "1" > /var/lib/zookeeper/myid

# Node 2
echo "2" > /var/lib/zookeeper/myid

# Node 3
echo "3" > /var/lib/zookeeper/myid
```

### 3.3 Kafka Broker配置
根据节点复制对应的配置文件:
```bash
# Node 1
cp server-node1.properties /opt/kafka/config/server.properties

# Node 2
cp server-node2.properties /opt/kafka/config/server.properties

# Node 3
cp server-node3.properties /opt/kafka/config/server.properties
```

### 3.4 JAAS安全配置
```bash
cp kafka_server_jaas.conf /opt/kafka/config/
cp client-sasl.properties /opt/kafka/config/
```

## 四、启动集群

### 4.1 启动顺序
**重要**: 先启动Zookeeper，等待就绪后再启动Kafka

```bash
# 方法1: 使用启动脚本
/opt/kafka/scripts/start-kafka-cluster.sh

# 方法2: 手动启动
# 启动Zookeeper
export KAFKA_OPTS="-Djava.security.auth.login.config=/opt/kafka/config/kafka_server_jaas.conf"
/opt/kafka/bin/zookeeper-server-start.sh -daemon /opt/kafka/config/zookeeper.properties

# 等待10秒
sleep 10

# 启动Kafka Broker
/opt/kafka/bin/kafka-server-start.sh -daemon /opt/kafka/config/server.properties
```

### 4.2 验证服务
```bash
# 检查进程
jps | grep -E "(QuorumPeerMain|Kafka)"

# 检查端口
netstat -tlnp | grep -E "(2181|9093)"

# Zookeeper健康检查
echo "ruok" | nc localhost 2181
# 应返回: imok
```

## 五、测试连接

### 5.1 创建测试Topic
```bash
/opt/kafka/bin/kafka-topics.sh --bootstrap-server kafka-node1:9093 \
    --command-config /opt/kafka/config/client-sasl.properties \
    --create --topic test-topic --partitions 3 --replication-factor 3
```

### 5.2 生产消息
```bash
/opt/kafka/bin/kafka-console-producer.sh --bootstrap-server kafka-node1:9093 \
    --producer.config /opt/kafka/config/client-sasl.properties \
    --topic test-topic
```

### 5.3 消费消息
```bash
/opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server kafka-node1:9093 \
    --consumer.config /opt/kafka/config/client-sasl.properties \
    --topic test-topic --from-beginning
```

## 六、用户凭证

| 用户名 | 密码 | 用途 |
|--------|------|------|
| admin | admin@qwer@2 | 管理员账户 |
| CEP | CEP@qwer1 | 应用账户 |

## 七、常见问题

### Q1: SASL认证失败
**解决**: 检查JAAS配置文件路径和用户名密码是否正确

### Q2: Broker无法连接
**解决**: 
1. 检查防火墙是否开放9093端口
2. 确认advertised.listeners配置正确
3. 检查主机名解析

### Q3: Zookeeper连接超时
**解决**:
1. 检查2181端口是否开放
2. 确认zookeeper.connect配置包含所有节点
3. 检查myid文件是否正确

## 八、停止集群

```bash
# 使用停止脚本
/opt/kafka/scripts/stop-kafka-cluster.sh

# 或手动停止
/opt/kafka/bin/kafka-server-stop.sh
/opt/kafka/bin/zookeeper-server-stop.sh
```

---
**注意**: 生产环境建议启用SSL/TLS加密传输以增强安全性
