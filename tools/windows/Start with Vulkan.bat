@echo off
rem Draws with Vulkan instead of Direct3D 12, for PCs where the usual start fails.
cd /d "%~dp0"
start "" "Tidebreak.exe" --rendering-driver vulkan
