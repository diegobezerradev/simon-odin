@echo off
odin build . -out:app.exe -debug
exit /b %errorlevel%
