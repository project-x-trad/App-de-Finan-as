@echo off
echo ==========================================
echo      FORECAST APP - BUILD PARA DEPLOY
echo ==========================================
echo.

echo [1/2] Limpando build anterior...
call flutter clean
echo.

echo [2/2] Construindo versao Web Release...
call flutter build web --release

if %errorlevel% neq 0 (
    echo.
    echo [X] ERRO: Build falhou. Verifique erros acima.
    pause
    exit /b 1
)

echo.
echo ==========================================
echo      BUILD CONCLUIDO COM SUCESSO!
echo ==========================================
echo.
echo A pasta build/web esta pronta para deploy.
echo.
echo OPCOES DE DEPLOY:
echo   1. Cloudflare Pages: Conecte seu GitHub ou faca upload manual
echo   2. Vercel: vercel --prod (se tiver CLI instalado)
echo   3. Netlify: netlify deploy --prod --dir=build/web
echo   4. GitHub Pages: Copie build/web para branch gh-pages
echo.
echo URL Supabase: Configurada em api_constants.dart
echo.
pause
