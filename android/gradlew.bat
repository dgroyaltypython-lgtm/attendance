@echo off
setlocal
set GRADLE_VERSION=8.13
set GRADLE_BASE=%USERPROFILE%\.gradle\wrapper\manual
set GRADLE_HOME_DIR=%GRADLE_BASE%\gradle-%GRADLE_VERSION%
if not exist "%GRADLE_HOME_DIR%\bin\gradle.bat" (
  if not exist "%GRADLE_BASE%" mkdir "%GRADLE_BASE%"
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; $zip=Join-Path $env:TEMP 'gradle-8.13-bin.zip'; Invoke-WebRequest -Uri 'https://services.gradle.org/distributions/gradle-8.13-bin.zip' -OutFile $zip; Expand-Archive -Path $zip -DestinationPath '%GRADLE_BASE%' -Force; Remove-Item $zip -Force"
  if errorlevel 1 exit /b 1
)
call "%GRADLE_HOME_DIR%\bin\gradle.bat" %*
exit /b %ERRORLEVEL%
