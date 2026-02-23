@echo off
chcp 65001 >nul
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║         WildPals 项目启动器                                ║
echo ╚════════════════════════════════════════════════════════════╝
echo.

echo 请选择要启动的应用:
echo.
echo 【Web应用】
echo   1. 开发模式 - 前端 (Vite热重载)
echo   2. 开发模式 - 后端 (Express API)
echo   3. 开发模式 - 全栈 (前端+后端) ⭐推荐
echo   4. 生产模式 - 构建并启动
echo.
echo 【移动应用】
echo   5. React Native - 首次安装依赖
echo   6. React Native - 启动Expo (扫码运行)
echo.
echo 【其他】
echo   7. 查看完整运行指南
echo   8. 退出
echo.

set /p choice="请输入选项 (1-8): "

if "%choice%"=="1" goto web_frontend
if "%choice%"=="2" goto web_backend
if "%choice%"=="3" goto web_fullstack
if "%choice%"=="4" goto web_production
if "%choice%"=="5" goto rn_install
if "%choice%"=="6" goto rn_start
if "%choice%"=="7" goto show_guide
if "%choice%"=="8" goto exit
goto invalid

:web_frontend
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║  启动 Web 前端开发服务器                                   ║
echo ╚════════════════════════════════════════════════════════════╝
echo.
echo 地址: http://localhost:5173
echo 特性: 热重载、快速刷新
echo 按 Ctrl+C 停止
echo.
call npm run dev
goto end

:web_backend
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║  启动 Express 后端服务器                                   ║
echo ╚════════════════════════════════════════════════════════════╝
echo.
echo 地址: http://localhost:8080
echo API: http://localhost:8080/api
echo 按 Ctrl+C 停止
echo.
call npm run dev:server
goto end

:web_fullstack
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║  启动 全栈开发服务器 (推荐)                               ║
echo ╚════════════════════════════════════════════════════════════╝
echo.
echo 前端: http://localhost:5173
echo 后端: http://localhost:8080
echo 特性: 前后端同时热重载
echo 按 Ctrl+C 停止
echo.
call npm run dev:fullstack
goto end

:web_production
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║  生产模式构建和启动                                        ║
echo ╚════════════════════════════════════════════════════════════╝
echo.
echo 正在构建...
call npm run build
if %errorLevel% neq 0 (
    echo [错误] 构建失败
    pause
    goto menu
)
echo.
echo 构建完成! 正在启动生产服务器...
echo 地址: http://localhost:3000
echo.
call npm start
goto end

:rn_install
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║  React Native - 安装依赖                                   ║
echo ╚════════════════════════════════════════════════════════════╝
echo.
echo 注意: 需要管理员权限
echo.
cd react-native
call install-with-legacy.bat
cd ..
echo.
echo 安装完成! 现在可以选择选项6启动应用
pause
goto menu

:rn_start
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║  React Native - 启动 Expo                                  ║
echo ╚════════════════════════════════════════════════════════════╝
echo.
echo 📱 扫码说明:
echo   iOS: 用相机扫码 → 点击通知
echo   Android: 打开Expo Go → 扫码
echo.
echo 🌐 其他选项:
echo   按 w - 浏览器打开
echo   按 a - Android模拟器
echo   按 i - iOS模拟器 (仅Mac)
echo.
cd react-native
if not exist "node_modules" (
    echo [警告] 未检测到依赖，请先运行选项5安装依赖
    pause
    cd ..
    goto menu
)
call npm start
cd ..
goto end

:show_guide
cls
echo ╔════════════════════════════════════════════════════════════╗
echo ║  完整运行指南                                              ║
echo ╚════════════════════════════════════════════════════════════╝
echo.
type PROJECT_RUN_GUIDE.md
echo.
pause
goto menu

:invalid
echo.
echo [错误] 无效选项，请重新选择
timeout /t 2 >nul
goto menu

:menu
cls
goto :eof

:end
echo.
echo ════════════════════════════════════════════════════════════
echo 应用已停止
pause
goto menu

:exit
echo.
echo 再见!
timeout /t 1 >nul
exit