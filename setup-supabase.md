# Supabase 快速配置指南

## 第一步：创建 Supabase 项目

1. 访问 https://supabase.com
2. 点击 "Start your project"
3. 使用 GitHub 或 Email 注册/登录
4. 点击 "New Project"
5. 填写项目信息：
   - **Name**: zenith-nest（或任意名称）
   - **Database Password**: 设置一个强密码（保存好！）
   - **Region**: 选择最近的区域（建议 Singapore 或 Tokyo）
   - **Pricing Plan**: Free（免费）
6. 点击 "Create new project"
7. 等待 2-3 分钟，项目初始化完成

## 第二步：获取 API 密钥

1. 在项目控制台，点击左侧菜单的 ⚙️ **Settings**
2. 选择 **API** 选项卡
3. 你会看到以下信息：

```
Project URL: https://xxxxxxxxxxxxx.supabase.co
anon public: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
service_role: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

4. 复制这三个值

## 第三步：配置环境变量

1. 打开项目根目录的 `.env` 文件
2. 替换以下内容：

```env
# 替换为你的实际值
VITE_SUPABASE_URL=https://你的项目ID.supabase.co
VITE_SUPABASE_ANON_KEY=你的anon_public密钥
SUPABASE_SERVICE_ROLE_KEY=你的service_role密钥
```

⚠️ **重要**: `service_role` 密钥非常敏感，不要提交到 Git！

## 第四步：运行数据库迁移

1. 在 Supabase 控制台，点击左侧菜单的 🗄️ **SQL Editor**
2. 点击 "+ New query"
3. 按顺序复制并执行以下文件的内容：

### 4.1 基础表结构
```sql
-- 复制 database/schema.sql 的全部内容
-- 粘贴到 SQL Editor
-- 点击 "Run" 按钮
```

### 4.2 活动系统
```sql
-- 复制 database/activities_schema.sql 的全部内容
-- 粘贴到 SQL Editor
-- 点击 "Run" 按钮
```

### 4.3 收藏功能
```sql
-- 复制 database/saved_activities_schema.sql 的全部内容
-- 粘贴到 SQL Editor
-- 点击 "Run" 按钮
```

### 4.4 评价和关注系统
```sql
-- 复制 database/add_reviews_followers.sql 的全部内容
-- 粘贴到 SQL Editor
-- 点击 "Run" 按钮
```

### 4.5 聊天系统
```sql
-- 复制 database/add_chat_system.sql 的全部内容
-- 粘贴到 SQL Editor
-- 点击 "Run" 按钮
```

### 4.6 文件存储配置
```sql
-- 复制 database/add_storage.sql 的全部内容
-- 粘贴到 SQL Editor
-- 点击 "Run" 按钮
```

### 4.7 安全策略
```sql
-- 复制 database/rls_policies.sql 的全部内容
-- 粘贴到 SQL Editor
-- 点击 "Run" 按钮
```

## 第五步：配置存储桶

1. 在 Supabase 控制台，点击左侧菜单的 📦 **Storage**
2. 点击 "Create a new bucket"
3. 创建以下三个存储桶：

### 5.1 用户头像存储
- **Name**: `profile-images`
- **Public bucket**: ✅ 勾选（公开访问）
- 点击 "Create bucket"

### 5.2 俱乐部图片存储
- **Name**: `club-images`
- **Public bucket**: ✅ 勾选（公开访问）
- 点击 "Create bucket"

### 5.3 活动图片存储
- **Name**: `activity-images`
- **Public bucket**: ✅ 勾选（公开访问）
- 点击 "Create bucket"

## 第六步：测试连接

1. 确保 `.env` 文件已保存
2. 重启开发服务器：

```bash
# 如果服务器正在运行，先停止（Ctrl+C）
npm run dev:fullstack
```

3. 检查控制台输出，应该看到：

```
✅ Database connection successful
✅ All required tables exist
🚀 Server running on port 3002
```

4. 打开浏览器访问 http://localhost:8080

## 第七步：创建测试用户

1. 在应用中注册一个测试账号
2. 检查 Supabase 控制台的 **Authentication** > **Users**
3. 应该能看到新创建的用户

## 完成！🎉

你的数据库已经配置完成，可以开始使用了。

---

## 故障排查

### 问题 1: "Database connection failed"

**解决方案**:
- 检查 `.env` 文件中的 URL 是否正确
- 确保 URL 以 `https://` 开头
- 确保没有多余的空格或引号

### 问题 2: "Invalid API key"

**解决方案**:
- 重新复制 API 密钥，确保完整
- 检查是否复制了正确的密钥（anon vs service_role）
- 确保密钥没有换行

### 问题 3: "Table does not exist"

**解决方案**:
- 确认所有 SQL 脚本都已执行
- 在 Supabase 控制台的 **Table Editor** 中检查表是否存在
- 重新运行迁移脚本

### 问题 4: "Storage bucket not found"

**解决方案**:
- 确认三个存储桶都已创建
- 检查存储桶名称是否正确（不能有大写字母）
- 确保存储桶设置为公开访问

---

## 下一步

配置完成后，你可以：

1. ✅ 创建用户账号
2. ✅ 创建俱乐部
3. ✅ 发布活动
4. ✅ 上传图片
5. ✅ 测试聊天功能

如果遇到任何问题，请查看：
- Supabase 控制台的 **Logs** 查看错误日志
- 浏览器控制台查看前端错误
- 服务器控制台查看后端错误
