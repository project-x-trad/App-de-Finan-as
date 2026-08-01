@echo off
echo Limpando projeto...
echo Limpando projeto...
call tools\flutter\bin\flutter.bat clean
if %errorlevel% neq 0 exit /b %errorlevel%

echo Baixando dependencias...
call tools\flutter\bin\flutter.bat pub get
if %errorlevel% neq 0 exit /b %errorlevel%

echo Compilando para WEB...
call tools\flutter\bin\flutter.bat build web --release --no-tree-shake-icons
if %errorlevel% neq 0 exit /b %errorlevel%

echo Build completo!
