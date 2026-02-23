@echo off
chcp 65001 >nul
echo === 修复 SWC Native Binding 问题 ===
echo.

echo 问题: @swc/core native binding 加载失败
echo 这通常是由于二进制文件损坏或不兼容导致的
echo.

echo 解决方案1: 重新安装 @swc/core
echo ----------------------------------------
set /p choice1="是否尝试重新安装 @swc/core? (y/n): "
if /i "%choice1%"=="y" (
    echo 正在删除 @swc/core...
    call npm uninstall @swc/core
    
    echo 正在重新安装 @swc/core...
    call npm install @swc/core --save-dev
    
    echo 正在重建 native bindings...
    call npm rebuild @swc/core
    
    echo [完成] 尝试运行: npm run dev
    echo.
)

echo 解决方案2: 清理并重新安装所有依赖
echo ----------------------------------------
set /p choice2="是否清理并重新安装所有依赖? (y/n): "
if /i "%choice2%"=="y" (
    echo 正在删除 node_modules...
    if exist "node_modules" rmdir /s /q node_modules
    
    echo 正在删除 package-lock.json...
    if exist "package-lock.json" del package-lock.json
    
    echo 正在重新安装依赖...
    call npm install
    
    echo [完成] 尝试运行: npm run dev
    echo.
)

echo 解决方案3: 使用 esbuild 替代 SWC (修改配置)
echo ----------------------------------------
set /p choice3="是否切换到 esbuild? (y/n): "
if /i "%choice3%"=="y" (
    echo 正在修改 vite.config.ts 使用 esbuild...
    echo 需要手动修改配置文件
    echo.
    echo 请将 vite.config.ts 中的:
    echo   @vitejs/plugin-react-swc
    echo 改为:
    echo   @vitejs/plugin-react
    echo.
    echo 然后运行:
    echo   npm uninstall @vitejs/plugin-react-swc
    echo   npm install @vitejs/plugin-react --save-dev
    echo.
)

echo.
echo === 修复完成 ===
echo.
echo 如果问题仍然存在，请尝试:
echo 1. 重启电脑
echo 2. 以管理员身份运行
echo 3. 检查 Node.js 版本 (推荐 v18 或 v20)
echo.
pause