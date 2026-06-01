# Kafka 2.8+ Zookeeper模式集群部署方案

## 1. 概述

本方案提供Kafka 2.8+版本在裸机环境下的Zookeeper模式集群部署指南，包含以下特性：
- **Kafka版本**: 2.8.x (支持KRaft但使用Zookeeper模式)
- **部署方式**: 裸机部署
- **架构模式**: Zookeeper模式
- **集群规模**: 3节点（每个节点同时运行Controller和Broker）
- **端口配置**: Broker端口从默认9092改为9093
- **安全认证**: SASL/PLAIN认证机制

## 2. 集群架构

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   Node 1        │     │   Node 2        │     │   Node 3        │
│                 │     │                 │     │                 │
│  - Zookeeper    │     │  - Zookeeper    │     │  - Zookeeper    │
│  - Controller   │     │  - Controller   │     │  - Controller   │
│  - Broker       │     │  - Broker       │     │  - Broker       │
│  - Port: 9093   │     │  - Port: 9093   │     │  - Port: 9093   │
└─────────────────┘     └─────────────────┘     └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌────────────┴────────────┐
                    │      SASL Auth          │
                    │  admin/admin@qwer@2     │
                    │   CEP/CEP@qwer1         │
                    └─────────────────────────┘
```

## 3. 前置要求

### 3.1 硬件要求
- **CPU**: 4核以上
- **内存**: 8GB以上（推荐16GB）
- **磁盘**: SSD推荐，至少100GB可用空间
- **网络**: 千兆以太网，节点间低延迟

### 3.2 软件要求
- **操作系统**: CentOS 7+/Ubuntu 18.04+
- **JDK**: OpenJDK 8或11
- **Zookeeper**: 3.6+（可单独安装或使用Kafka内置）

### 3.3 网络要求
- 开放端口：
  - 9093 (Kafka Broker)
  - 2181 (Zookeeper Client)
  - 2888 (Zookeeper Follower)
  - 3888 (Zookeeper Leader Election)
  - 8080 (可选，JMX监控)

## 4. 部署步骤

### 4.1 下载安装包

```bash
# 下载Kafka 2.8.2
wget https://archive.apache.org/dist/kafka/2.8.2/kafka_2.13-2.8.2.tgz

# 解压
tar -xzf kafka_2.13-2.8.2.tgz
mv kafka_2.13-2.8.2 /opt/kafka
```

### 4.2 配置主机名解析

在所有节点上配置`/etc/hosts`:
```
192.168.1.101 kafka-node1
192.168.1.102 kafka-node2
192.168.1.103 kafka-node3
```

### 4.3 Zookeeper配置

创建Zookeeper配置文件 `/opt/kafka/config/zookeeper.properties`:

```properties
dataDir=/var/lib/zookeeper
clientPort=2181
maxClientCnxns=60
tickTime=2000
initLimit=10
syncLimit=5
server.1=kafka-node1:2888:3888
server.2=kafka-node2:2888:3888
server.3=kafka-node3:2888:3888
admin.enableServer=false
```

在每个节点的`/var/lib/zookeeper`目录下创建`myid`文件:
- Node 1: `echo "1" > /var/lib/zookeeper/myid`
- Node 2: `echo "2" > /var/lib/zookeeper/myid`
- Node 3: `echo "3" > /var/lib/zookeeper/myid`

### 4.4 Kafka Broker配置

为每个节点创建独立的配置文件。

#### Node 1配置 (`/opt/kafka/config/server-node1.properties`):

```properties
############################# Server Basics #############################
broker.id=1
node.id=1

############################# Socket Server Settings #############################
listeners=SASL_PLAINTEXT://0.0.0.0:9093
advertised.listeners=SASL_PLAINTEXT://kafka-node1:9093
num.network.threads=3
num.io.threads=8
socket.send.buffer.bytes=102400
socket.receive.buffer.bytes=102400
socket.request.max.bytes=104857600

############################# Log Basics #############################
log.dirs=/var/lib/kafka/logs
num.partitions=3
num.recovery.threads.per.data.dir=1
offsets.topic.replication.factor=3
transaction.state.log.replication.factor=3
transaction.state.log.min.isr=2

############################# Zookeeper #############################
zookeeper.connect=kafka-node1:2181,kafka-node2:2181,kafka-node3:2181
zookeeper.connection.timeout.ms=18000

############################# Security #############################
security.inter.broker.protocol=SASL_PLAINTEXT
sasl.mechanism.inter.broker.protocol=PLAIN
sasl.enabled.mechanisms=PLAIN
authorizer.class.name=kafka.security.authorizer.AclAuthorizer
allow.everyone.if.no.acl.found=false
super.users=User:admin

