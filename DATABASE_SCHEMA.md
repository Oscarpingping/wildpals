# 数据库架构文档

## 数据库概览

项目使用 **PostgreSQL**（通过 Supabase）作为主数据库，包含 11 个核心表。

---

## 核心表结构

### 1. profiles（用户资料表）

存储用户的基本信息和个人资料。

```sql
CREATE TABLE profiles (
  id UUID PRIMARY KEY,                    -- 用户ID（关联 auth.users）
  email TEXT UNIQUE NOT NULL,             -- 邮箱
  full_name TEXT,                         -- 全名
  university TEXT,                        -- 大学
  bio TEXT,                               -- 个人简介
  profile_image TEXT,                     -- 头像URL
  created_at TIMESTAMPTZ DEFAULT NOW(),   -- 创建时间
  updated_at TIMESTAMPTZ DEFAULT NOW()    -- 更新时间
);
```

**关系**:
- 一对多 → clubs（创建的俱乐部）
- 一对多 → activities（组织的活动）
- 一对多 → club_memberships（俱乐部成员关系）
- 一对多 → activity_participants（参与的活动）

---

### 2. clubs（俱乐部表）

存储运动俱乐部信息。

```sql
CREATE TABLE clubs (
  id TEXT PRIMARY KEY,                    -- 俱乐部ID
  name TEXT NOT NULL,                     -- 俱乐部名称
  description TEXT,                       -- 描述
  type TEXT NOT NULL,                     -- 类型（cycling, climbing, running等）
  location TEXT NOT NULL,                 -- 位置
  profile_image TEXT,                     -- 俱乐部图片
  website TEXT,                           -- 网站
  contact_email TEXT,                     -- 联系邮箱
  member_count INTEGER DEFAULT 0,         -- 成员数量（自动计算）
  created_by UUID REFERENCES profiles(id), -- 创建者
  created_at TIMESTAMPTZ DEFAULT NOW(),   -- 创建时间
  updated_at TIMESTAMPTZ DEFAULT NOW()    -- 更新时间
);
```

**类型枚举**: 'cycling', 'climbing', 'running', 'hiking', 'skiing', 'surfing', 'tennis', 'general'

**关系**:
- 多对一 → profiles（创建者）
- 一对多 → club_memberships（成员关系）
- 一对多 → activities（俱乐部活动）
- 一对多 → chat_messages（聊天消息）

---

### 3. club_memberships（俱乐部成员关系表）

管理用户与俱乐部的成员关系。

```sql
CREATE TABLE club_memberships (
  id UUID PRIMARY KEY,                    -- 成员关系ID
  club_id TEXT REFERENCES clubs(id),      -- 俱乐部ID
  user_id UUID REFERENCES profiles(id),   -- 用户ID
  role TEXT DEFAULT 'member',             -- 角色（member, manager）
  status TEXT DEFAULT 'pending',          -- 状态（pending, approved, denied）
  requested_at TIMESTAMPTZ DEFAULT NOW(), -- 申请时间
  approved_at TIMESTAMPTZ,                -- 批准时间
  message TEXT,                           -- 申请留言
  UNIQUE(club_id, user_id)                -- 唯一约束
);
```

**角色枚举**: 'member', 'manager'
**状态枚举**: 'pending', 'approved', 'denied'

**关系**:
- 多对一 → clubs
- 多对一 → profiles

**触发器**: 自动更新 clubs.member_count

---

### 4. activities（活动表）

存储运动活动信息。

