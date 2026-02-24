@echo off

rem for /l %%[アルファベット一文字] in ([開始する数],[増分],[終了する数]) do (
rem   [処理内容]
rem )

rem 「for」コマンドを使った一定回数のループ
for /l %%n in (1,2,9) do (
 
  rem 「%%n」の中身をコマンドプロンプト画面に出力
  echo 「％％n」には%%nが入っています

)