############################# Controller #############################
controller.quorum.voters=1@kafka-node1:9093,2@kafka-node2:9093,3@kafka-node3:9093
```

#### Node 2配置 (`/opt/kafka/config/server-node2.properties`):
修改以下参数:
- `broker.id=2`
- `node.id=2`
- `advertised.listeners=SASL_PLAINTEXT://kafka-node2:9093`

#### Node 3配置 (`/opt/kafka/config/server-node3.properties`):
修改以下参数:
- `broker.id=3`
- `node.id=3`
- `advertised.listeners=SASL_PLAINTEXT://kafka-node3:9093`

### 4.5 JAAS配置文件

创建JAAS配置文件 `/opt/kafka/config/kafka_server_jaas.conf`:

```conf
KafkaServer {
    org.apache.kafka.common.security.plain.PlainLoginModule required
    username="admin"
    password="admin@qwer@2"
    user_admin="admin@qwer@2"
    user_CEP="CEP@qwer1";
};

Client {
    org.apache.kafka.common.security.plain.PlainLoginModule required
    username="admin"
    password="admin@qwer@2";
};
```

### 4.6 启动脚本

创建启动脚本 `/opt/kafka/scripts/start-kafka-cluster.sh`:

```bash
#!/bin/bash

export KAFKA_OPTS="-Djava.security.auth.login.config=/opt/kafka/config/kafka_server_jaas.conf"

# 启动Zookeeper
echo "Starting Zookeeper..."
/opt/kafka/bin/zookeeper-server-start.sh -daemon /opt/kafka/config/zookeeper.properties

sleep 10

# 启动Kafka Broker
echo "Starting Kafka Broker..."
/opt/kafka/bin/kafka-server-start.sh -daemon /opt/kafka/config/server-${HOSTNAME##*-}.properties

echo "Kafka cluster started successfully!"
```

## 5. 验证部署

### 5.1 检查服务状态

```bash
# 检查Zookeeper
echo "ruok" | nc localhost 2181

# 检查Kafka进程
jps | grep -E "(QuorumPeerMain|Kafka)"

# 检查端口监听
netstat -tlnp | grep -E "(9093|2181)"
```

### 5.2 测试连接

```bash
# 创建测试Topic
/opt/kafka/bin/kafka-topics.sh --bootstrap-server kafka-node1:9093 \
    --command-config /opt/kafka/config/client-sasl.properties \
    --create --topic test-topic --partitions 3 --replication-factor 3

# 生产消息
/opt/kafka/bin/kafka-console-producer.sh --bootstrap-server kafka-node1:9093 \
    --producer.config /opt/kafka/config/client-sasl.properties \
    --topic test-topic

# 消费消息
/opt/kafka/bin/kafka-console-consumer.sh --bootstrap-server kafka-node1:9093 \
    --consumer.config /opt/kafka/config/client-sasl.properties \
    --topic test-topic --from-beginning
```

## 6. 客户端配置示例

创建客户端配置文件 `/opt/kafka/config/client-sasl.properties`:

```properties
security.protocol=SASL_PLAINTEXT
sasl.mechanism=PLAIN
sasl.jaas.config=org.apache.kafka.common.security.plain.PlainLoginModule required \
    username="admin" \
    password="admin@qwer@2";
```

## 7. 运维管理

### 7.1 监控指标
- Broker存活状态
- Topic分区分布
- 消费者滞后
- JVM性能指标

### 7.2 日志位置
- Kafka日志: `/var/lib/kafka/logs`
- Zookeeper日志: `/var/lib/zookeeper`

### 7.3 备份策略
- 定期备份Zookeeper数据
- 保留足够的日志段用于恢复

## 8. 故障处理

### 8.1 常见问题
1. **SASL认证失败**: 检查JAAS配置和用户名密码
2. **Broker无法启动**: 检查端口占用和配置文件
3. **Zookeeper连接超时**: 检查网络和防火墙设置

### 8.2 重启顺序
1. 停止所有Broker
2. 停止Zookeeper
3. 启动Zookeeper
4. 等待Zookeeper就绪
5. 启动所有Broker

## 9. 安全加固建议

1. 启用SSL/TLS加密传输
2. 配置ACL访问控制列表
3. 定期更新密码
4. 限制网络访问范围
5. 启用审计日志

## 10. 附录

### 10.1 用户凭证
- **管理员**: admin / admin@qwer@2
- **应用用户**: CEP / CEP@qwer1

### 10.2 端口汇总
| 服务 | 端口 | 协议 |
|------|------|------|
| Kafka Broker | 9093 | SASL_PLAINTEXT |
| Zookeeper Client | 2181 | TCP |
| Zookeeper Follower | 2888 | TCP |
| Zookeeper Leader Election | 3888 | TCP |

---

**文档版本**: 1.0  
**更新日期**: 2024年  
**适用版本**: Kafka 2.8.x
