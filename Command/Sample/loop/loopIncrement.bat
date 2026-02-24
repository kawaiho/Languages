@echo off

rem 遅延環境変数
setlocal enabledelayedexpansion

set num=0

for /L %%i in (1, 1, 10) do (

    set /a num=num+1

    rem 変数の参照時はエクスクラメーションマーク（!）で囲む
    echo !num!
)

pause