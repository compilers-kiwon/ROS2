@echo off
wsl -d Ubuntu-24.04 -- bash -lic "rviz2; echo; echo [ended] press Enter to close; read"
