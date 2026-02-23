# 数据库迁移到生产服务器指南

## 📊 当前状态

### 源数据库（本地）
- **数据库名**: `yydb`
- **用户**: `postgres`
- **Schema**: `auth` 和 `public`
- **来源**: 从 Supabase 备份

### 目标（生产服务器）
- **需要确认的信息**：
  - [ ] 服务器 IP 地址或域名
  - [ ] PostgreSQL 版本
  - [ ] 数据库名称（建议：`yydb_prod`）
  - [ ] 数据库用户名
  - [ ] 数据库密码
  - [ ] 端口（默认 5432）

---

## 🎯 迁移方案

### 方案 A：完整数据库导出/导入（推荐）

**适用场景**：
- 首次部署到生产服务器
- 需要迁移所有数据和结构
- 服务器之间可以直接连接

**优点**：
- ✅ 完整迁移所有数据
- ✅ 保留所有表结构、索引、触发器
- ✅ 保留用户和权限

**步骤**：

#### 1. 备份本地数据库
```bash
# 导出整个数据库（包含 schema 和数据）
pg_dump -U postgres -d yydb -F c -b -v -f yydb_backup.dump

# 或导出为 SQL 文件（更易读）
pg_dump -U postgres -d yydb -F p -b -v -f yydb_backup.sql
```

#### 2. 传输备份文件到生产服务器
```bash
# 使用 SCP（需要 SSH 访问）
scp yydb_backup.dump user@server:/path/to/backup/

# 或使用 FTP/SFTP 工具上传
```

#### 3. 在生产服务器创建数据库
```bash
# SSH 登录到生产服务器
ssh user@server

# 创建数据库
psql -U postgres -c "CREATE DATABASE yydb_prod;"
```

#### 4. 恢复数据库
```bash
# 从 dump 文件恢复
pg_restore -U postgres -d yydb_prod -v yydb_backup.dump

# 或从 SQL 文件恢复
psql -U postgres -d yydb_prod -f yydb_backup.sql
```

---

### 方案 B：仅迁移表结构（适合新部署）

**适用场景**：
- 生产环境是全新的
- 不需要迁移现有数据
- 只需要表结构

**步骤**：

#### 1. 导出表结构（不含数据）
```bash
pg_dump -U postgres -d yydb -s -f schema_only.sql
```

#### 2. 在生产服务器执行
```bash
psql -U postgres -d yydb_prod -f schema_only.sql
```

---

### 方案 C：使用项目中的 SQL 脚本

**适用场景**：
- 从零开始建立生产数据库
- 使用项目中已有的 SQL 脚本

**步骤**：

#### 1. 在生产服务器创建数据库
```bash
psql -U postgres -c "CREATE DATABASE yydb_prod;"
```

#### 2. 按顺序执行项目中的 SQL 脚本
```bash
# 进入 database 目录
cd /path/to/project/database

# 按顺序执行
psql -U postgres -d yydb_prod -f schema.sql
psql -U postgres -d yydb_prod -f activities_schema.sql
psql -U postgres -d yydb_prod -f saved_activities_schema.sql
psql -U postgres -d yydb_prod -f add_reviews_followers.sql
psql -U postgres -d yydb_prod -f add_chat_system.sql
psql -U postgres -d yydb_prod -f add_storage.sql
psql -U postgres -d yydb_prod -f rls_policies.sql
```

#### 3. 如果需要迁移数据
```bash
# 导出本地数据（仅数据，不含结构）
pg_dump -U postgres -d yydb -a -f data_only.sql

# 在生产服务器导入数据
psql -U postgres -d yydb_prod -f data_only.sql
```

---

## 🔧 配置生产服务器代码

### 1. 更新 `.env` 文件

在生产服务器上创建 `.env` 文件：

```env
# 生产数据库配置
DB_HOST=localhost  # 或服务器内网 IP
DB_PORT=5432
DB_NAME=yydb_prod
DB_USER=postgres
DB_PASSWORD=生产环境密码

# JWT 密钥（必须修改！）
JWT_SECRET=生产环境随机密钥

# Node 环境
NODE_ENV=production
```

