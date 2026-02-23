# 📊 数据库系统文档

## 🎯 概述

AI数理化学习辅导系统的数据库层，基于PostgreSQL构建，提供完整的数据管理、迁移、种子数据和模型操作功能。

## 🏗️ 架构设计

### 数据库架构图
```
┌─────────────────────────────────────────────────────────────┐
│                    数据库架构层次                              │
├─────────────────────────────────────────────────────────────┤
│  应用层 (Models)                                             │
│  ├── UserModel          ├── TopicModel                      │
│  ├── ImageAnalysisModel ├── MessageModel                    │
│  ├── PaymentModel       ├── UserAbilityModel                │
│  └── SystemConfigModel                                      │
├─────────────────────────────────────────────────────────────┤
│  管理层 (DatabaseManager)                                   │
│  ├── 迁移管理           ├── 种子数据管理                      │
│  ├── 数据完整性验证     ├── 清理和维护                        │
│  └── 备份和恢复                                             │
├─────────────────────────────────────────────────────────────┤
│  连接层 (Connection Pool)                                   │
│  └── PostgreSQL 连接池管理                                  │
├─────────────────────────────────────────────────────────────┤
│  存储层 (PostgreSQL Database)                               │
│  ├── 用户管理表         ├── 内容管理表                        │
│  ├── 支付系统表         ├── 评价反馈表                        │
│  └── 系统配置表                                             │
└─────────────────────────────────────────────────────────────┘
```

## 📋 数据表结构

### 1. 用户管理模块

