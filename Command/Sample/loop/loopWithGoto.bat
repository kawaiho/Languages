@echo off

rem 変数「n」に1を代入
set n=1

rem ラベル
:loop

  rem コマンドプロンプト画面へ出力
  echo 変数「n」には%n%が入っています

  rem 変数「n」に2を足す
  set /a n=n+2

  rem 変数「n」が9より大きければプログラムを終了する
  if %n% gtr 9 exit /b

goto :loop
