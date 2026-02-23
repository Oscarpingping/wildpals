@echo off
chcp 65001 >nul
echo === React Native 依赖修复脚本 ===
echo.

:: 检查是否在react-native目录
if not exist "package.json" (
    echo [错误] 请在react-native目录中运行此脚本
    echo 当前目录: %CD%
    pause
    exit /b 1
)

echo 当前目录: %CD%
echo.

echo 1. 清理现有依赖...
if exist "node_modules" (
    echo 删除 node_modules 目录...
    rmdir /s /q node_modules
)

if exist "package-lock.json" (
    echo 删除 package-lock.json...
    del package-lock.json
)

echo.
echo 2. 安装基础依赖...
call npm install

if %errorLevel% neq 0 (
    echo [错误] 基础依赖安装失败
    goto error_handling
)

echo.
echo 3. 安装缺失的React Native CLI依赖...
call npm install @react-native-community/cli-server-api
call npm install @react-native-community/cli-platform-android
call npm install @react-native-community/cli-platform-ios

echo.
echo 4. 安装AsyncStorage (项目需要)...
call npm install @react-native-async-storage/async-storage

echo.
echo 5. 安装Expo相关依赖...
call npm install expo-linear-gradient
call npm install expo-image
call npm install expo-font
call npm install @expo/vector-icons

echo.
echo 6. 验证安装...
echo 检查关键包是否安装成功:

call npm list react-native --depth=0
call npm list expo --depth=0
call npm list @react-native-community/cli-server-api --depth=0

echo.
echo 7. 尝试启动项目...
echo 正在启动Expo开发服务器...
call npm start

goto end

:error_handling
echo.
echo === 错误处理 ===
echo 如果安装失败，请尝试以下方法:
echo.
echo 方法1: 使用yarn (如果已安装)
echo   yarn install
echo   yarn add @react-native-community/cli-server-api
echo   yarn start
echo.
echo 方法2: 清理npm缓存
echo   npm cache clean --force
echo   npm install
echo.
echo 方法3: 使用在线开发环境
echo   访问: https://snack.expo.dev
echo   上传项目文件进行在线开发
echo.

:end
echo.
echo === 完成 ===
pause