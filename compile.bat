@echo off
setlocal

:: Configuration
set "OUTPUT=ProcessHitman.exe"
set "SOURCE=hitman.cpp"
set "RESOURCE=resources.rc"
set "RESOURCE_OBJ=resources.o"
set "RESOURCE_RES=resources.res"
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"

:: g++ flags
set "CXXFLAGS=-O2 -Wall -Wextra -std=c++11"
set "LINKFLAGS=-static -static-libgcc -static-libstdc++"
set "WINFLAGS=-mwindows"

:: MSVC flags
set "CLFLAGS=/nologo /O2 /MT /EHsc /W3 /D_CRT_SECURE_NO_WARNINGS"
set "CLLIBS=user32.lib gdi32.lib shell32.lib advapi32.lib"

:: Colors
for /f %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"
set "RED=%ESC%[91m"
set "GREEN=%ESC%[92m"
set "YELLOW=%ESC%[93m"
set "BLUE=%ESC%[94m"
set "RESET=%ESC%[0m"

:: Title
title Process Hitman Build Script

echo %BLUE%=================================%RESET%
echo %BLUE%  Process Hitman Build Script    %RESET%
echo %BLUE%=================================%RESET%
echo.

:: Check if source files exist
echo %BLUE%Checking source files...%RESET%
if not exist "%SOURCE%" (
    echo %RED%Error: Source file %SOURCE% not found!%RESET%
    goto :error
)

if not exist "%RESOURCE%" (
    echo %RED%Error: Resource file %RESOURCE% not found!%RESET%
    goto :error
)

:: Pick a compiler. G++ first, MSVS as another option
echo %BLUE%Checking required tools...%RESET%
where g++ >nul 2>&1
if %ERRORLEVEL% neq 0 goto :find_msvc
where windres >nul 2>&1
if %ERRORLEVEL% neq 0 (
    echo %YELLOW%g++ found but windres is missing, trying MSVC instead.%RESET%
    goto :find_msvc
)

echo %GREEN%Using g++.%RESET%
set "COMPILER=gcc"
goto :clean

:find_msvc
:: Already in a Developer Command Prompt?
where cl >nul 2>&1
if %ERRORLEVEL% equ 0 (
    echo %GREEN%Using MSVC from the current environment.%RESET%
    set "COMPILER=msvc"
    goto :clean
)

if not exist "%VSWHERE%" goto :no_compiler

:: Most of this code is copied from another project of mine, but should work fine here.
set "VSDIR="
for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSDIR=%%i"
if not defined VSDIR goto :no_compiler
if not exist "%VSDIR%\VC\Auxiliary\Build\vcvars64.bat" goto :no_compiler

echo %BLUE%g++ not found, setting up MSVC...%RESET%
set "PATH=%PATH%;%ProgramFiles(x86)%\Microsoft Visual Studio\Installer"
call "%VSDIR%\VC\Auxiliary\Build\vcvars64.bat" >nul
where cl >nul 2>&1
if %ERRORLEVEL% neq 0 goto :no_compiler
echo %GREEN%Using MSVC from %VSDIR%%RESET%
set "COMPILER=msvc"
goto :clean

:no_compiler
echo %RED%Error: No compiler found!%RESET%
echo %YELLOW%Install either MinGW-w64 (https://winlibs.com/) and add it to PATH,%RESET%
echo %YELLOW%or Visual Studio with the "Desktop development with C++" workload.%RESET%
goto :error

:clean
:: Clean previous build
echo %BLUE%Cleaning previous build...%RESET%
if exist "%OUTPUT%" (
    del "%OUTPUT%" 2>nul
    if exist "%OUTPUT%" (
        echo %RED%Error: Could not delete previous build!%RESET%
        goto :error
    ) else (
        echo %GREEN%Previous build cleaned successfully.%RESET%
    )
)

if "%COMPILER%"=="msvc" goto :build_msvc

:build_gcc
:: Compile resources
echo %BLUE%Compiling resources...%RESET%
windres "%RESOURCE%" -O coff -o "%RESOURCE_OBJ%"
if %ERRORLEVEL% neq 0 (
    echo %RED%Error: Failed to compile resources!%RESET%
    goto :error
)
echo %GREEN%Resources compiled successfully.%RESET%

:: Compile main program
echo %BLUE%Compiling main program...%RESET%
g++ %CXXFLAGS% %LINKFLAGS% %WINFLAGS% -o "%OUTPUT%" "%SOURCE%" "%RESOURCE_OBJ%"
if %ERRORLEVEL% neq 0 (
    del "%RESOURCE_OBJ%" 2>nul
    echo %RED%Error: Compilation failed!%RESET%
    goto :error
)

:: Clean up resource object file
del "%RESOURCE_OBJ%" 2>nul
goto :check_output

:build_msvc
:: Compile resources
echo %BLUE%Compiling resources...%RESET%
rc /nologo /fo "%RESOURCE_RES%" "%RESOURCE%"
if %ERRORLEVEL% neq 0 (
    echo %RED%Error: Failed to compile resources!%RESET%
    goto :error
)
echo %GREEN%Resources compiled successfully.%RESET%

:: Compile main program
echo %BLUE%Compiling main program...%RESET%
cl %CLFLAGS% "%SOURCE%" "%RESOURCE_RES%" /Fe:"%OUTPUT%" /link /SUBSYSTEM:WINDOWS %CLLIBS%
set "BUILD_RESULT=%ERRORLEVEL%"

:: Clean up intermediate files
del "%RESOURCE_RES%" "%SOURCE:.cpp=.obj%" 2>nul
if %BUILD_RESULT% neq 0 (
    echo %RED%Error: Compilation failed!%RESET%
    goto :error
)

:check_output
:: Check if compilation was successful
if exist "%OUTPUT%" (
    echo %GREEN%Build completed successfully!%RESET%
    echo %GREEN%Output file: %OUTPUT%%RESET%
) else (
    echo %RED%Error: Output file not created!%RESET%
    goto :error
)

:: Optional: Show file size
for %%A in ("%OUTPUT%") do (
    echo %BLUE%File size: %%~zA bytes%RESET%
)

echo.
echo %BLUE%=================================%RESET%
echo %GREEN%  Build Process Complete        %RESET%
echo %BLUE%=================================%RESET%

goto :end

:error
echo.
echo %RED%=================================%RESET%
echo %RED%  Build Process Failed           %RESET%
echo %RED%=================================%RESET%
pause
exit /b 1

:end
endlocal
