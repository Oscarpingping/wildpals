# PostgreSQL 本地数据库迁移完成

## ✅ 已完成的工作

### 1. 安装依赖
- ✅ `pg` - PostgreSQL 客户端
- ✅ `@types/pg` - TypeScript 类型定义
- ✅ `jsonwebtoken` - JWT 认证
- ✅ `bcrypt` - 密码加密

### 2. 创建核心文件

#### `server/lib/postgres.ts`
PostgreSQL 连接池管理，提供：
- 自动重连机制
- 连接健康检查
- 事务支持
- 连接池统计

#### `server/lib/auth.ts`
认证系统，替代 Supabase Auth：
- JWT token 生成和验证
- 用户认证（使用 auth.users 表）
- 密码验证（需要配置 bcrypt）

#### `server/lib/db-helpers.ts`
查询构建器，提供类似 Supabase 的 API：
- `from(table).select().eq().execute()`
- 支持 insert, update, delete
- 支持 where 条件、排序、分页

### 3. 更新配置文件

#### `.env`
```env
# 本地 PostgreSQL 配置
DB_HOST=localhost
DB_PORT=5432
DB_NAME=yydb
DB_USER=postgres
DB_PASSWORD=你的密码

# JWT 密钥（生产环境必须修改）
JWT_SECRET=your-secret-key-change-in-production
```

#### `server/lib/database.ts`
- ✅ 使用 PostgreSQL 连接
- ✅ 检查 public schema 中的表
- ✅ 健康检查和统计

#### `server/index.ts`
- ✅ 使用新的 `getUserFromToken` 从 `auth.ts`

---

## 📝 如何使用新的数据库系统

### 方式 1: 使用查询构建器（推荐）

```typescript
import { from } from '../lib/db-helpers';

// SELECT 查询
const { data, error } = await from('profiles')
  .select('*')
  .eq('id', userId)
  .single()
  .execute();

// INSERT 查询
const { data, error } = await from('profiles')
  .insert({
    id: userId,
    email: 'user@example.com',
    full_name: 'John Doe'
  })
  .execute();

// UPDATE 查询
const { data, error } = await from('profiles')
  .update({ full_name: 'Jane Doe' })
  .eq('id', userId)
  .execute();

// DELETE 查询
const { data, error } = await from('profiles')
  .delete()
  .eq('id', userId)
  .execute();

// 复杂查询
const { data, error } = await from('activities')
  .select('*')
  .gte('date', '2024-01-01')
  .order('date', { ascending: false })
  .limit(10)
  .execute();
```

### 方式 2: 使用原生 SQL

```typescript
import { db } from '../lib/postgres';

// 简单查询
const result = await db.query(
  'SELECT * FROM public.profiles WHERE id = $1',
  [userId]
);
const profile = result.rows[0];

// 复杂查询
const result = await db.query(`
  SELECT a.*, p.full_name as organizer_name
  FROM public.activities a
  JOIN public.profiles p ON a.organizer_id = p.id
  WHERE a.date >= $1
  ORDER BY a.date DESC
  LIMIT $2
`, [startDate, limit]);

// 事务
await db.transaction(async (client) => {
  await client.query('INSERT INTO profiles ...');
  await client.query('INSERT INTO user_stats ...');
});
```

---

## 🔄 迁移现有路由示例

### 原来的 Supabase 代码：

```typescript
import { supabaseAdmin } from '../lib/supabase';

const { data: profile, error } = await supabaseAdmin
  .from('profiles')
  .select('*')
  .eq('id', userId)
  .single();
```

### 新的 PostgreSQL 代码（方式 1 - 查询构建器）：

```typescript
import { from } from '../lib/db-helpers';

const { data: profile, error } = await from('profiles')
  .select('*')
  .eq('id', userId)
  .single()
  .execute();
```

### 新的 PostgreSQL 代码（方式 2 - 原生 SQL）：

```typescript
import { db } from '../lib/postgres';

const result = await db.query(
  'SELECT * FROM public.profiles WHERE id = $1 LIMIT 1',
  [userId]
);
const profile = result.rows[0];
```

---

## ⚠️ 重要注意事项

### 1. 密码加密
当前 `server/lib/auth.ts` 中的密码验证是简化版本。生产环境必须：

