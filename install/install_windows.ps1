# Conapro ModLoader 安装（Windows / Wine）
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$mkxp = Join-Path $root "mkxp.json"
$mod  = Join-Path $root "mod_script.rb"

if (-not (Test-Path $mkxp)) { Write-Host "找不到 mkxp.json，请把本脚本放在游戏根目录"; exit 1 }
if (-not (Test-Path $mod))  { Write-Host "找不到 mod_script.rb，请把它放在本脚本旁边"; exit 1 }

$json = Get-Content $mkxp -Raw -Encoding UTF8 | ConvertFrom-Json
$list = @($json.preloadScript)
if ($list -notcontains "mod_script.rb") {
    $list += "mod_script.rb"
    $json.preloadScript = $list
    $text = $json | ConvertTo-Json -Depth 20
    [IO.File]::WriteAllText($mkxp, $text, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "已把 mod_script.rb 加入 mkxp.json 的 preloadScript"
} else {
    Write-Host "preloadScript 里已有 mod_script.rb"
}
if (-not (Test-Path (Join-Path $root "Mods"))) {
    New-Item -ItemType Directory -Path (Join-Path $root "Mods") | Out-Null
}
Write-Host "完成。模组放到 Mods\small_mods\<名字>\<文件>.rb"
