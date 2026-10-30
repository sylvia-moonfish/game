@echo off
title Data Desk
cd /d "%~dp0"
python tools\data_desk\server.py --open
pause