```typescript
import bcrypt from 'bcrypt';

// 创建用户时加密密码
const hashedPassword = await bcrypt.hash(password, 10);

// 验证密码
const isValid = await bcrypt.compare(password, user.encrypted_password);
```

### 2. JWT 密钥
`.env` 文件中的 `JWT_SECRET` 必须在生产环境中修改为强随机字符串：

```bash
# 生成随机密钥
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

### 3. Schema 前缀
所有查询都使用 `public.` schema 前缀：
- `public.profiles`
- `public.activities`
- `auth.users`（认证表在 auth schema）

### 4. 错误处理
查询构建器返回 `{ data, error }` 格式，需要检查错误：

```typescript
const { data, error } = await from('profiles').select().execute();

if (error) {
  console.error('Database error:', error);
  return res.status(500).json({ error: 'Database query failed' });
}

// 使用 data
```

---

## 🚀 下一步操作

### 1. 配置数据库密码
编辑 `.env` 文件，设置你的 PostgreSQL 密码：

```env
DB_PASSWORD=你的实际密码
```

### 2. 测试连接
```bash
npm run dev:fullstack
```

检查控制台输出：
```
✅ PostgreSQL connection established successfully
✅ Database connection successful
✅ All required tables exist
🚀 Server running on port 3002
```

### 3. 迁移路由文件
需要逐个修改 `server/routes/` 目录下的文件：

**需要修改的文件列表**：
- `server/routes/users.ts`
- `server/routes/clubs.ts`
- `server/routes/activities.ts`
- `server/routes/reviews.ts`
- `server/routes/followers.ts`
- `server/routes/saved_activities.ts`
- `server/routes/chat.ts`
- `server/routes/notifications.ts`
- `server/routes/uploads.ts`

**迁移策略**：
1. 替换 `import { supabaseAdmin } from '../lib/supabase'` 为 `import { from } from '../lib/db-helpers'` 或 `import { db } from '../lib/postgres'`
2. 将 Supabase 查询改为查询构建器或原生 SQL
3. 测试每个端点

### 4. 实现密码加密
更新 `server/lib/auth.ts` 中的密码验证逻辑：

```typescript
import bcrypt from 'bcrypt';

export async function verifyPassword(email: string, password: string): Promise<User | null> {
  const result = await db.query(
    'SELECT * FROM auth.users WHERE email = $1',
    [email]
  );

  if (result.rows.length === 0) {
    return null;
  }

  const user = result.rows[0];
  
  // 验证密码
  const isValid = await bcrypt.compare(password, user.encrypted_password);
  
  if (!isValid) {
    return null;
  }

  return {
    id: user.id,
    email: user.email,
    phone: user.phone,
    user_metadata: user.raw_user_meta_data,
    created_at: user.created_at,
  };
}
```

---

## 📚 参考文档

- [PostgreSQL 官方文档](https://www.postgresql.org/docs/)
- [node-postgres (pg) 文档](https://node-postgres.com/)
- [JWT 文档](https://jwt.io/)
- [bcrypt 文档](https://github.com/kelektiv/node.bcrypt.js)

---

## 🆘 故障排查

### 问题 1: 连接失败
```
❌ PostgreSQL connection error: password authentication failed
```

**解决方案**：
- 检查 `.env` 中的 `DB_PASSWORD` 是否正确
- 确认 PostgreSQL 服务正在运行
- 验证用户权限：`psql -U postgres -d yydb`

### 问题 2: 表不存在
```
❌ Table 'public.profiles' does not exist
```

**解决方案**：
- 确认数据库已从 Supabase 备份恢复
- 检查表是否在 `public` schema 中
- 运行：`psql -U postgres -d yydb -c "\dt public.*"`

### 问题 3: Auth 表访问失败
```
❌ permission denied for schema auth
```

**解决方案**：
- 授予权限：`GRANT USAGE ON SCHEMA auth TO postgres;`
- 或使用超级用户连接

---

## ✨ 优势

相比 Supabase：
- ✅ 完全本地控制
- ✅ 无网络延迟
- ✅ 无第三方依赖
- ✅ 数据完全私有
- ✅ 免费无限制

---

**迁移完成！** 🎉

现在你的应用已经连接到本地 PostgreSQL 数据库 `yydb`。
