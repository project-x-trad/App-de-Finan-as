@echo off
setlocal
echo ==========================================
echo      FORECAST APP - DEPLOY FIX TOOL
echo ==========================================
echo.

echo [1/4] Verificando Ambiente...

REM Check for Flutter
where flutter >nul 2>nul
if %errorlevel% neq 0 (
    echo [ERROR] Flutter nao encontrado no PATH.
    echo Verifique sua instalacao do Flutter.
    pause
    exit /b 1
)
echo [OK] Flutter detectado.

REM Check for Firebase
where firebase >nul 2>nul
if %errorlevel% neq 0 (
    echo [WARN] Firebase CLI nao encontrado no PATH global.
    echo Tentando encontrar NPM para instalar/rodar...
    
    where npm >nul 2>nul
    if %errorlevel% neq 0 (
        echo [ERROR] NPM (Node.js) nao encontrado.
        echo Voce precisa instalar o Node.js para usar o Firebase.
        echo Baixe em: https://nodejs.org/
        pause
        exit /b 1
    )
    
    echo [INFO] Instalando Firebase Tools globalmente...
    call npm install -g firebase-tools
    
    where firebase >nul 2>nul
    if %errorlevel% neq 0 (
         echo [ERROR] Falha ao instalar Firebase CLI via NPM.
         pause
         exit /b 1
    )
)
echo [OK] Firebase CLI detectado.

echo.
echo [2/4] Preparando Build Web...
call flutter clean
if %errorlevel% neq 0 echo [WARN] Clean falhou, tentando continuar...

echo Construindo versao de Release...
call flutter build web --release --no-tree-shake-icons
if %errorlevel% neq 0 (
    echo [ERROR] Falha no Build do Flutter via script.
    pause
    exit /b 1
)

echo.
echo [3/4] Verificando Login Firebase...
echo Deslogando para garantir sessao limpa...
call firebase logout
echo.
echo Por favor, faca login novamente no navegador que abrir...
call firebase login --interactive
if %errorlevel% neq 0 (
    echo [ERROR] Falha no Login. Tente novamente.
    pause
    exit /b 1
)

echo.
echo [4/4] Realizando Deploy...
echo Destino: build/web -> Firebase Hosting
call firebase deploy --only hosting

if %errorlevel% equ 0 (
    echo.
    echo ==========================================
    echo      DEPLOY CONCLUIDO COM SUCESSO!
    echo ==========================================
) else (
    echo.
    echo [ERROR] O deploy falhou. Veja a mensagem de erro acima.
)

pause
