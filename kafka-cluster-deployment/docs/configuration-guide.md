# Kafka集群配置说明

## 配置文件清单

### 1. Zookeeper配置
- **文件**: `zookeeper.properties`
- **用途**: Zookeeper服务配置
- **部署位置**: 所有3个节点
- **关键配置**:
  - `clientPort=2181`: Zookeeper客户端端口
  - `server.1/2/3`: 集群节点配置

### 2. Kafka Broker配置
- **文件**: 
  - `server-node1.properties` (Node 1)
  - `server-node2.properties` (Node 2)
  - `server-node3.properties` (Node 3)
- **用途**: Kafka Broker服务配置
- **部署位置**: 对应节点
- **关键配置**:
  - `broker.id`: 节点唯一标识 (1/2/3)
  - `listeners=SASL_PLAINTEXT://0.0.0.0:9093`: 监听端口9093
  - `advertised.listeners`: 对外 advertised 地址
  - `zookeeper.connect`: Zookeeper连接地址
  - `security.inter.broker.protocol=SASL_PLAINTEXT`: SASL安全协议
  - `authorizer.class.name=kafka.security.authorizer.AclAuthorizer`: ACL授权器

### 3. JAAS安全配置
- **文件**: `kafka_server_jaas.conf`
- **用途**: SASL/PLAIN认证配置
- **部署位置**: 所有3个节点
- **用户凭证**:
  - `admin/admin@qwer@2`: 管理员账户
  - `CEP/CEP@qwer1`: 应用账户

### 4. 客户端配置
- **文件**: `client-sasl.properties`
- **用途**: 客户端连接配置示例
- **部署位置**: 所有需要连接Kafka的客户端机器

## 端口说明

| 端口 | 服务 | 协议 | 说明 |
|------|------|------|------|
| 9093 | Kafka Broker | SASL_PLAINTEXT | 客户端和Broker间通信 |
| 2181 | Zookeeper | TCP | 客户端连接 |
| 2888 | Zookeeper | TCP | Follower同步 |
| 3888 | Zookeeper | TCP | Leader选举 |

## 目录结构

```
/opt/kafka/
├── bin/                    # Kafka可执行脚本
├── config/                 # 配置文件目录
│   ├── zookeeper.properties
│   ├── server.properties   # 当前节点的broker配置
│   ├── server-node1.properties
│   ├── server-node2.properties
│   ├── server-node3.properties
│   ├── kafka_server_jaas.conf
│   └── client-sasl.properties
└── logs/                   # 日志目录

/var/lib/
├── zookeeper/              # Zookeeper数据目录
│   └── myid                # 节点标识文件
└── kafka/
    └── logs/               # Kafka日志数据目录
```

## 配置差异说明

三个节点的Broker配置主要差异:

| 配置项 | Node 1 | Node 2 | Node 3 |
|--------|--------|--------|--------|
| broker.id | 1 | 2 | 3 |
| node.id | 1 | 2 | 3 |
| advertised.listeners | kafka-node1:9093 | kafka-node2:9093 | kafka-node3:9093 |
| myid | 1 | 2 | 3 |

其他配置完全相同。

## 安全配置说明

### SASL/PLAIN机制
- 使用用户名/密码进行认证
- 密码存储在JAAS配置文件中
- 支持多用户配置

### ACL授权
- 启用`AclAuthorizer`进行访问控制
- `allow.everyone.if.no.acl.found=false`: 默认拒绝未授权访问
- `super.users=User:admin`: 管理员用户拥有所有权限

### 生产环境建议
1. 启用SSL/TLS加密传输 (SASL_SSL)
2. 使用更强的SASL机制 (如SCRAM-SHA-512)
3. 定期更新密码
4. 配置细粒度ACL规则
