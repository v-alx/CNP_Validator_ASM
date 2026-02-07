@ECHO OFF

REM Build script for CNP Validator (Turbo Assembler + TLINK)
REM Usage:
REM   BUILD        - assemble and link MAIN.EXE
REM   BUILD CLEAN  - remove generated files

IF /I "%1"=="CLEAN" GOTO CLEAN

SET TASM=TOOLS\TASM.EXE
SET TLINK=TOOLS\TLINK.EXE

REM Fallback to root layout
IF EXIST TASM.EXE SET TASM=TASM.EXE
IF EXIST TLINK.EXE SET TLINK=TLINK.EXE

IF NOT EXIST %TASM% GOTO MISSING_TASM
IF NOT EXIST %TLINK% GOTO MISSING_TLINK

IF NOT EXIST BUILD MD BUILD
IF NOT EXIST BUILD\BIN MD BUILD\BIN
IF NOT EXIST BUILD\OBJ MD BUILD\OBJ
IF NOT EXIST BUILD\MAP MD BUILD\MAP

ECHO.
ECHO [1/5] Assembling AUXCNP.ASM
%TASM% /I src\include src\modules\auxcnp.asm,build\obj\auxcnp.obj
IF ERRORLEVEL 1 GOTO FAIL

ECHO [2/5] Assembling VALCNP.ASM
%TASM% /I src\include src\modules\valcnp.asm,build\obj\valcnp.obj
IF ERRORLEVEL 1 GOTO FAIL

ECHO [3/5] Assembling BATCNP.ASM
%TASM% /I src\include src\modules\batcnp.asm,build\obj\batcnp.obj
IF ERRORLEVEL 1 GOTO FAIL

ECHO [4/5] Assembling MAIN.ASM
%TASM% /I src\include src\main.asm,build\obj\main.obj
IF ERRORLEVEL 1 GOTO FAIL

ECHO [5/5] Linking MAIN.EXE
%TLINK% build\obj\main.obj+build\obj\auxcnp.obj+build\obj\valcnp.obj+build\obj\batcnp.obj,build\bin\main.exe,build\map\main.map
IF ERRORLEVEL 1 GOTO FAIL

ECHO.
ECHO Build finished successfully.
ECHO Executable: build\bin\main.exe
GOTO END

:MISSING_TASM
ECHO.
ECHO ERROR: TASM.EXE not found.
ECHO Place TASM.EXE in TOOLS\ (or repo root).
GOTO END

:MISSING_TLINK
ECHO.
ECHO ERROR: TLINK.EXE not found.
ECHO Place TLINK.EXE in TOOLS\ (or repo root).
GOTO END

:FAIL
ECHO.
ECHO Build failed.
GOTO END

:CLEAN
ECHO.
ECHO Cleaning generated files...
IF EXIST BUILD\OBJ\*.OBJ DEL BUILD\OBJ\*.OBJ
IF EXIST BUILD\BIN\main.exe DEL BUILD\BIN\main.exe
IF EXIST BUILD\MAP\main.map DEL BUILD\MAP\main.map
ECHO Done.

:END
