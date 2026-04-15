# Web CRUD API 应用

一个基于 Python 的 Web 应用，提供基本的增删改查（CRUD）API 接口。

## 技术栈

- **Web 框架**: Python Web 框架
- **容器化**: Docker + Nginx
- **运行环境**: Python 虚拟环境

## 功能特性

- ✅ 创建资源（Create）
- ✅ 查询资源（Read）
- ✅ 更新资源（Update）
- ✅ 删除资源（Delete）

## 安装说明

### 1. 设置 Python 虚拟环境

```bash
# 创建虚拟环境
python -m venv venv

# 激活虚拟环境
# Linux/Mac:
source venv/bin/activate
# Windows:
venv\Scripts\activate

# 安装依赖
pip install -r requirements.txt
```

### 2. 使用 Docker 运行

```bash
# 构建 Docker 镜像
docker build -t web-crud-app .

# 启动 Nginx 容器
docker run -d -p 80:80 --name web-crud-container web-crud-app
```

## 使用示例

### 请求头参数

```http
GET /api/items HTTP/1.1
Content-Type: application/json
Authorization: Bearer your_token_here
X-Request-ID: 12345
```

### 请求体参数

#### 创建资源 (POST)

```http
POST /api/items HTTP/1.1
Content-Type: application/json

{
    "name": "示例项目",
    "description": "这是一个示例",
    "status": "active"
}
```

#### 更新资源 (PUT)

```http
PUT /api/items/1 HTTP/1.1
Content-Type: application/json

{
    "name": "更新后的项目名称",
    "description": "更新后的描述",
    "status": "inactive"
}
```

#### 查询资源 (GET)

```http
GET /api/items HTTP/1.1
Content-Type: application/json
```

#### 删除资源 (DELETE)

```http
DELETE /api/items/1 HTTP/1.1
Content-Type: application/json
```

## API 端点

| 方法   | 端点          | 描述         |
|--------|---------------|--------------|
| GET    | /api/items    | 获取所有资源 |
| GET    | /api/items/:id| 获取单个资源 |
| POST   | /api/items    | 创建新资源   |
| PUT    | /api/items/:id| 更新资源     |
| DELETE | /api/items/:id| 删除资源     |

## 许可证

本项目采用 MIT 许可证。
