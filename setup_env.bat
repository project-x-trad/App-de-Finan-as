@echo off
set "PROJECT_ROOT=%~dp0"
set "FLUTTER_ROOT=%PROJECT_ROOT%tools\flutter"
set "NODE_ROOT=%PROJECT_ROOT%tools\node"

echo Configurando ambiente portatil...
echo.

if not exist "%FLUTTER_ROOT%" (
    echo [X] Flutter nao encontrado em: %FLUTTER_ROOT%
    echo     Aguarde a conclusao do download e extracao.
) else (
    set "PATH=%FLUTTER_ROOT%\bin;%PATH%"
    echo [OK] Flutter configurado.
)

if not exist "%NODE_ROOT%" (
    echo [X] Node.js nao encontrado em: %NODE_ROOT%
) else (
    set "PATH=%NODE_ROOT%;%PATH%"
    echo [OK] Node.js configurado.
)

echo.
echo Ambiente pronto! Use este terminal para rodar comandos.
