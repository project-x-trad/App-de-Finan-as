@echo off
REM Script to setup Firebase Hosting
REM 1. Sets up Portable Node.js Path
REM 2. Runs Firebase Login
REM 3. Runs Firebase Init

set "NODE_DIR=%~dp0tools\node"
set "PATH=%NODE_DIR%;%PATH%"

echo ==========================================
echo      CONFIGURANDO AMBIENTE DEPLOY
echo ==========================================
echo Node.js detectado em: %NODE_DIR%
node --version
echo.

echo ==========================================
echo      ETAPA 1: FIREBASE LOGIN
echo ==========================================
echo Uma janela do navegador abrira para autenticacao.
echo Caso nao abra, siga as instrucoes na tela (copie o link).
echo.
call firebase login
if %errorlevel% neq 0 goto error

echo.
echo ==========================================
echo      ETAPA 2: INICIALIZAR HOSTING
echo ==========================================
echo Siga os passos:
echo 1. Selecione 'Use an existing project' (se ja criou) ou 'Create a new project'.
echo 2. Public directory: 'build/web' (IMPORTANTE: digite build/web)
echo 3. Configure as a single-page app (SPA)? Yes
echo 4. Set up automatic builds and deploys with GitHub? Yes (se quiser) or No
echo.
call firebase init hosting
if %errorlevel% neq 0 goto error

echo.
echo ==========================================
echo      SUCESSO! DEPLOY CONFIGURADO.
echo ==========================================
echo Para fazer deploy futuro, execute: deploy_local.bat
pause
exit /b 0

:error
echo.
echo [X] OCORREU UM ERRO. Verifique as mensagens acima.
pause
exit /b 1
