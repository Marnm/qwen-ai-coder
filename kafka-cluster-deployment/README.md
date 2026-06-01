# Kafka 2.8+ Zookeeper模式集群部署方案

## 项目结构

```
kafka-cluster-deployment/
├── config/                     # 配置文件目录
│   ├── zookeeper.properties    # Zookeeper配置
│   ├── server-node1.properties # Node 1 Broker配置
│   ├── server-node2.properties # Node 2 Broker配置
│   ├── server-node3.properties # Node 3 Broker配置
│   ├── kafka_server_jaas.conf  # JAAS安全认证配置
│   └── client-sasl.properties  # 客户端SASL配置示例
├── scripts/                    # 运维脚本目录
│   ├── start-kafka-cluster.sh  # 集群启动脚本
│   ├── stop-kafka-cluster.sh   # 集群停止脚本
│   └── health-check.sh         # 健康检查脚本
└── docs/                       # 文档目录
    ├── deployment-guide.md     # 详细部署指南
    ├── quick-start.md          # 快速部署指南
    └── configuration-guide.md  # 配置说明文档
```

## 方案概述

本方案提供完整的Kafka 2.8+版本在裸机环境下的Zookeeper模式集群部署，包含以下特性：

| 特性 | 配置 |
|------|------|
| **Kafka版本** | 2.8.x |
| **部署方式** | 裸机部署 |
| **架构模式** | Zookeeper模式 |
| **集群规模** | 3节点（每个节点运行Controller+Broker） |
| **Broker端口** | 9093 (默认9092已修改) |
| **安全认证** | SASL/PLAIN |
| **用户凭证** | admin/admin@qwer@2, CEP/CEP@qwer1 |

## 快速开始

### 1. 前置准备

在所有节点上执行：
```bash
# 安装JDK
apt-get install -y openjdk-11-jdk  # Ubuntu
# 或
yum install -y java-11-openjdk     # CentOS

# 下载Kafka
cd /opt
wget https://archive.apache.org/dist/kafka/2.8.2/kafka_2.13-2.8.2.tgz
tar -xzf kafka_2.13-2.8.2.tgz
mv kafka_2.13-2.8.2 kafka
```

### 2. 配置主机名

```bash
# /etc/hosts
192.168.1.101 kafka-node1
192.168.1.102 kafka-node2
192.168.1.103 kafka-node3
```

### 3. 部署配置文件

```bash
# 复制配置文件到Kafka配置目录
cp config/* /opt/kafka/config/

# 创建数据目录
mkdir -p /var/lib/zookeeper
mkdir -p /var/lib/kafka/logs

# 创建Zookeeper myid文件（各节点不同）
echo "1" > /var/lib/zookeeper/myid  # Node 1
echo "2" > /var/lib/zookeeper/myid  # Node 2
echo "3" > /var/lib/zookeeper/myid  # Node 3

# 复制对应节点的Broker配置
cp /opt/kafka/config/server-node$(hostname | cut -d'-' -f3).properties /opt/kafka/config/server.properties
```

### 4. 启动集群

```bash
# 设置JAAS配置
export KAFKA_OPTS="-Djava.security.auth.login.config=/opt/kafka/config/kafka_server_jaas.conf"

# 启动Zookeeper
/opt/kafka/bin/zookeeper-server-start.sh -daemon /opt/kafka/config/zookeeper.properties

# 等待10秒后启动Kafka
sleep 10
/opt/kafka/bin/kafka-server-start.sh -daemon /opt/kafka/config/server.properties
```

### 5. 验证部署

```bash
# 检查进程
jps | grep -E "(QuorumPeerMain|Kafka)"

# 检查端口
netstat -tlnp | grep -E "(2181|9093)"

# 测试连接
/opt/kafka/bin/kafka-topics.sh --bootstrap-server kafka-node1:9093 \
    --command-config /opt/kafka/config/client-sasl.properties --list
```

## 核心配置说明

### Broker配置关键点 (server-nodeX.properties)

```properties
# 节点标识
broker.id=1  # 各节点分别为1,2,3

# 监听器配置（端口已改为9093）
listeners=SASL_PLAINTEXT://0.0.0.0:9093
advertised.listeners=SASL_PLAINTEXT://kafka-nodeX:9093

# Zookeeper连接
zookeeper.connect=kafka-node1:2181,kafka-node2:2181,kafka-node3:2181

# 安全配置
security.inter.broker.protocol=SASL_PLAINTEXT
sasl.mechanism.inter.broker.protocol=PLAIN
sasl.enabled.mechanisms=PLAIN

# ACL授权
authorizer.class.name=kafka.security.authorizer.AclAuthorizer
allow.everyone.if.no.acl.found=false
super.users=User:admin
```

### JAAS配置 (kafka_server_jaas.conf)

```conf
KafkaServer {
    org.apache.kafka.common.security.plain.PlainLoginModule required
    username="admin"
    password="admin@qwer@2"
    user_admin="admin@qwer@2"
    user_CEP="CEP@qwer1";
};
```

## 用户凭证

| 用户名 | 密码 | 用途 |
|--------|------|------|
| admin | admin@qwer@2 | 管理员账户，拥有所有权限 |
| CEP | CEP@qwer1 | 应用账户，用于业务连接 |

## 端口规划

| 端口 | 服务 | 协议 | 说明 |
|------|------|------|------|
| 9093 | Kafka Broker | SASL_PLAINTEXT | 客户端和Broker通信 |
| 2181 | Zookeeper | TCP | 客户端连接 |
| 2888 | Zookeeper | TCP | Follower同步 |
| 3888 | Zookeeper | TCP | Leader选举 |

## 运维脚本

### 启动集群
```bash
./scripts/start-kafka-cluster.sh
```

### 停止集群
```bash
./scripts/stop-kafka-cluster.sh
```

### 健康检查
```bash
./scripts/health-check.sh
```

## 文档链接

- [详细部署指南](docs/deployment-guide.md) - 完整的部署步骤和说明
- [快速部署指南](docs/quick-start.md) - 快速上手指南
- [配置说明](docs/configuration-guide.md) - 配置文件详细说明

## 注意事项

1. **启动顺序**: 必须先启动Zookeeper，等待就绪后再启动Kafka Broker
2. **防火墙**: 确保开放2181、2888、3888、9093端口
3. **主机名解析**: 所有节点必须能正确解析彼此的主机名
4. **时间同步**: 确保所有节点时间同步（使用NTP）
5. **生产环境**: 建议启用SSL/TLS加密传输以增强安全性

## 故障排查

### SASL认证失败
- 检查JAAS配置文件路径是否正确
- 确认用户名密码匹配
- 查看Kafka日志中的认证错误信息

### Broker无法启动
- 检查端口9093是否被占用
- 验证配置文件语法是否正确
- 查看日志文件 `/var/lib/kafka/logs`

### Zookeeper连接问题
- 确认2181端口可访问
- 检查myid文件内容是否正确
- 验证zookeeper.connect配置包含所有节点

---

**版本**: 1.0  
**适用Kafka版本**: 2.8.x  
**更新日期**: 2024年
