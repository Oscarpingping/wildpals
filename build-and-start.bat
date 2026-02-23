@echo off
chcp 65001 >nul
echo === 项目构建和启动脚本 ===
echo.

echo 当前目录: %CD%
echo.

echo 1. 检查依赖是否已安装...
if not exist "node_modules" (
    echo [信息] 未找到node_modules，正在安装依赖...
    call npm install
    if %errorLevel% neq 0 (
        echo [错误] 依赖安装失败
        pause
        exit /b 1
    )
) else (
    echo [OK] 依赖已安装
)

echo.
echo 2. 清理旧的构建文件...
if exist "dist" (
    echo 删除旧的dist目录...
    rmdir /s /q dist
)

echo.
echo 3. 构建客户端 (前端)...
echo 正在运行: npm run build:client
call npm run build:client

if %errorLevel__ neq 0 (
    echo [错误] 客户端构建失败
    pause
    exit /b 1
)

echo [OK] 客户端构建完成

echo.
echo 4. 构建服务器 (后端)...
echo 正在运行: npm run build:server
call npm run build:server

if %errorLevel__ neq 0 (
    echo [错误] 服务器构建失败
    pause
    exit /b 1
)

echo [OK] 服务器构建完成

echo.
echo 5. 检查构建结果...
if exist "dist\server\node-build.mjs" (
    echo [OK] 服务器构建文件存在: dist\server\node-build.mjs
) else (
    echo [错误] 服务器构建文件不存在
    echo 请检查构建过程是否有错误
    pause
    exit /b 1
)

if exist "dist\spa\index.html" (
    echo [OK] 客户端构建文件存在: dist\spa\index.html
) else (
    echo [错误] 客户端构建文件不存在
    echo 请检查构建过程是否有错误
    pause
    exit /b 1
)

echo.
echo 6. 启动服务器...
echo 正在运行: npm start
echo.
echo 服务器将在以下地址启动:
echo   - 前端: http://localhost:3000
echo   - API: http://localhost:3000/api
echo.
echo 按 Ctrl+C 停止服务器
echo.

call npm start

echo.
echo === 服务器已停止 ===
pause