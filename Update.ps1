param([string]$Repository, [string]$Scripts, [switch]$CheckOnly, [switch]$Restore)
$ErrorActionPreference='Stop'
$names=@('Hotab4_Combo.lua')
$homeDir=Join-Path $env:LOCALAPPDATA 'Hotab4Updater\Combo'
$config=Join-Path $homeDir 'repository.txt'
$archive=Join-Path $homeDir 'backups'
function Get-HotabVersion($name,[byte[]]$data){
 $s=[Text.UTF8Encoding]::new($false,$true).GetString($data).TrimStart([char]0xfeff)
 $kind='Combo'
 if($s -notmatch ("^-- Hotab4 "+$kind+" v?([0-9]+(?:\.[0-9]+){1,3})(?:\s|$)")){throw "Неизвестный заголовок $name"}
 $v=[version]$Matches[1]
 $tail=if($kind -eq 'Combo'){'return\s+combo\s*$'}else{'return\s*\{\s*OnFrame\s*=\s*draw\s*\}\s*$'}
 if($s -notmatch $tail -or $s.Contains([char]0)){throw "Проверь целостность $name"}
 return $v
}
function Get-HotabHash([byte[]]$bytes){
 $sha=[Security.Cryptography.SHA256]::Create()
 try{return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')}finally{$sha.Dispose()}
}
function Read-HotabRemote($repo,$name,$revision){
 $url="https://api.github.com/repos/$repo/contents/$name"+'?ref='+$revision
 $obj=Invoke-RestMethod -Uri $url -Headers @{'User-Agent'='Hotab4-Updater'} -TimeoutSec 25
 if($obj.type -ne 'file' -or $obj.encoding -ne 'base64' -or $obj.name -cne $name){throw "Нет подходящего файла $name в корне репозитория."}
 [byte[]]$bytes=[Convert]::FromBase64String($obj.content)
 if($bytes.Length -ne $obj.size){throw "Неполная загрузка $name"}
 return ,$bytes
}
function Invoke-HotabUpdate {
 if(!$Scripts){
  $dirs=@(Get-ChildItem -LiteralPath $env:APPDATA -Force -Directory | ForEach-Object {
   $folder=Join-Path $_.FullName 'scripts'
   if((Test-Path -LiteralPath (Join-Path $folder $names[0]))){$folder}
  })
  if($dirs.Count -eq 1){$Scripts=$dirs[0]}else{$Scripts=(Read-Host 'Укажи папку scripts').Trim('"')}
 }
 $Scripts=(Resolve-Path -LiteralPath $Scripts).Path
 Write-Host "Папка  $Scripts"
 if(!$Restore -and !$CheckOnly){
  $choice=Read-Host 'Enter — обновить Carnival Core, 1 — только проверить, 2 — откатить, 3 — сменить GitHub'
  if($choice -eq '2'){$Restore=$true}
  elseif($choice -eq '1'){$CheckOnly=$true}
  elseif($choice -eq '3'){$Repository=Read-Host 'Новый адрес GitHub';if(!$Repository){return}}
  elseif($choice){return}
 }
 if($Restore){
  if(!(Test-Path -LiteralPath $archive)){throw 'Нет резервных копий'}
  $last=Get-ChildItem -LiteralPath $archive -Directory | Where-Object {Test-Path -LiteralPath (Join-Path $_.FullName 'complete')} | Sort-Object Name -Descending | Select-Object -First 1
  if(!$last){throw 'Нет резервных копий'}
  Write-Host "Восстановление из $($last.Name)"
 }else{
  if(!$Repository -and (Test-Path -LiteralPath $config)){$Repository=[IO.File]::ReadAllText($config).Trim()}
  if(!$Repository){$Repository='Hotab4ik/Hotab4-Combo'}
  $repo=$Repository.Trim().TrimEnd('/') -replace '^https://github\.com/','' -replace '\.git$',''
  if($repo -notmatch '^[a-z0-9][a-z0-9-]*/[a-z0-9_-][a-z0-9_.-]*$'){throw 'Нужен адрес https://github.com/владелец/репозиторий'}
  [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
  $commit=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/commits/HEAD" -Headers @{'User-Agent'='Hotab4-Updater'} -TimeoutSec 25
  $revision=$commit.sha
  if($revision -notmatch '^[a-f0-9]{40}$'){throw 'Не определена ревизия GitHub'}
  Write-Host "https://github.com/$repo/commit/$revision"
 }
 $plan=@()
 $old=@{}
 foreach($name in $names){
  $dst=Join-Path $Scripts $name
  $old[$name]=[IO.File]::ReadAllBytes($dst)
  $v=Get-HotabVersion $name $old[$name]
  if($Restore){$new=[IO.File]::ReadAllBytes((Join-Path $last.FullName $name))}
  else{$new=Read-HotabRemote $repo $name $revision}
  $next=Get-HotabVersion $name $new
  Write-Host "$name   $v -> $next"
  if((Get-HotabHash $old[$name]) -eq (Get-HotabHash $new)){continue}
  if(!$Restore -and $next -le $v){Write-Host 'Пропуск. На GitHub нет более новой версии.';continue}
  $plan+=@{name=$name;dst=$dst;data=$new}
 }
 if(!$Restore){
  [void][IO.Directory]::CreateDirectory($homeDir)
  [IO.File]::WriteAllText($config,$repo)
 }
 if(!$plan.Count){Write-Host 'Замена не требуется.';return}
 if($CheckOnly){Write-Host 'Проверка завершена. Скрипты не изменены.';return}
 if((Read-Host 'Для замены указанных файлов введи ДА') -ne 'ДА'){return}
 $backup=Join-Path $archive (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
 [void][IO.Directory]::CreateDirectory($backup)
 foreach($name in $names){
  if((Get-FileHash -LiteralPath (Join-Path $Scripts $name)).Hash -ne (Get-HotabHash $old[$name])){throw "Изменился $name. Повтори проверку."}
  [IO.File]::WriteAllBytes((Join-Path $backup $name),$old[$name])
 }
 [IO.File]::WriteAllText((Join-Path $backup 'complete'),'OK')
 $done=@()
 try{
  foreach($entry in $plan){
   $tmp=Join-Path $Scripts ([guid]::NewGuid().ToString()+'.tmp')
   try{
    [IO.File]::WriteAllBytes($tmp,$entry.data)
    [IO.File]::Replace($tmp,$entry.dst,($tmp+'.old'))
    $done+=$entry
    Remove-Item -LiteralPath ($tmp+'.old')
    if((Get-FileHash -LiteralPath $entry.dst).Hash -ne (Get-HotabHash $entry.data)){throw 'Ошибка записи'}
   }finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}}
  }
 }catch{
  foreach($entry in $done){[IO.File]::WriteAllBytes($entry.dst,$old[$entry.name])}
  throw
 }
 Write-Host "Готово. Копия в $backup"
 Write-Host 'Перезагрузи Lua-скрипты в игре.'
}
if($MyInvocation.InvocationName -ne '.'){Invoke-HotabUpdate}
