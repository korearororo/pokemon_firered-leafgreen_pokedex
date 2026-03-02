@echo off
setlocal
set "OUTDIR=%LOCALAPPDATA%\FRLG_Standalone"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$src=[IO.Path]::Combine('%~dp0','payload.zip');$dst=[IO.Path]::Combine($env:LOCALAPPDATA,'FRLG_Standalone');Expand-Archive -LiteralPath $src -DestinationPath $dst -Force;Start-Process ([IO.Path]::Combine($dst,'FRLG_files','FRLG_공략집.html'))"
endlocal
exit /b 0
