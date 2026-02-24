Option Explicit

On Error Resume Next
dim objFileSys

Set objFileSys = CreateObject("Scripting.FileSystemObject")

Do While True
    objFileSys.MoveFile "E:\pevemacsedi\pppsd1\TASYS_SEND_ATO\*.txt", "E:\pevemacsedi\pppsd1\送信成功データ\"
    If Err.NumBer <> 0 Then
        Err.Clear
    End If
    '１０秒スリープ
    WScript.sleep(10000)
Loop

Err.Clear
On Error Goto 0