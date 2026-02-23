# 路由迁移示例

本文档展示如何将使用 Supabase 的路由迁移到本地 PostgreSQL。

---

## 示例 1: 简单的 SELECT 查询

### 原代码（Supabase）

```typescript
import { supabaseAdmin } from "../lib/supabase";

export const handleGetUserProfile = async (req: any, res: any) => {
  const userId = req.params.id;

  const { data: profile, error: profileError } = await supabaseAdmin
    .from("profiles")
    .select("*")
    .eq("id", userId)
    .single();

  if (profileError) {
    return res.status(404).json({ error: "Profile not found" });
  }

  res.json({ success: true, data: profile });
};
```

### 新代码（PostgreSQL - 方式 1: 查询构建器）

```typescript
import { from } from "../lib/db-helpers";

export const handleGetUserProfile = async (req: any, res: any) => {
  const userId = req.params.id;

  const { data: profile, error: profileError } = await from("profiles")
    .select("*")
    .eq("id", userId)
    .single()
    .execute();

  if (profileError) {
    return res.status(404).json({ error: "Profile not found" });
  }

  res.json({ success: true, data: profile });
};
```

### 新代码（PostgreSQL - 方式 2: 原生 SQL）

```typescript
import { db } from "../lib/postgres";

export const handleGetUserProfile = async (req: any, res: any) => {
  const userId = req.params.id;

  try {
    const result = await db.query(
      "SELECT * FROM public.profiles WHERE id = $1 LIMIT 1",
      [userId]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ error: "Profile not found" });
    }

    res.json({ success: true, data: result.rows[0] });
  } catch (error) {
    console.error("Database error:", error);
    res.status(500).json({ error: "Database query failed" });
  }
};
```

---

## 示例 2: INSERT 查询

### 原代码（Supabase）

```typescript
const { data: newProfile, error } = await supabaseAdmin
  .from("profiles")
  .insert({
    id: userId,
    email: validatedData.email,
    full_name: validatedData.full_name,
  })
  .select("*")
  .single();
```

### 新代码（查询构建器）

```typescript
const { data: newProfile, error } = await from("profiles")
  .insert({
    id: userId,
    email: validatedData.email,
    full_name: validatedData.full_name,
  })
  .execute();

// 注意：insert 返回数组，需要取第一个元素
const profile = newProfile ? newProfile[0] : null;
```

### 新代码（原生 SQL）

```typescript
const result = await db.query(
  `INSERT INTO public.profiles (id, email, full_name) 
   VALUES ($1, $2, $3) 
   RETURNING *`,
  [userId, validatedData.email, validatedData.full_name]
);

const newProfile = result.rows[0];
```

---

## 示例 3: UPDATE 查询

### 原代码（Supabase）

```typescript
const { data: updatedProfile, error: updateError } = await supabaseAdmin
  .from("profiles")
  .update({
    full_name: validatedData.full_name,
    bio: validatedData.bio,
  })
  .eq("id", userId)
  .select("*")
  .single();
```

### 新代码（查询构建器）

```typescript
const { data: updatedProfile, error: updateError } = await from("profiles")
  .update({
    full_name: validatedData.full_name,
    bio: validatedData.bio,
  })
  .eq("id", userId)
  .execute();

// update 返回数组，需要取第一个元素
const profile = updatedProfile ? updatedProfile[0] : null;
```

### 新代码（原生 SQL）

```typescript
const result = await db.query(
  `UPDATE public.profiles 
   SET full_name = $1, bio = $2, updated_at = NOW()
   WHERE id = $3 
   RETURNING *`,
  [validatedData.full_name, validatedData.bio, userId]
);

const updatedProfile = result.rows[0];
```

---

## 示例 4: 复杂查询（JOIN）

### 原代码（Supabase）

```typescript
const { data: activities, error } = await supabaseAdmin
  .from("activities")
  .select(`
    *,
    organizer:profiles!organizer_id(id, full_name, email),
    club:clubs(id, name)
  `)
  .gte("date", startDate)
  .order("date", { ascending: false })
  .limit(10);
```

### 新代码（原生 SQL - 推荐）

```typescript
const result = await db.query(
  `SELECT 
    a.*,
    json_build_object(
      'id', p.id,
      'full_name', p.full_name,
      'email', p.email
    ) as organizer,
    json_build_object(
      'id', c.id,
      'name', c.name
    ) as club
   FROM public.activities a
   LEFT JOIN public.profiles p ON a.organizer_id = p.id
   LEFT JOIN public.clubs c ON a.club_id = c.id
   WHERE a.date >= $1
   ORDER BY a.date DESC
   LIMIT $2`,
  [startDate, 10]
);

const activities = result.rows;
```

---

## 示例 5: DELETE 查询

### 原代码（Supabase）

```typescript
const { error } = await supabaseAdmin
  .from("activities")
  .delete()
  .eq("id", activityId)
  .eq("organizer_id", userId);
```

### 新代码（查询构建器）

```typescript
const { error } = await from("activities")
  .delete()
  .eq("id", activityId)
  .eq("organizer_id", userId)
  .execute();
```

### 新代码（原生 SQL）

```typescript
const result = await db.query(
  `DELETE FROM public.activities 
   WHERE id = $1 AND organizer_id = $2 
   RETURNING *`,
  [activityId, userId]
);

if (result.rows.length === 0) {
  return res.status(404).json({ error: "Activity not found or unauthorized" });
}
```

---

## 示例 6: 事务处理

### 原代码（Supabase - 不支持事务）

