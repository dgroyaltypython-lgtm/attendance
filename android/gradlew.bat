@echo off
setlocal
REM Gradle's distribution archive extracts to gradle-X.Y, not gradle-X.Y-bin.
set GRADLE_VERSION=9.3.1
set GRADLE_ARCHIVE=gradle-%GRADLE_VERSION%-bin.zip
set GRADLE_BASE=%USERPROFILE%\.gradle\wrapper\manual
set GRADLE_HOME_DIR=%GRADLE_BASE%\gradle-%GRADLE_VERSION%
if not exist "%GRADLE_HOME_DIR%\bin\gradle.bat" (
  if not exist "%GRADLE_BASE%" mkdir "%GRADLE_BASE%"
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; $zip=Join-Path $env:TEMP '%GRADLE_ARCHIVE%'; Invoke-WebRequest -Uri 'https://services.gradle.org/distributions/%GRADLE_ARCHIVE%' -OutFile $zip; Expand-Archive -Path $zip -DestinationPath '%GRADLE_BASE%' -Force; Remove-Item $zip -Force"
  if errorlevel 1 exit /b 1
)
call "%GRADLE_HOME_DIR%\bin\gradle.bat" %*
exit /b %ERRORLEVEL%