```sql
CREATE TABLE activities (
  id UUID PRIMARY KEY,                    -- 活动ID
  title VARCHAR(255) NOT NULL,            -- 活动标题
  description TEXT,                       -- 活动描述
  activity_type VARCHAR(50) NOT NULL,     -- 活动类型
  organizer_id UUID REFERENCES profiles(id), -- 组织者ID
  club_id UUID REFERENCES clubs(id),      -- 俱乐部ID（可选）
  date_time TIMESTAMPTZ NOT NULL,         -- 活动时间
  location VARCHAR(255) NOT NULL,         -- 地点
  coordinates JSONB,                      -- 坐标 {"lat": 51.5074, "lng": -0.1278}
  max_participants INTEGER DEFAULT 10,   -- 最大参与人数
  current_participants INTEGER DEFAULT 0, -- 当前参与人数（自动计算）
  difficulty_level VARCHAR(20) DEFAULT 'beginner', -- 难度
  activity_image TEXT,                    -- 活动图片
  route_link TEXT,                        -- 路线链接
  special_requirements TEXT,              -- 特殊要求
  price_per_person DECIMAL(10,2) DEFAULT 0.00, -- 费用
  status VARCHAR(20) DEFAULT 'upcoming',  -- 状态
  activity_data JSONB DEFAULT '{}',       -- 活动特定数据
  created_at TIMESTAMPTZ DEFAULT NOW(),   -- 创建时间
  updated_at TIMESTAMPTZ DEFAULT NOW()    -- 更新时间
);
```

**活动类型**: 'cycling', 'climbing', 'running', 'hiking', 'skiing', 'surfing', 'tennis', 'general'
**难度等级**: 'beginner', 'intermediate', 'advanced', 'all'
**状态**: 'upcoming', 'ongoing', 'completed', 'cancelled'

**关系**:
- 多对一 → profiles（组织者）
- 多对一 → clubs（所属俱乐部，可选）
- 一对多 → activity_participants（参与者）
- 一对多 → activity_reviews（评价）
- 一对多 → saved_activities（收藏）

**触发器**: 自动更新 updated_at

---

### 5. activity_participants（活动参与者表）

管理用户参与活动的关系。

```sql
CREATE TABLE activity_participants (
  id UUID PRIMARY KEY,                    -- 参与记录ID
  activity_id UUID REFERENCES activities(id), -- 活动ID
  user_id UUID REFERENCES profiles(id),   -- 用户ID
  joined_at TIMESTAMPTZ DEFAULT NOW(),    -- 加入时间
  status VARCHAR(20) DEFAULT 'joined',    -- 状态
  UNIQUE(activity_id, user_id)            -- 唯一约束
);
```

**状态枚举**: 'joined', 'left', 'completed', 'cancelled'

**关系**:
- 多对一 → activities
- 多对一 → profiles

**触发器**: 自动更新 activities.current_participants

---

### 6. activity_reviews（活动评价表）

存储用户对已完成活动的评价。

```sql
CREATE TABLE activity_reviews (
  id UUID PRIMARY KEY,                    -- 评价ID
  activity_id UUID REFERENCES activities(id), -- 活动ID
  reviewer_id UUID REFERENCES profiles(id), -- 评价者ID
  rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5), -- 评分 1-5
  comment TEXT,                           -- 评价内容
  created_at TIMESTAMPTZ DEFAULT NOW(),   -- 创建时间
  updated_at TIMESTAMPTZ DEFAULT NOW(),   -- 更新时间
  UNIQUE(activity_id, reviewer_id)        -- 每个用户只能评价一次
);
```

**关系**:
- 多对一 → activities
- 多对一 → profiles（评价者）

---

### 7. user_followers（用户关注关系表）

管理用户之间的关注关系。

```sql
CREATE TABLE user_followers (
  id UUID PRIMARY KEY,                    -- 关注记录ID
  follower_id UUID REFERENCES profiles(id), -- 关注者ID
  followed_id UUID REFERENCES profiles(id), -- 被关注者ID
  created_at TIMESTAMPTZ DEFAULT NOW(),   -- 关注时间
  UNIQUE(follower_id, followed_id),       -- 唯一约束
  CHECK (follower_id != followed_id)      -- 不能关注自己
);
```

**关系**:
- 多对一 → profiles（关注者）
- 多对一 → profiles（被关注者）

---

### 8. saved_activities（收藏活动表）

存储用户收藏的活动。

