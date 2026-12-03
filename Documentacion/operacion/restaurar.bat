@echo off
setlocal enabledelayedexpansion

set "PGUSER=postgres"
set "PGHOST=localhost"
set "PGPORT=5432"
set "PGBIN=C:\Program Files\PostgreSQL\18\bin"
set "PGRESTORE=%PGBIN%\pg_restore.exe"
set "BACKUP_DIR=%~dp0respaldos"
set "DEFAULT_TARGET=autorueda_restore"

if not exist "%PGRESTORE%" (
    echo [ERROR] no se encontro pg_restore.exe en "%PGRESTORE%"
    exit /b 1
)

if not exist "%BACKUP_DIR%" (
    echo [ERROR] no existe la carpeta de respaldos "%BACKUP_DIR%"
    exit /b 1
)

set "COUNT=0"
for %%f in ("%BACKUP_DIR%\*.backup") do (
    set /a COUNT+=1
    set "FILE!COUNT!=%%~ff"
    echo !COUNT!. %%~nxf
)

if "%COUNT%"=="0" (
    echo [ERROR] no hay archivos .backup en "%BACKUP_DIR%"
    exit /b 1
)

echo.
set /p "SELECCION=numero del respaldo a restaurar: "

if defined SELECCION for /f "tokens=* delims= " %%s in ("%SELECCION%") do set "SELECCION=%%s"
:trim_seleccion_derecha
if defined SELECCION if "%SELECCION:~-1%"==" " (
    set "SELECCION=%SELECCION:~0,-1%"
    goto trim_seleccion_derecha
)

if "%SELECCION%"=="" (
    echo [ERROR] no se eligio ningun respaldo
    exit /b 1
)

set "NONNUMERIC="
for /f "delims=0123456789" %%x in ("%SELECCION%") do set "NONNUMERIC=%%x"
if defined NONNUMERIC (
    echo [ERROR] seleccion invalida, debe ser un numero de la lista
    exit /b 1
)

if %SELECCION% LSS 1 (
    echo [ERROR] seleccion fuera de rango
    exit /b 1
)
if %SELECCION% GTR %COUNT% (
    echo [ERROR] seleccion fuera de rango
    exit /b 1
)

set "BACKUP_FILE=!FILE%SELECCION%!"

if not exist "%BACKUP_FILE%" (
    echo [ERROR] el archivo seleccionado no existe "%BACKUP_FILE%"
    exit /b 1
)

echo validando archivo de respaldo...
"%PGRESTORE%" --list "%BACKUP_FILE%" <nul >nul 2>"%BACKUP_FILE%.checklog"
set "CHECK_RESULT=%ERRORLEVEL%"

if not "%CHECK_RESULT%"=="0" (
    echo [ERROR] el archivo de respaldo no es valido o esta danado
    if exist "%BACKUP_FILE%.checklog" type "%BACKUP_FILE%.checklog"
    if exist "%BACKUP_FILE%.checklog" del "%BACKUP_FILE%.checklog"
    exit /b 1
)

if exist "%BACKUP_FILE%.checklog" del "%BACKUP_FILE%.checklog"
echo [OK] el archivo de respaldo es valido

echo.
set /p "PGDATABASE=base de datos destino, debe existir y estar vacia [%DEFAULT_TARGET%]: "
if "%PGDATABASE%"=="" set "PGDATABASE=%DEFAULT_TARGET%"

set "PGDB_INVALIDO="
for /f "delims=ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_" %%x in ("%PGDATABASE%") do set "PGDB_INVALIDO=%%x"
if defined PGDB_INVALIDO (
    echo [ERROR] nombre de base de datos invalido, solo se permiten letras, numeros y guion bajo
    exit /b 1
)

echo.
echo ADVERTENCIA: se va a restaurar
echo   "%BACKUP_FILE%"
echo sobre la base de datos destino
echo   "%PGDATABASE%"
echo los datos que ya existan en esa base pueden verse afectados o duplicados.
echo este script no crea ni elimina bases de datos, "%PGDATABASE%" debe existir y estar vacia de antemano.
echo.

set /p "CONFIRMA=escribe SI para continuar: "
if not "%CONFIRMA%"=="SI" (
    echo operacion cancelada, no se realizo ningun cambio
    exit /b 0
)

if "%PGDATABASE%"=="autorueda" (
    echo.
    echo ADVERTENCIA ADICIONAL: "autorueda" es la base de trabajo real del proyecto.
    echo este script no la elimina ni la recrea, y pg_restore puede fallar o mezclar
    echo datos si no esta realmente vacia.
    echo.
    set /p "CONFIRMA2=escribe RESTAURAR para continuar sobre autorueda: "
    if not "%CONFIRMA2%"=="RESTAURAR" (
        echo operacion cancelada, no se realizo ningun cambio
        exit /b 0
    )
)

for /f "delims=" %%p in ('powershell -NoProfile -Command "$s = Read-Host -AsSecureString 'contrasena de postgresql para el usuario %PGUSER%'; $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s); [Runtime.InteropServices.Marshal]::PtrToStringAuto($b)"') do set "PGPASSWORD=%%p"

"%PGRESTORE%" -h %PGHOST% -p %PGPORT% -U %PGUSER% -d "%PGDATABASE%" -1 "%BACKUP_FILE%" <nul 2>"%BACKUP_FILE%.restlog"
set "RESTORE_RESULT=%ERRORLEVEL%"
set "PGPASSWORD="

if not "%RESTORE_RESULT%"=="0" (
    echo [ERROR] pg_restore termino con codigo de error %RESTORE_RESULT%
    if exist "%BACKUP_FILE%.restlog" type "%BACKUP_FILE%.restlog"
    if exist "%BACKUP_FILE%.restlog" del "%BACKUP_FILE%.restlog"
    exit /b 1
)

if exist "%BACKUP_FILE%.restlog" del "%BACKUP_FILE%.restlog"

echo [OK] restauracion completada correctamente sobre la base "%PGDATABASE%"

endlocal
exit /b 0
