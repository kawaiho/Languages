Namespace SystemUtil

    ''' <summary>
    ''' ログイン中のユーザに関する情報を調べるクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class UserUtil

        '管理者権限の有無

        '実行環境にWindows 2000を含まない場合
        Public Declare Function IsUserAnAdmin _
          Lib "shell32.dll" () As Boolean

        '実行環境にWindows 2000を含む場合
        'Public Declare Function IsUserAnAdmin _
        '  Lib "shell32.dll" Alias "#680" () As Boolean


    End Class

End Namespace
