# 修复Index.tsx中损坏的emoji字符

$filePath = "client/pages/Index.tsx"
$content = Get-Content $filePath -Raw -Encoding UTF8

# 修复所有损坏的emoji
$fixes = @{
    '�?' = '✓'
    '��' = '📍'
    '���?' = '🤝'
    '🧗‍��️' = '🧗‍♀️'
    '🏕�?' = '🏕️'
    '🏛�?' = '🏛️'
}

foreach ($broken in $fixes.Keys) {
    $fixed = $fixes[$broken]
    $content = $content -replace [regex]::Escape($broken), $fixed
    Write-Host "替换: $broken -> $fixed"
}

# 保存文件
$content | Out-File $filePath -Encoding UTF8 -NoNewline

Write-Host "修复完成！"