```sql
CREATE TABLE saved_activities (
  id UUID PRIMARY KEY,                    -- 收藏记录ID
  user_id UUID REFERENCES profiles(id),   -- 用户ID
  activity_id UUID REFERENCES activities(id), -- 活动ID
  saved_at TIMESTAMPTZ DEFAULT NOW(),     -- 收藏时间
  UNIQUE(user_id, activity_id)            -- 唯一约束
);
```

**关系**:
- 多对一 → profiles
- 多对一 → activities

---

### 9. chat_messages（俱乐部聊天消息表）

存储俱乐部内的聊天消息。

```sql
CREATE TABLE chat_messages (
  id UUID PRIMARY KEY,                    -- 消息ID
  club_id TEXT REFERENCES clubs(id),      -- 俱乐部ID
  user_id UUID REFERENCES profiles(id),   -- 发送者ID
  message TEXT NOT NULL,                  -- 消息内容
  created_at TIMESTAMPTZ DEFAULT NOW()    -- 发送时间
);
```

**关系**:
- 多对一 → clubs
- 多对一 → profiles（发送者）

---

### 10. direct_messages（私信表）

存储用户之间的私信。

```sql
CREATE TABLE direct_messages (
  id UUID PRIMARY KEY,                    -- 消息ID
  sender_id UUID REFERENCES profiles(id), -- 发送者ID
  receiver_id UUID REFERENCES profiles(id), -- 接收者ID
  message TEXT NOT NULL,                  -- 消息内容
  read_at TIMESTAMPTZ,                    -- 阅读时间
  created_at TIMESTAMPTZ DEFAULT NOW()    -- 发送时间
);
```

**关系**:
- 多对一 → profiles（发送者）
- 多对一 → profiles（接收者）

---

### 11. notifications（通知表）

存储用户通知。

```sql
CREATE TABLE notifications (
  id UUID PRIMARY KEY,                    -- 通知ID
  user_id UUID REFERENCES profiles(id),   -- 用户ID
  type TEXT NOT NULL,                     -- 通知类型
  title TEXT NOT NULL,                    -- 标题
  message TEXT NOT NULL,                  -- 消息内容
  data JSONB,                             -- 附加数据
  read_at TIMESTAMPTZ,                    -- 阅读时间
  created_at TIMESTAMPTZ DEFAULT NOW()    -- 创建时间
);
```

**通知类型**: 'follow', 'activity_join', 'club_join', 'review', 'message', 'system'

**关系**:
- 多对一 → profiles

---

## 数据库关系图

```
┌─────────────┐
│   profiles  │ (用户)
└──────┬──────┘
       │
       ├─────────────────────────────────────┐
       │                                     │
       ▼                                     ▼
┌─────────────┐                      ┌──────────────┐
│    clubs    │ (俱乐部)              │  activities  │ (活动)
└──────┬──────┘                      └──────┬───────┘
       │                                     │
       │                                     │
       ▼                                     ▼
┌──────────────────┐              ┌────────────────────────┐
│ club_memberships │              │ activity_participants  │
└──────────────────┘              └────────────────────────┘
                                           │
                                           ▼
                                  ┌──────────────────┐
                                  │ activity_reviews │
                                  └──────────────────┘

┌─────────────┐         ┌──────────────────┐
│  profiles   │◄───────►│ user_followers   │
└─────────────┘         └──────────────────┘

┌─────────────┐         ┌───────────────────┐
│  profiles   │◄───────►│ saved_activities  │
└─────────────┘         └───────────────────┘
                                │
                                ▼
                        ┌──────────────┐
                        │  activities  │
                        └──────────────┘

┌─────────────┐         ┌──────────────────┐
│    clubs    │◄───────►│  chat_messages   │
└─────────────┘         └──────────────────┘

┌─────────────┐         ┌──────────────────┐
│  profiles   │◄───────►│ direct_messages  │
└─────────────┘         └──────────────────┘

┌─────────────┐         ┌──────────────────┐
│  profiles   │◄───────►│  notifications   │
└─────────────┘         └──────────────────┘
```

