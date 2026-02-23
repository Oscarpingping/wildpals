# 🚀 快速启动指南

## ✅ 已修复的问题

1. ✅ Node.js环境问题 - 已解决
2. ✅ SWC native binding错误 - 切换到esbuild
3. ✅ ActivityCard重复声明 - 已重命名为LocalActivityCard
4. ✅ React Native依赖冲突 - 使用--legacy-peer-deps
5. ✅ Expo SDK版本不兼容 - 升级到SDK 53
6. ✅ 资源文件缺失 - 创建了icon.svg和splash.svg

## 🎯 现在可以运行了！

### Web应用 (主应用)

```bash
# 全栈开发模式 (推荐)
npm run dev:fullstack
```

访问:
- 前端: http://localhost:8080
- 后端API: http://localhost:3002/api

### React Native移动应用

```bash
# 1. 进入目录
cd react-native

# 2. 首次安装依赖 (以管理员身份)
install-with-legacy.bat

# 3. 启动
npm start

# 4. 扫码运行
# iOS: 相机扫码
# Android: Expo Go扫码
```

## 📱 一键启动

```bash
START.bat
```

选择你想要启动的应用即可！

## 🔧 技术栈

### Web应用
- React 18 + TypeScript
- Vite (使用esbuild)
- React Router 6
- TailwindCSS 3
- Express后端

### React Native
- Expo SDK 53
- React Navigation
- TypeScript
- AsyncStorage

## 🎉 开始开发

Web应用已经在运行，你可以：
1. 访问 http://localhost:8080 查看前端
2. 修改 `client/` 中的代码 → 自动热重载
3. 修改 `server/` 中的代码 → 自动重启
4. API路由在 `server/routes/`

React Native应用：
1. 运行 `cd react-native && npm start`
2. 扫码在手机上查看
3. 修改代码 → 自动刷新

祝开发愉快！🎊