### 2. 生成安全的 JWT 密钥

```bash
# 在服务器上执行
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

---

## 📝 迁移前检查清单

### 本地准备
- [ ] 确认本地数据库 `yydb` 可以正常连接
- [ ] 测试本地应用连接正常
- [ ] 备份本地数据库
- [ ] 验证备份文件完整性

### 生产服务器准备
- [ ] PostgreSQL 已安装
- [ ] 防火墙允许 PostgreSQL 端口（5432）
- [ ] 创建数据库用户和密码
- [ ] 确认磁盘空间充足
- [ ] 配置 PostgreSQL 允许远程连接（如需要）

### 应用代码准备
- [ ] 项目代码已上传到服务器
- [ ] 依赖已安装（`npm install`）
- [ ] `.env` 文件已配置
- [ ] 编译代码（`npm run build`）

---

## 🚀 迁移执行步骤（待确认后执行）

### 步骤 1：备份本地数据库
```bash
# 我会创建备份脚本
```

### 步骤 2：验证备份
```bash
# 我会创建验证脚本
```

### 步骤 3：传输到生产服务器
```bash
# 根据你的服务器访问方式提供命令
```

### 步骤 4：在生产服务器恢复
```bash
# 我会创建恢复脚本
```

### 步骤 5：验证迁移
```bash
# 我会创建验证脚本
```

### 步骤 6：配置应用连接
```bash
# 更新 .env 并测试连接
```

---

## ⚠️ 重要注意事项

### 安全性
1. **密码管理**
   - 生产环境使用强密码
   - 不要在代码中硬编码密码
   - 使用环境变量

2. **网络安全**
   - 配置防火墙规则
   - 只允许应用服务器访问数据库
   - 考虑使用 SSL 连接

3. **备份策略**
   - 设置自动备份
   - 定期测试恢复流程
   - 保留多个备份版本

### 性能优化
1. **连接池配置**
   - 根据服务器资源调整连接池大小
   - 当前代码中设置为 20 个连接

2. **索引优化**
   - 确认所有索引都已创建
   - 根据查询模式添加额外索引

3. **监控**
   - 设置数据库监控
   - 监控慢查询
   - 监控连接数

---

## 🔍 故障排查

### 问题 1：连接失败
```bash
# 检查 PostgreSQL 是否运行
sudo systemctl status postgresql

# 检查端口是否开放
netstat -an | grep 5432

# 测试连接
psql -U postgres -d yydb_prod -h localhost
```

### 问题 2：权限错误
```bash
# 授予用户权限
GRANT ALL PRIVILEGES ON DATABASE yydb_prod TO your_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO your_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA auth TO your_user;
```

### 问题 3：数据不一致
```bash
# 检查表数量
psql -U postgres -d yydb_prod -c "\dt public.*"
psql -U postgres -d yydb_prod -c "\dt auth.*"

# 检查数据行数
psql -U postgres -d yydb_prod -c "SELECT COUNT(*) FROM public.profiles;"
```

---

## 📞 需要确认的信息

在开始迁移前，请提供以下信息：

1. **生产服务器信息**
   - [ ] 服务器 IP/域名：__________
   - [ ] SSH 访问方式：__________
   - [ ] PostgreSQL 版本：__________

2. **数据库配置**
   - [ ] 数据库名称：__________
   - [ ] 数据库用户：__________
   - [ ] 数据库密码：__________

3. **迁移方案选择**
   - [ ] 方案 A：完整迁移（含数据）
   - [ ] 方案 B：仅表结构
   - [ ] 方案 C：使用项目 SQL 脚本

4. **数据迁移需求**
   - [ ] 需要迁移现有数据
   - [ ] 不需要迁移数据（全新开始）

---

**请确认以上信息后，我会为你创建具体的迁移脚本和命令。**
