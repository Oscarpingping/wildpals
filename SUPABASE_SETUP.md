# Supabase 数据库配置指南

## 步骤 1: 创建 Supabase 项目

1. 访问 https://supabase.com
2. 点击 "Start your project" 或 "New Project"
3. 登录/注册账号（支持 GitHub 登录）
4. 创建新组织（如果还没有）
5. 创建新项目：
   - 输入项目名称（例如：wildpals）
   - 设置数据库密码（请记住这个密码）
   - 选择区域（建议选择离你最近的区域）
   - 点击 "Create new project"

## 步骤 2: 获取 API 密钥

项目创建完成后（大约需要 1-2 分钟）：

1. 进入项目仪表板
2. 点击左侧菜单的 "Project Settings"（齿轮图标）
3. 点击 "API" 标签
4. 你会看到以下信息：

### 需要复制的密钥：

- **Project URL**: `https://xxxxx.supabase.co`
- **anon/public key**: 以 `eyJ` 开头的长字符串
- **service_role key**: 另一个以 `eyJ` 开头的长字符串（保密！）

## 步骤 3: 配置环境变量

打开项目根目录的 `.env` 文件，替换以下值：

```env
# 替换为你的实际值
VITE_SUPABASE_URL=https://xxxxx.supabase.co
VITE_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
SUPABASE_SERVICE_ROLE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

## 步骤 4: 创建数据库表

在 Supabase 仪表板中：

1. 点击左侧菜单的 "SQL Editor"
2. 点击 "New query"
3. 复制并执行以下 SQL 脚本来创建所需的表：

```sql
-- 用户配置表
CREATE TABLE IF NOT EXISTS profiles (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  email TEXT UNIQUE,
  full_name TEXT,
  university TEXT,
  bio TEXT,
  birthday DATE,
  gender TEXT,
  sports TEXT[],
  languages TEXT[],
  country TEXT,
  profession TEXT,
  location TEXT,
  gear TEXT[],
  profile_image TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 活动表
CREATE TABLE IF NOT EXISTS activities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT NOT NULL,
  type TEXT,
  date TIMESTAMP WITH TIME ZONE,
  location TEXT,
  meetup_location TEXT,
  max_participants INTEGER,
  special_comments TEXT,
  difficulty TEXT,
  organizer_id UUID REFERENCES profiles(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 关注关系表
CREATE TABLE IF NOT EXISTS follows (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  follower_id UUID REFERENCES profiles(id),
  following_id UUID REFERENCES profiles(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(follower_id, following_id)
);

-- 保存的活动表
CREATE TABLE IF NOT EXISTS saved_activities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES profiles(id),
  activity_id UUID REFERENCES activities(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, activity_id)
);

-- 启用行级安全 (RLS)
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE follows ENABLE ROW LEVEL SECURITY;
ALTER TABLE saved_activities ENABLE ROW LEVEL SECURITY;

-- 创建策略（允许所有操作，你可以根据需要调整）
CREATE POLICY "Enable read access for all users" ON profiles FOR SELECT USING (true);
CREATE POLICY "Enable insert for all users" ON profiles FOR INSERT WITH CHECK (true);
CREATE POLICY "Enable update for all users" ON profiles FOR UPDATE USING (true);

CREATE POLICY "Enable read access for all users" ON activities FOR SELECT USING (true);
CREATE POLICY "Enable insert for all users" ON activities FOR INSERT WITH CHECK (true);
CREATE POLICY "Enable update for all users" ON activities FOR UPDATE USING (true);

CREATE POLICY "Enable read access for all users" ON follows FOR SELECT USING (true);
CREATE POLICY "Enable insert for all users" ON follows FOR INSERT WITH CHECK (true);
CREATE POLICY "Enable delete for all users" ON follows FOR DELETE USING (true);

CREATE POLICY "Enable read access for all users" ON saved_activities FOR SELECT USING (true);
CREATE POLICY "Enable insert for all users" ON saved_activities FOR INSERT WITH CHECK (true);
CREATE POLICY "Enable delete for all users" ON saved_activities FOR DELETE USING (true);
```

4. 点击 "Run" 执行 SQL

## 步骤 5: 重启开发服务器

配置完成后，重启你的开发服务器：

```bash
# 停止当前服务器 (Ctrl+C)
# 然后重新启动
npm run dev:fullstack
```

## 验证配置

服务器启动后，你应该看到：
- ✅ "Supabase admin configured: true"
- ✅ "🔄 Initializing database connection..."
- ✅ "✅ Database initialized successfully"

而不是：
- ❌ "Supabase not configured"

## 故障排除

### 问题 1: "Supabase not configured"
- 检查 `.env` 文件中的值是否正确
- 确保没有多余的空格或引号
- 重启开发服务器

### 问题 2: "Database connection failed"
- 检查 Project URL 是否正确
- 检查 API keys 是否正确
- 确保 Supabase 项目状态为 "Active"

### 问题 3: "Permission denied"
- 检查 RLS 策略是否正确创建
- 确保使用了 service_role key（服务端）

## 可选：使用演示模式

如果暂时不想配置数据库，应用会自动使用演示模式（demo mode），使用模拟数据。这对于开发和测试很有用。

## 安全提示

⚠️ **重要**: 
- 不要将 `.env` 文件提交到 Git
- `SUPABASE_SERVICE_ROLE_KEY` 是敏感信息，只能在服务端使用
- 在生产环境中，使用环境变量而不是 `.env` 文件

## 更多资源

- Supabase 文档: https://supabase.com/docs
- Supabase JavaScript 客户端: https://supabase.com/docs/reference/javascript
- SQL 教程: https://supabase.com/docs/guides/database
