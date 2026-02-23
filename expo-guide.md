# Expo Go 扫码运行指南

## 📱 第一步：下载Expo Go应用

### iOS设备
1. 打开App Store
2. 搜索 "Expo Go"
3. 下载并安装

### Android设备
1. 打开Google Play商店
2. 搜索 "Expo Go"
3. 下载并安装

## 🚀 第二步：启动React Native项目

### 方法1：使用脚本启动
```cmd
# 以管理员身份运行
dev-start.bat
```
选择选项5 (React Native应用)

### 方法2：手动启动
```cmd
# 进入React Native目录
cd react-native

# 启动Expo开发服务器
npm start
# 或
expo start
```

## 📲 第三步：扫码连接

启动成功后，你会看到：

```
Metro waiting on exp://192.168.1.100:8081
› Scan the QR code above with Expo Go (Android) or the Camera app (iOS)

┌──────────────────────────────────────────────────────────────────┐
│                                                                  │
│   ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████   │
│   ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████   │
│   ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████   │
│   ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████ ████   │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘

› Press a │ open Android
› Press i │ open iOS simulator
› Press w │ open web

› Press r │ reload app
› Press m │ toggle menu
› Press ? │ show all commands
```

### iOS设备扫码
1. 打开iPhone/iPad的**相机应用**
2. 对准终端中的二维码
3. 点击弹出的通知打开Expo Go

### Android设备扫码
1. 打开**Expo Go应用**
2. 点击"Scan QR Code"
3. 对准终端中的二维码扫描

## 🔧 常见问题和解决方案

### 问题1：扫码后无法连接
**原因**：设备和电脑不在同一网络
**解决**：
- 确保手机和电脑连接同一WiFi
- 关闭电脑防火墙或添加例外
- 尝试使用隧道模式：`expo start --tunnel`

### 问题2：二维码不显示
**解决**：
```cmd
# 清理缓存重新启动
expo start --clear
```

### 问题3：应用加载失败
**解决**：
```cmd
# 重新安装依赖
cd react-native
rmdir /s /q node_modules
npm install
npm start
```

### 问题4：网络连接问题
**使用隧道模式**：
```cmd
expo start --tunnel
```
这会创建一个公网隧道，不依赖本地网络

## 🌐 其他运行方式

### 在浏览器中运行
启动后按 `w` 键，会在浏览器中打开应用

### 在模拟器中运行
- **Android模拟器**：按 `a` 键
- **iOS模拟器**：按 `i` 键 (仅Mac)

## 📋 完整操作流程

1. **准备设备**
   - 下载Expo Go应用
   - 连接同一WiFi网络

2. **启动项目**
   ```cmd
   cd react-native
   npm start
   ```

3. **扫码连接**
   - iOS：用相机扫码
   - Android：用Expo Go扫码

4. **开始开发**
   - 修改代码会自动刷新
   - 摇晃设备打开开发菜单

## 🎯 开发技巧

### 热重载
- 保存文件后应用会自动刷新
- 按 `r` 键手动刷新

### 开发菜单
- 摇晃设备打开菜单
- 或按 `m` 键在终端中打开

### 调试
- 在开发菜单中选择"Debug"
- 在浏览器中查看控制台日志

## 🚨 注意事项

1. **网络要求**：设备和电脑必须在同一网络
2. **防火墙**：可能需要关闭防火墙或添加例外
3. **Expo版本**：确保使用兼容的Expo SDK版本
4. **设备兼容性**：某些功能可能在Expo Go中受限

## 📞 如果还有问题

1. 重启Expo开发服务器
2. 重启Expo Go应用
3. 检查网络连接
4. 尝试隧道模式：`expo start --tunnel`
5. 查看终端错误信息