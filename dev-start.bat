@echo off
chcp 65001 >nul
echo === 开发模式启动脚本 ===
echo.

echo 选择启动模式:
echo 1. 开发模式 - 前端 (热重载)
echo 2. 开发模式 - 后端服务器
echo 3. 开发模式 - 全栈 (前端+后端)
echo 4. 生产模式 - 构建并启动
echo 5. React Native 应用
echo.

set /p choice="请选择 (1-5): "

if "%choice%"=="1" goto dev_frontend
if "%choice%"=="2" goto dev_backend  
if "%choice%"=="3" goto dev_fullstack
if "%choice%"=="4" goto production
if "%choice%"=="5" goto react_native

echo 无效选择，请重新运行脚本
pause
exit /b 1

:dev_frontend
echo.
echo === 启动前端开发服务器 ===
echo 地址: http://localhost:5173
echo 按 Ctrl+C 停止
echo.
call npm run dev
goto end

:dev_backend
echo.
echo === 启动后端开发服务器 ===
echo 地址: http://localhost:3000
echo 按 Ctrl+C 停止
echo.
call npm run dev:server
goto end

:dev_fullstack
echo.
echo === 启动全栈开发服务器 ===
echo 前端: http://localhost:5173
echo 后端: http://localhost:3000
echo 按 Ctrl+C 停止
echo.
call npm run dev:fullstack
goto end

:production
echo.
echo === 生产模式构建和启动 ===
call build-and-start.bat
goto end

:react_native
echo.
echo === 启动React Native应用 ===
cd react-native
if not exist "node_modules" (
    echo 安装React Native依赖...
    call npm install
)
echo.
echo 启动Expo开发服务器...
echo 扫描二维码在手机上测试，或按 w 在浏览器中打开
echo.
call npm start
cd ..
goto end

:end
echo.
echo === 完成 ===
pause