```typescript
// Supabase 不直接支持事务，需要分步处理
const { data: profile } = await supabaseAdmin
  .from("profiles")
  .insert(profileData)
  .select()
  .single();

const { data: stats } = await supabaseAdmin
  .from("user_stats")
  .insert({ user_id: profile.id })
  .select()
  .single();
```

### 新代码（PostgreSQL 事务）

```typescript
import { db } from "../lib/postgres";

try {
  await db.transaction(async (client) => {
    // 插入 profile
    const profileResult = await client.query(
      `INSERT INTO public.profiles (id, email, full_name) 
       VALUES ($1, $2, $3) 
       RETURNING *`,
      [userId, email, fullName]
    );
    const profile = profileResult.rows[0];

    // 插入 user_stats
    await client.query(
      `INSERT INTO public.user_stats (user_id) 
       VALUES ($1)`,
      [profile.id]
    );

    // 插入 user_accounts
    await client.query(
      `INSERT INTO public.user_accounts (user_id) 
       VALUES ($1)`,
      [profile.id]
    );
  });

  res.json({ success: true, message: "User created successfully" });
} catch (error) {
  console.error("Transaction failed:", error);
  res.status(500).json({ error: "Failed to create user" });
}
```

---

## 示例 7: 认证相关

### 原代码（Supabase Auth）

```typescript
import { supabaseAdmin } from "../lib/supabase";

// 创建用户
const { data: authData, error: authError } = await supabaseAdmin.auth.admin.createUser({
  email: validatedData.email,
  password: validatedData.password,
});

// 获取用户
const { data: { user }, error } = await supabaseAdmin.auth.getUser(token);
```

### 新代码（本地认证）

```typescript
import { createUser, getUserFromToken, generateToken } from "../lib/auth";
import bcrypt from "bcrypt";

// 创建用户
const hashedPassword = await bcrypt.hash(validatedData.password, 10);
const result = await db.query(
  `INSERT INTO auth.users (email, encrypted_password, raw_user_meta_data, created_at, updated_at)
   VALUES ($1, $2, $3, NOW(), NOW())
   RETURNING id, email, created_at`,
  [validatedData.email, hashedPassword, JSON.stringify({})]
);
const authData = result.rows[0];

// 生成 token
const token = generateToken(authData.id, authData.email);

// 获取用户（从 token）
const user = await getUserFromToken(`Bearer ${token}`);
```

---

## 示例 8: 文件上传（Storage）

### 原代码（Supabase Storage）

```typescript
const { data, error } = await supabaseAdmin.storage
  .from('profile-images')
  .upload(fileName, fileBuffer, {
    contentType: mimeType,
  });

const { data: urlData } = supabaseAdmin.storage
  .from('profile-images')
  .getPublicUrl(fileName);
```

### 新代码（本地文件系统）

```typescript
import fs from 'fs/promises';
import path from 'path';

// 上传文件到本地
const uploadDir = path.join(process.cwd(), 'uploads', 'profile-images');
await fs.mkdir(uploadDir, { recursive: true });

const filePath = path.join(uploadDir, fileName);
await fs.writeFile(filePath, fileBuffer);

// 生成公开 URL
const publicUrl = `/uploads/profile-images/${fileName}`;

// 需要在 Express 中添加静态文件服务
// app.use('/uploads', express.static(path.join(process.cwd(), 'uploads')));
```

---

## 迁移检查清单

对于每个路由文件：

- [ ] 替换 `import { supabaseAdmin } from '../lib/supabase'`
- [ ] 选择使用查询构建器或原生 SQL
- [ ] 更新所有数据库查询
- [ ] 处理错误返回格式（查询构建器返回 `{ data, error }`）
- [ ] 测试所有端点
- [ ] 更新认证相关代码
- [ ] 处理文件上传（如果有）
- [ ] 添加事务支持（如果需要）

---

## 常见问题

### Q: 查询构建器 vs 原生 SQL，应该用哪个？

**A:** 
- **简单查询**：使用查询构建器，代码更简洁
- **复杂查询（JOIN、子查询）**：使用原生 SQL，更灵活
- **事务**：必须使用原生 SQL

### Q: 如何处理 Supabase 的嵌套查询？

**A:** 使用 PostgreSQL 的 `json_build_object()` 或多次查询：

```typescript
// 方式 1: JSON 聚合
const result = await db.query(`
  SELECT 
    a.*,
    json_build_object('id', p.id, 'name', p.full_name) as organizer
  FROM activities a
  JOIN profiles p ON a.organizer_id = p.id
`);

// 方式 2: 分步查询
const activities = await from('activities').select().execute();
for (const activity of activities.data) {
  const organizer = await from('profiles')
    .select()
    .eq('id', activity.organizer_id)
    .single()
    .execute();
  activity.organizer = organizer.data;
}
```

### Q: 如何处理 RLS（Row Level Security）？

**A:** 在应用层实现权限检查：

```typescript
// 检查用户是否有权限
if (activity.organizer_id !== req.user.id) {
  return res.status(403).json({ error: 'Unauthorized' });
}

// 或在查询中添加条件
const { data } = await from('activities')
  .select()
  .eq('id', activityId)
  .eq('organizer_id', req.user.id)
  .single()
  .execute();
```

---

## 下一步

1. 从简单的路由开始迁移（如 `health.ts`）
2. 逐步迁移复杂路由
3. 每迁移一个文件就测试一次
4. 更新前端代码（如果 API 响应格式有变化）
5. 完成所有迁移后，删除 `server/lib/supabase.ts`
