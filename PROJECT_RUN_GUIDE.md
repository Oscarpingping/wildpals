# 项目完整运行指南

这个项目包含三个独立的应用部分：

## 📦 项目结构

```
builder-zenith-nest/
├── client/              # React Web前端 (Vite + React Router 6)
├── server/              # Express后端API
├── react-native/        # React Native移动应用 (Expo)
├── shared/              # 前后端共享类型
└── public/              # 静态资源
```

## 🚀 运行方式

### 1️⃣ Web应用 (前端 + 后端)

这是主要的Web应用，使用Vite + Express。

#### 开发模式 (推荐)
```bash
# 在项目根目录
npm run dev
```
- 前端: http://localhost:5173 (Vite开发服务器，热重载)
- 后端: http://localhost:8080 (Express API)

#### 全栈开发模式
```bash
npm run dev:fullstack
```
同时启动前端和后端，自动热重载。

#### 生产模式
```bash
# 构建
npm run build

# 启动生产服务器
npm start
```
- 访问: http://localhost:3000

#### 使用脚本启动
```bash
# 交互式启动脚本
dev-start.bat

# 选项:
# 1 - 前端开发模式
# 2 - 后端开发模式
# 3 - 全栈开发模式 (推荐)
# 4 - 生产模式
# 5 - React Native
```

### 2️⃣ React Native移动应用

#### 前置要求
- Node.js已安装
- 手机上安装Expo Go应用
  - iOS: App Store搜索 "Expo Go"
  - Android: Google Play搜索 "Expo Go"

#### 安装依赖 (首次运行)
```bash
cd react-native

# 以管理员身份运行
install-with-legacy.bat
```

#### 启动开发服务器
```bash
cd react-native

# 方法1: 使用脚本
start-expo.bat

# 方法2: 手动启动
npm start
# 或
npx expo start --clear
```

#### 在手机上运行
1. 启动成功后，终端会显示二维码
2. **iOS**: 用相机扫码 → 点击通知打开Expo Go
3. **Android**: 打开Expo Go → 点击"Scan QR Code" → 扫码

#### 其他运行方式
- **浏览器**: 启动后按 `w` 键
- **Android模拟器**: 按 `a` 键
- **iOS模拟器**: 按 `i` 键 (仅Mac)

#### 网络问题解决
如果扫码后无法连接:
```bash
# 使用隧道模式 (不依赖本地网络)
npx expo start --tunnel
```

## 🔧 常见问题

### Web应用问题

#### 端口被占用
```bash
# 修改端口 (在vite.config.ts中)
server: {
  port: 5174  // 改为其他端口
}
```

#### 构建失败
```bash
# 清理并重新构建
rmdir /s /q dist
npm run build
```

### React Native问题

#### 依赖冲突
```bash
cd react-native
install-with-legacy.bat  # 使用--legacy-peer-deps安装
```

#### 缓存问题
```bash
npx expo start --clear  # 清理缓存启动
```

#### SDK版本不兼容
- 确保Expo Go应用是最新版本
- 当前项目使用SDK 53

#### 资源文件缺失
已修复，assets目录包含:
- icon.svg - 应用图标
- splash.svg - 启动画面

## 📋 快速启动清单

### 首次运行Web应用
```bash
# 1. 安装依赖
npm install

# 2. 启动开发服务器
npm run dev:fullstack

# 3. 访问
# 前端: http://localhost:5173
# 后端: http://localhost:8080
```

### 首次运行React Native
```bash
# 1. 进入目录
cd react-native

# 2. 安装依赖 (以管理员身份)
install-with-legacy.bat

# 3. 启动
npm start

# 4. 扫码运行
# iOS: 相机扫码
# Android: Expo Go扫码
```

## 🎯 开发工作流

### Web开发
1. 运行 `npm run dev:fullstack`
2. 修改 `client/` 中的代码 → 自动热重载
3. 修改 `server/` 中的代码 → 自动重启
4. API路由在 `server/routes/`
5. 前端页面在 `client/pages/`

### React Native开发
1. 运行 `cd react-native && npm start`
2. 扫码在手机上查看
3. 修改代码 → 自动刷新
4. 摇晃设备打开开发菜单

## 🌐 部署

### Web应用
```bash
# 构建
npm run build

# 部署到Netlify (推荐)
# 已预配置netlify.toml
```

### React Native
```bash
# 构建Android
npm run build:android

# 构建iOS
npm run build:ios
```

## 📱 项目特性

### Web应用
- ✅ React 18 + TypeScript
- ✅ Vite开发服务器 (快速热重载)
- ✅ React Router 6 (SPA路由)
- ✅ TailwindCSS 3 (样式)
- ✅ Express后端API
- ✅ 共享类型系统

### React Native应用
- ✅ Expo SDK 53
- ✅ React Navigation (Tab + Stack)
- ✅ TypeScript支持
- ✅ 认证流程
- ✅ 主要功能屏幕
- ✅ 本地存储 (AsyncStorage)

## 🔗 相关文档

- Web应用架构: AGENTS.md
- React Native指南: react-native/README.md
- Expo扫码指南: expo-guide.md
- API文档: API_DOCUMENTATION.md

## 💡 提示

1. **开发时使用全栈模式**: `npm run dev:fullstack`
2. **React Native网络问题**: 使用隧道模式 `npx expo start --tunnel`
3. **依赖问题**: 以管理员身份运行安装脚本
4. **端口冲突**: 修改vite.config.ts中的端口配置