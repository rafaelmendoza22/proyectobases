@echo off
setlocal

set "PGUSER=postgres"
set "PGHOST=localhost"
set "PGPORT=5432"
set "PGDATABASE=autorueda"
set "PGBIN=C:\Program Files\PostgreSQL\18\bin"
set "PGDUMP=%PGBIN%\pg_dump.exe"
set "BACKUP_DIR=%~dp0respaldos"

if not exist "%PGDUMP%" (
    echo [ERROR] no se encontro pg_dump.exe en "%PGDUMP%"
    exit /b 1
)

if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

for /f "delims=" %%t in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "TIMESTAMP=%%t"

if "%TIMESTAMP%"=="" (
    echo [ERROR] no se pudo generar la marca de fecha y hora
    exit /b 1
)

set "BACKUP_FILE=%BACKUP_DIR%\autorueda_%TIMESTAMP%.backup"

if exist "%BACKUP_FILE%" (
    echo [ERROR] ya existe un respaldo con ese nombre
    echo [ERROR] "%BACKUP_FILE%"
    echo [ERROR] no se sobrescribe, vuelve a ejecutar el script
    exit /b 1
)

echo generando respaldo de la base "%PGDATABASE%"
echo archivo destino: "%BACKUP_FILE%"

for /f "delims=" %%p in ('powershell -NoProfile -Command "$s = Read-Host -AsSecureString 'contrasena de postgresql para el usuario %PGUSER%'; $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s); [Runtime.InteropServices.Marshal]::PtrToStringAuto($b)"') do set "PGPASSWORD=%%p"

"%PGDUMP%" -h %PGHOST% -p %PGPORT% -U %PGUSER% -d %PGDATABASE% -Fc -f "%BACKUP_FILE%" 2>"%BACKUP_FILE%.err"
set "DUMP_RESULT=%ERRORLEVEL%"
set "PGPASSWORD="

if not "%DUMP_RESULT%"=="0" (
    echo [ERROR] pg_dump termino con codigo de error %DUMP_RESULT%
    if exist "%BACKUP_FILE%.err" type "%BACKUP_FILE%.err"
    if exist "%BACKUP_FILE%.err" del "%BACKUP_FILE%.err"
    if exist "%BACKUP_FILE%" del "%BACKUP_FILE%"
    exit /b 1
)

if exist "%BACKUP_FILE%.err" del "%BACKUP_FILE%.err"

if not exist "%BACKUP_FILE%" (
    echo [ERROR] pg_dump no genero el archivo de respaldo esperado
    exit /b 1
)

for %%A in ("%BACKUP_FILE%") do set "BACKUP_SIZE=%%~zA"

if "%BACKUP_SIZE%"=="0" (
    echo [ERROR] el archivo de respaldo quedo vacio
    del "%BACKUP_FILE%"
    exit /b 1
)

echo [OK] respaldo generado correctamente
echo [OK] archivo: "%BACKUP_FILE%"
echo [OK] tamano: %BACKUP_SIZE% bytes

endlocal
exit /b 0
