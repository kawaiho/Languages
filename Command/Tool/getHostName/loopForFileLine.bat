@echo off

rem 出力ファイル
set logFile="c:\Log.txt"

rem ファイル削除
del /Q %logFile%

for /f "tokens=1" %%s in (readfile.txt) do (
  echo %%s >> %logFile%
  nbtstat -A %%s >> %logFile%
)
