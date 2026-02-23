# Node.js 环境修复脚本
# 请以管理员身份运行此脚本

Write-Host "=== Node.js 环境修复脚本 ===" -ForegroundColor Green
Write-Host "正在诊断问题..." -ForegroundColor Yellow

# 检查当前Node.js状态
Write-Host "`n1. 检查当前Node.js版本..." -ForegroundColor Cyan
try {
    $nodeVersion = node --version 2>$null
    Write-Host "Node.js版本: $nodeVersion" -ForegroundColor Green
} catch {
    Write-Host "Node.js未正确安装或配置有问题" -ForegroundColor Red
}

# 检查问题环境变量
Write-Host "`n2. 检查环境变量问题..." -ForegroundColor Cyan
$problemPaths = $env:PATH -split ';' | Where-Object {$_ -like "*lsna8*"}
if ($problemPaths) {
    Write-Host "发现问题路径:" -ForegroundColor Red
    $problemPaths | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
} else {
    Write-Host "PATH变量中未发现问题路径" -ForegroundColor Green
}

# 检查NVM_HOME
if ($env:NVM_HOME -like "*lsna8*") {
    Write-Host "发现问题的NVM_HOME: $env:NVM_HOME" -ForegroundColor Red
} else {
    Write-Host "NVM_HOME变量正常" -ForegroundColor Green
}

Write-Host "`n=== 开始修复 ===" -ForegroundColor Green

# 方案1: 清理环境变量
Write-Host "`n方案1: 清理环境变量" -ForegroundColor Yellow
$choice = Read-Host "是否清理问题环境变量? (y/n)"
if ($choice -eq 'y' -or $choice -eq 'Y') {
    try {
        # 清理用户环境变量中的问题路径
        $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
        if ($userPath) {
            $cleanPath = ($userPath -split ';' | Where-Object {$_ -notlike "*lsna8*"}) -join ';'
            [Environment]::SetEnvironmentVariable("Path", $cleanPath, "User")
            Write-Host "已清理用户PATH变量" -ForegroundColor Green
        }
        
        # 清理NVM_HOME
        $nvmHome = [Environment]::GetEnvironmentVariable("NVM_HOME", "User")
        if ($nvmHome -like "*lsna8*") {
            [Environment]::SetEnvironmentVariable("NVM_HOME", "", "User")
            Write-Host "已清理NVM_HOME变量" -ForegroundColor Green
        }
        
        Write-Host "环境变量清理完成，请重启PowerShell后测试" -ForegroundColor Green
    } catch {
        Write-Host "清理环境变量失败: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# 方案2: 下载并安装最新Node.js
Write-Host "`n方案2: 下载最新Node.js" -ForegroundColor Yellow
$choice = Read-Host "是否下载并安装最新Node.js? (y/n)"
if ($choice -eq 'y' -or $choice -eq 'Y') {
    try {
        Write-Host "正在下载Node.js LTS版本..." -ForegroundColor Cyan
        
        # 获取最新LTS版本信息
        $latestLTS = Invoke-RestMethod -Uri "https://nodejs.org/dist/index.json" | Where-Object {$_.lts} | Select-Object -First 1
        $version = $latestLTS.version
        $downloadUrl = "https://nodejs.org/dist/$version/node-$version-x64.msi"
        
        Write-Host "最新LTS版本: $version" -ForegroundColor Green
        Write-Host "下载地址: $downloadUrl" -ForegroundColor Cyan
        
        # 下载文件
        $downloadPath = "$env:TEMP\nodejs-installer.msi"
        Invoke-WebRequest -Uri $downloadUrl -OutFile $downloadPath -UseBasicParsing
        
        Write-Host "下载完成，正在安装..." -ForegroundColor Cyan
        
        # 静默安装
        Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$downloadPath`" /quiet /norestart" -Wait -Verb RunAs
        
        Write-Host "Node.js安装完成!" -ForegroundColor Green
        Write-Host "请重启PowerShell后测试" -ForegroundColor Yellow
        
        # 清理下载文件
        Remove-Item $downloadPath -Force -ErrorAction SilentlyContinue
        
    } catch {
        Write-Host "下载或安装失败: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "请手动访问 https://nodejs.org 下载安装" -ForegroundColor Yellow
    }
}

# 方案3: 创建便携版Node.js
Write-Host "`n方案3: 创建便携版Node.js" -ForegroundColor Yellow
$choice = Read-Host "是否创建便携版Node.js? (y/n)"
if ($choice -eq 'y' -or $choice -eq 'Y') {
    try {
        $portableDir = "C:\Tools\nodejs"
        Write-Host "正在创建便携版Node.js到: $portableDir" -ForegroundColor Cyan
        
        # 创建目录
        New-Item -ItemType Directory -Path $portableDir -Force | Out-Null
        
        # 获取最新版本
        $latestLTS = Invoke-RestMethod -Uri "https://nodejs.org/dist/index.json" | Where-Object {$_.lts} | Select-Object -First 1
        $version = $latestLTS.version
        $downloadUrl = "https://nodejs.org/dist/$version/node-$version-win-x64.zip"
        
        Write-Host "下载便携版: $version" -ForegroundColor Green
        
        # 下载zip文件
        $zipPath = "$env:TEMP\nodejs-portable.zip"
        Invoke-WebRequest -Uri $downloadUrl -OutFile $zipPath -UseBasicParsing
        
        # 解压
        Expand-Archive -Path $zipPath -DestinationPath $env:TEMP -Force
        $extractedDir = "$env:TEMP\node-$version-win-x64"
        
        # 复制文件
        Copy-Item -Path "$extractedDir\*" -Destination $portableDir -Recurse -Force
        
        # 添加到PATH
        $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
        if ($currentPath -notlike "*$portableDir*") {
            $newPath = "$currentPath;$portableDir"
            [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
            Write-Host "已添加到PATH变量" -ForegroundColor Green
        }
        
        Write-Host "便携版Node.js创建完成!" -ForegroundColor Green
        Write-Host "位置: $portableDir" -ForegroundColor Cyan
        
        # 清理临时文件
        Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
        Remove-Item $extractedDir -Recurse -Force -ErrorAction SilentlyContinue
        
    } catch {
        Write-Host "创建便携版失败: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "`n=== 修复完成 ===" -ForegroundColor Green
Write-Host "请执行以下步骤:" -ForegroundColor Yellow
Write-Host "1. 关闭当前PowerShell窗口" -ForegroundColor Cyan
Write-Host "2. 重新打开PowerShell" -ForegroundColor Cyan
Write-Host "3. 测试: node --version" -ForegroundColor Cyan
Write-Host "4. 测试: npm --version" -ForegroundColor Cyan
Write-Host "5. 如果正常，运行: cd react-native && npm install" -ForegroundColor Cyan

Read-Host "`n按Enter键退出"