#### 1.1 用户基础表 (users)
```sql
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    phone VARCHAR(20) UNIQUE,                    -- 手机号
    email VARCHAR(255) UNIQUE,                   -- 邮箱
    password_hash VARCHAR(255) NOT NULL,         -- 密码哈希
    nickname VARCHAR(50),                        -- 昵称
    avatar_url VARCHAR(500),                     -- 头像URL
    grade VARCHAR(20),                           -- 年级
    bio TEXT,                                    -- 个人简介
    is_active BOOLEAN DEFAULT true,              -- 账户状态
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

**关键特性**：
- UUID主键，确保全局唯一性
- 手机号或邮箱二选一的约束
- 密码哈希存储，安全性保障
- 支持头像和个人资料管理

#### 1.2 用户统计表 (user_stats)
```sql
CREATE TABLE user_stats (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    total_sessions INTEGER DEFAULT 0,           -- 总会话数
    total_study_time INTEGER DEFAULT 0,         -- 总学习时间(分钟)
    total_messages INTEGER DEFAULT 0,           -- 总消息数
    math_sessions INTEGER DEFAULT 0,            -- 数学会话数
    physics_sessions INTEGER DEFAULT 0,         -- 物理会话数
    chemistry_sessions INTEGER DEFAULT 0,       -- 化学会话数
    average_rating DECIMAL(2,1) DEFAULT 0.0,   -- 平均评分
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

**用途**：
- 用户学习行为统计
- 学科偏好分析
- 学习效果评估

#### 1.3 用户账户表 (user_accounts)
```sql
CREATE TABLE user_accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    balance DECIMAL(10,2) DEFAULT 0.00,         -- 账户余额
    frozen_balance DECIMAL(10,2) DEFAULT 0.00,  -- 冻结余额
    session_count INTEGER DEFAULT 0,            -- 剩余会话次数
    membership_type VARCHAR(20) DEFAULT 'free', -- 会员类型
    membership_expires_at TIMESTAMP,            -- 会员过期时间
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### 2. 内容管理模块

#### 2.1 图片分析表 (image_analyses)
```sql
CREATE TABLE image_analyses (
    id UUID PRIMARY KEY,                        -- 预生成UUID
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    file_path VARCHAR(500) NOT NULL,            -- 文件路径
    filename VARCHAR(255) NOT NULL,             -- 原始文件名
    mime_type VARCHAR(100) NOT NULL,            -- MIME类型
    file_size INTEGER,                          -- 文件大小
    title VARCHAR(100) NOT NULL,                -- AI生成标题
    description TEXT NOT NULL,                  -- 图片描述
    category VARCHAR(20) NOT NULL,              -- 学科分类
    reasoning TEXT,                             -- 分类理由
    supported BOOLEAN NOT NULL DEFAULT false,   -- 是否支持
    difficulty JSONB,                           -- 难度信息
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

**特殊设计**：
- 预生成UUID作为主键，与前端imageId一致
- JSONB存储复杂的难度分析数据
- 支持多种图片格式和大小限制

#### 2.2 统一话题表 (topics)
```sql
CREATE TABLE topics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    image_analysis_id UUID REFERENCES image_analyses(id) ON DELETE CASCADE,
    topic_type VARCHAR(20) NOT NULL,            -- 'image' 或 'text'
    title VARCHAR(100) NOT NULL,                -- 话题标题
    initial_question TEXT,                      -- 初始问题(文本话题)
    category VARCHAR(20) NOT NULL,              -- 学科分类
    model_type VARCHAR(20),                     -- AI模型类型
    status VARCHAR(20) DEFAULT 'pending',       -- 话题状态
    conversation_summary TEXT,                  -- 对话摘要
    last_ai_response TEXT,                      -- 最后AI回复
    user_rating INTEGER CHECK (user_rating >= 1 AND user_rating <= 5),
    user_feedback TEXT,                         -- 用户反馈
    total_messages INTEGER DEFAULT 0,           -- 消息总数
    session_duration INTEGER DEFAULT 0,         -- 会话时长
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,
    last_activity TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

**设计亮点**：
- 统一管理图片话题和文本话题
- 支持pending状态的延迟激活机制
- 完整的会话生命周期管理

#### 2.3 话题消息表 (topic_messages)
```sql
CREATE TABLE topic_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    topic_id UUID REFERENCES topics(id) ON DELETE CASCADE,
    role VARCHAR(20) NOT NULL,                  -- user/assistant/system
    content TEXT NOT NULL,                      -- 消息内容
    message_order INTEGER NOT NULL,             -- 消息顺序
    token_count INTEGER,                        -- Token消耗
    model_used VARCHAR(20),                     -- 使用的AI模型
    response_time_ms INTEGER,                   -- 响应时间
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### 3. 支付系统模块

#### 3.1 支付订单表 (payment_orders)
```sql
CREATE TABLE payment_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    order_no VARCHAR(50) UNIQUE NOT NULL,       -- 订单号
    product_type VARCHAR(50) NOT NULL,          -- 产品类型
    product_name VARCHAR(100) NOT NULL,         -- 产品名称
    amount DECIMAL(10,2) NOT NULL,              -- 订单金额
    payment_method VARCHAR(20),                 -- 支付方式
    status VARCHAR(20) DEFAULT 'pending',       -- 订单状态
    third_party_order_no VARCHAR(100),          -- 第三方订单号
    paid_at TIMESTAMP,                          -- 支付时间
    expires_at TIMESTAMP,                       -- 过期时间
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### 3.2 交易流水表 (transaction_logs)
```sql
CREATE TABLE transaction_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    order_id UUID REFERENCES payment_orders(id),
    type VARCHAR(20) NOT NULL,                  -- 交易类型
    amount DECIMAL(10,2) NOT NULL,              -- 交易金额
    balance_before DECIMAL(10,2) NOT NULL,      -- 交易前余额
    balance_after DECIMAL(10,2) NOT NULL,       -- 交易后余额
    description TEXT,                           -- 交易描述
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### 4. 能力评估模块

#### 4.1 用户能力表 (user_abilities)
```sql
CREATE TABLE user_abilities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    subject VARCHAR(20) NOT NULL,               -- 学科
    knowledge_point VARCHAR(100) NOT NULL,      -- 知识点
    total_score INTEGER DEFAULT 0,              -- 总分
    attempt_count INTEGER DEFAULT 0,            -- 尝试次数
    ability_level DECIMAL(3,2) DEFAULT 0.00,   -- 能力等级
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, subject, knowledge_point)
);
```

#### 4.2 知识点配置表 (knowledge_points)
```sql
CREATE TABLE knowledge_points (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    subject VARCHAR(20) NOT NULL,               -- 学科
    knowledge_point VARCHAR(100) NOT NULL,      -- 知识点名称
    grade_levels TEXT[],                        -- 适用年级数组
    difficulty_base INTEGER DEFAULT 1,          -- 基础难度
    description TEXT,                           -- 描述
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(subject, knowledge_point)
);
```

### 5. 系统配置模块

#### 5.1 系统配置表 (system_configs)
```sql
CREATE TABLE system_configs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    config_key VARCHAR(100) UNIQUE NOT NULL,    -- 配置键
    config_value TEXT NOT NULL,                 -- 配置值
    description TEXT,                           -- 配置描述
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

## 🔧 数据模型 (Models)

### 1. 用户模型 (UserModel)

```typescript
export class UserModel {
  // 基础CRUD操作
  static async findById(id: string): Promise<User | null>
  static async findByPhone(phone: string): Promise<User | null>
  static async findByEmail(email: string): Promise<User | null>
  static async create(userData: CreateUserData): Promise<User>
  static async update(id: string, updates: Partial<User>): Promise<User | null>
  
  // 统计和账户操作
  static async getUserStats(userId: string): Promise<UserStats | null>
  static async getUserAccount(userId: string): Promise<UserAccount | null>
  static async updateStats(userId: string, updates: Partial<UserStats>): Promise<void>
}
```

**特色功能**：
- 自动创建用户统计和账户记录
- 支持手机号和邮箱查找
- 完整的用户数据管理

### 2. 话题模型 (TopicModel)

```typescript
export class TopicModel {
  // 基础操作
  static async findById(id: string): Promise<Topic | null>
  static async create(topicData: CreateTopicData): Promise<Topic>
  static async update(id: string, updates: Partial<Topic>): Promise<Topic | null>
  
  // 查询操作
  static async findByUserId(userId: string, limit?: number, offset?: number): Promise<Topic[]>
  static async findByUserIdAndType(userId: string, topicType: 'image' | 'text' | 'all'): Promise<Topic[]>
  static async findPendingByUserId(userId: string): Promise<Topic[]>
  static async findExpiredTopics(timeoutMinutes?: number): Promise<Topic[]>
  
  // 统计操作
  static async countUserTopics(userId: string, status?: string): Promise<number>
}
```

### 3. 图片分析模型 (ImageAnalysisModel)

```typescript
export class ImageAnalysisModel {
  // 基础操作
  static async findById(id: string): Promise<ImageAnalysis | null>
  static async create(analysisData: CreateImageAnalysisData): Promise<ImageAnalysis>
  
  // 查询操作
  static async findByUserId(userId: string, limit?: number, offset?: number): Promise<ImageAnalysis[]>
  static async findByCategory(category: string, limit?: number, offset?: number): Promise<ImageAnalysis[]>
  static async findSupportedByCategory(category: string): Promise<ImageAnalysis[]>
  
  // 统计操作
  static async getStatsByCategory(): Promise<any[]>
  static async findRecentUnsupported(limit?: number): Promise<ImageAnalysis[]>
}
```

### 4. 消息模型 (MessageModel)

```typescript
export class MessageModel {
  // 基础操作
  static async create(messageData: CreateMessageData): Promise<TopicMessage>
  static async createBatch(messages: CreateMessageData[]): Promise<TopicMessage[]>
  
  // 查询操作
  static async findByTopicId(topicId: string, limit?: number, offset?: number): Promise<TopicMessage[]>
  static async getLastMessageByTopicId(topicId: string): Promise<TopicMessage | null>
  static async getMessagesByRole(topicId: string, role: string): Promise<TopicMessage[]>
  
  // 统计和搜索
  static async getTopicStatistics(topicId: string): Promise<any>
  static async searchMessages(query: string, topicId?: string, limit?: number): Promise<TopicMessage[]>
}
```

### 5. 支付模型 (PaymentModel)

```typescript
export class PaymentModel {
  // 订单管理
  static async createOrder(orderData: CreateOrderData): Promise<PaymentOrder>
  static async findOrderByOrderNo(orderNo: string): Promise<PaymentOrder | null>
  static async updateOrderStatus(orderNo: string, status: string, thirdPartyOrderNo?: string): Promise<PaymentOrder | null>
  
  // 交易记录
  static async createTransaction(transactionData: CreateTransactionData): Promise<TransactionLog>
  static async findTransactionsByUserId(userId: string, limit?: number, offset?: number): Promise<TransactionLog[]>
  
  // 统计分析
  static async getPaymentStatistics(userId?: string): Promise<any>
  static async getRevenueByPeriod(period: 'day' | 'week' | 'month', limit?: number): Promise<any[]>
  
  // 工具方法
  static async generateOrderNo(): Promise<string>
}
```

### 6. 系统配置模型 (SystemConfigModel)

```typescript
export class SystemConfigModel {
  // 基础操作
  static async getValue(key: string, defaultValue?: string): Promise<string | null>
  static async getNumberValue(key: string, defaultValue?: number): Promise<number | null>
  static async getBooleanValue(key: string, defaultValue?: boolean): Promise<boolean | null>
  static async getJsonValue<T>(key: string, defaultValue?: T): Promise<T | null>
  
  // 配置管理
  static async create(configData: CreateConfigData): Promise<SystemConfig>
  static async update(key: string, value: string, description?: string): Promise<SystemConfig | null>
  static async upsert(key: string, value: string, description?: string): Promise<SystemConfig>
  
  // 批量操作
  static async getMultipleValues(keys: string[]): Promise<Map<string, string>>
  static async searchConfigs(searchTerm: string): Promise<SystemConfig[]>
  
  // 缓存管理
  static clearCache(key?: string): void
  
  // 便捷方法
  static async getFreeDailySessions(): Promise<number>
  static async getSessionTimeoutMinutes(): Promise<number>
  static async getMaxMessagePerTopic(): Promise<number>
}
```

**特色功能**：
- 内置5分钟缓存机制
- 支持多种数据类型转换
- 提供常用配置的便捷方法

## 🛠️ 数据库管理工具

### DatabaseManager 类

```typescript
export class DatabaseManager {
  // 迁移管理
  static async runMigrations(): Promise<void>
  static async runSeeds(): Promise<void>
  
  // 数据库维护
  static async resetDatabase(): Promise<void>  // 仅开发环境
  static async cleanupExpiredData(): Promise<void>
  static async validateDataIntegrity(): Promise<any>
  
  // 监控和统计
  static async checkConnection(): Promise<boolean>
  static async getDatabaseStats(): Promise<any>
  static async backupDatabase(backupPath?: string): Promise<string>
}
```

### 初始化脚本

```bash
# 初始化数据库（迁移+种子）
npm run db:init

# 重置数据库（仅开发环境）
npm run db:reset

# 清理过期数据
npm run db:cleanup

# 验证数据完整性
npm run db:validate
```

## 📁 文件结构

```
packages/server/src/database/
├── README.md                    # 本文档
├── connection.ts                # 数据库连接配置
├── DatabaseManager.ts           # 数据库管理器
├── init.ts                     # 初始化脚本
├── migrate.ts                  # 迁移脚本
├── seed.ts                     # 种子脚本
├── schema.sql                  # 完整数据库结构
├── migrations/                 # 迁移文件目录
│   ├── 001_initial_schema.sql
│   ├── 002_additional_tables.sql
│   ├── 003_indexes.sql
│   ├── 004_session_ratings.sql
│   └── 005_verification_codes.sql
└── seeds/                      # 种子数据目录
    ├── 001_system_configs.sql
    ├── 002_knowledge_points.sql
    ├── 003_test_data.sql
    └── 004_product_configs.sql
```

## 🔍 索引优化

### 主要索引策略

```sql
-- 用户相关索引
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_created_at ON users(created_at);

-- 话题相关索引
CREATE INDEX idx_topics_user_id ON topics(user_id);
CREATE INDEX idx_topics_type_status ON topics(topic_type, status);
CREATE INDEX idx_topics_last_activity ON topics(last_activity);

-- 消息相关索引
CREATE INDEX idx_topic_messages_topic_order ON topic_messages(topic_id, message_order);
CREATE INDEX idx_topic_messages_created_at ON topic_messages(created_at);

-- 支付相关索引
CREATE INDEX idx_payment_orders_user_id ON payment_orders(user_id);
CREATE INDEX idx_payment_orders_status ON payment_orders(status);
```

## 🔒 数据安全

### 1. 安全措施
- **参数化查询**：防止SQL注入攻击
- **密码哈希**：使用bcrypt加密存储
- **数据隔离**：基于用户ID的行级安全
- **外键约束**：确保数据完整性

### 2. 权限控制
```sql
-- 示例：用户只能访问自己的数据
SELECT * FROM topics WHERE user_id = $1;
SELECT * FROM user_stats WHERE user_id = $1;
```

### 3. 数据备份
- 定期自动备份
- 重要操作前手动备份
- 备份文件加密存储

## 📊 性能优化

### 1. 查询优化
- 合理使用索引
- 避免N+1查询问题
- 使用连接查询减少数据库往返

### 2. 连接池管理
```typescript
// 连接池配置
const pool = new Pool({
  max: 20,                    // 最大连接数
  idleTimeoutMillis: 30000,   // 空闲超时
  connectionTimeoutMillis: 2000, // 连接超时
});
```

### 3. 缓存策略
- SystemConfig模型内置缓存
- 热点数据Redis缓存
- 查询结果缓存

## 🧪 测试数据

### 开发环境测试数据
```sql
-- 测试用户
INSERT INTO users (id, phone, email, nickname, grade) VALUES
('550e8400-e29b-41d4-a716-446655440001', '13800138001', 'test1@example.com', '测试用户1', '高中1年级'),
('550e8400-e29b-41d4-a716-446655440002', '13800138002', 'test2@example.com', '测试用户2', '初中3年级');

-- 测试话题
INSERT INTO topics (id, user_id, topic_type, title, category, model_type, status) VALUES
('550e8400-e29b-41d4-a716-446655440020', '550e8400-e29b-41d4-a716-446655440001', 'text', '二次函数求解', 'math', 'gemini', 'completed');
```

## 🔧 维护指南

### 1. 日常维护
```bash
# 每日清理过期数据
npm run db:cleanup

# 每周验证数据完整性
npm run db:validate

# 每月数据库统计分析
npm run db:stats
```

### 2. 故障排查
```bash
# 检查数据库连接
npm run db:check

# 查看迁移状态
npm run db:migrate:status

# 验证数据完整性
npm run db:validate
```

### 3. 性能监控
- 监控慢查询日志
- 跟踪连接池使用情况
- 分析表空间增长趋势

## 📈 扩展计划

### 1. 短期优化
- [ ] 添加读写分离支持
- [ ] 实现分表分库策略
- [ ] 优化复杂查询性能

### 2. 长期规划
- [ ] 支持多数据库类型
- [ ] 实现数据归档机制
- [ ] 添加实时数据同步

## 🆘 常见问题

### Q: 如何重置开发环境数据库？
```bash
npm run db:reset
```

### Q: 如何添加新的迁移文件？
1. 在 `migrations/` 目录创建新的SQL文件
2. 按照命名规范：`006_description.sql`
3. 运行 `npm run db:init` 应用迁移

### Q: 如何添加新的系统配置？
```typescript
await SystemConfigModel.upsert('new_config_key', 'value', 'description');
```

### Q: 如何查看数据库统计信息？
```bash
npm run db:validate
```

---

*本文档版本：v1.0*  
*最后更新：2024年*  
*维护者：开发团队*