@echo off
set "NODE_DIR=%~dp0node_portable\node-v20.10.0-win-x64"
set "PATH=%NODE_DIR%;%PATH%"

echo Construindo Web App...
call flutter build web --release --no-tree-shake-icons

echo Fazendo Upload para Firebase...
call firebase deploy

pause