---

## 存储桶（Storage Buckets）

项目使用 Supabase Storage 存储文件：

1. **profile-images** - 用户头像
   - 路径格式: `{userId}/{timestamp}-{filename}`
   - 公开访问

2. **club-images** - 俱乐部图片
   - 路径格式: `{clubId}/{timestamp}-{filename}`
   - 公开访问

3. **activity-images** - 活动图片
   - 路径格式: `{activityId}/{timestamp}-{filename}`
   - 公开访问

---

## 安全策略（RLS - Row Level Security）

所有表都启用了行级安全策略：

### profiles
- ✅ 所有人可查看
- ✅ 用户可更新自己的资料

### clubs
- ✅ 所有人可查看
- ✅ 认证用户可创建
- ✅ 创建者可更新/删除

### activities
- ✅ 所有人可查看
- ✅ 认证用户可创建
- ✅ 组织者可更新/删除

### activity_participants
- ✅ 所有人可查看
- ✅ 用户可加入活动
- ✅ 用户可退出自己参与的活动

### saved_activities
- ✅ 用户只能查看自己的收藏
- ✅ 用户可收藏/取消收藏

---

## 索引优化

为提高查询性能，创建了以下索引：

```sql
-- 俱乐部成员关系
CREATE INDEX idx_club_memberships_club_id ON club_memberships(club_id);
CREATE INDEX idx_club_memberships_user_id ON club_memberships(user_id);

-- 活动
CREATE INDEX idx_activities_organizer ON activities(organizer_id);
CREATE INDEX idx_activities_club ON activities(club_id);
CREATE INDEX idx_activities_date_time ON activities(date_time);
CREATE INDEX idx_activities_type ON activities(activity_type);
CREATE INDEX idx_activities_status ON activities(status);

-- 活动参与者
CREATE INDEX idx_activity_participants_activity ON activity_participants(activity_id);
CREATE INDEX idx_activity_participants_user ON activity_participants(user_id);

-- 聊天消息
CREATE INDEX idx_chat_messages_club_id ON chat_messages(club_id);
CREATE INDEX idx_direct_messages_sender ON direct_messages(sender_id);
CREATE INDEX idx_direct_messages_receiver ON direct_messages(receiver_id);

-- 通知
CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(read_at);
```

---

## 触发器和函数

### 1. 自动更新俱乐部成员数量
```sql
CREATE FUNCTION update_club_member_count()
-- 当成员关系变化时，自动更新 clubs.member_count
```

### 2. 自动更新活动参与人数
```sql
CREATE FUNCTION update_activity_participant_count()
-- 当参与者变化时，自动更新 activities.current_participants
```

### 3. 自动创建用户资料
```sql
CREATE FUNCTION handle_new_user()
-- 当新用户注册时，自动在 profiles 表创建记录
```

### 4. 自动更新时间戳
```sql
CREATE FUNCTION update_updated_at_column()
-- 自动更新 updated_at 字段
```

---

## 数据统计

当前数据库设计支持：

- ✅ 无限用户
- ✅ 无限俱乐部
- ✅ 无限活动
- ✅ 实时聊天
- ✅ 用户关注系统
- ✅ 活动评价系统
- ✅ 文件上传
- ✅ 通知系统

**免费套餐限制**（Supabase）:
- 500MB 数据库存储
- 1GB 文件存储
- 50,000 月活跃用户
- 无限 API 请求

---

## 迁移文件清单

位于 `database/` 目录：

1. `schema.sql` - 基础表结构
2. `activities_schema.sql` - 活动系统
3. `saved_activities_schema.sql` - 收藏功能
4. `add_reviews_followers.sql` - 评价和关注
5. `add_chat_system.sql` - 聊天系统
6. `add_storage.sql` - 文件存储
7. `rls_policies.sql` - 安全策略
8. `seed.sql` - 测试数据（可选）

按顺序执行这些文件即可完成数据库初始化。
