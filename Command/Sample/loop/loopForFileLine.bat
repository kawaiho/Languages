@echo off

setlocal enabledelayedexpansion
set n=1

rem 「tokens」オプションで1,2列目を表示する
rem 対象列はtokens=1,3なら1列目と3列目になる
rem 区切り文字は指定なし半角スペース（タブも）、複数指定するなら",;&"のように指定する

for /f "tokens=1,2 delims=,;&" %%s in (readfile.txt) do (
  rem 1,2列目を表示する
  echo !n!行目 1列目：%%s - 2列目：%%t

  rem 変数「n」に1を足す
  set /a n=n+1
)
