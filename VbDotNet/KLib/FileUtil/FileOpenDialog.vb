Namespace FileUtil

    ''' <summary>
    ''' ダイアログ
    ''' </summary>
    ''' <remarks></remarks>
    Public Class FileOpenDialog

        'はじめのファイル名を指定する
        Public FileName As String = String.Empty

        'はじめに表示されるフォルダを指定する
        Public InitialDirectory As String = String.Empty

        '[ファイルの種類]に表示される選択肢を指定する→指定しないとすべてのファイルが表示される
        Public Filter As String = String.Empty

        '[ファイルの種類]ではじめに「すべてのファイル」が選択されているようにする
        Public FilterIndex As Integer = 1

        'タイトル
        Public Title As String = "開くファイルを選択してください"

        'ダイアログボックスを閉じる前に現在のディレクトリを復元するようにする
        Public RestoreDirectory As Boolean = True

        '存在しないファイルの名前が指定されたとき警告を表示する
        'デフォルトでTrueなので指定する必要はない
        Public CheckFileExists As Boolean = True

        '存在しないパスが指定されたとき警告を表示する
        'デフォルトでTrueなので指定する必要はない
        Public CheckPathExists As Boolean = True

        Private ofd As OpenFileDialog

        Public Function GetFileName() As String

            'OpenFileDialogクラスのインスタンスを作成
            ofd = New OpenFileDialog()

            SetArg()

            'ダイアログを表示する
            If ofd.ShowDialog() = System.Windows.Forms.DialogResult.OK Then
                'CSVファイル名
                Return ofd.FileName
            Else
                Throw New FileNotSelectException("ファイルが選択されませんでした。")
            End If

            ofd.Dispose()

        End Function

        Private Sub SetArg()

            ofd.FileName = FileName
            ofd.InitialDirectory = InitialDirectory
            ofd.Filter = Filter
            ofd.FilterIndex = FilterIndex
            ofd.Title = Title
            ofd.RestoreDirectory = RestoreDirectory
            ofd.CheckFileExists = CheckFileExists
            ofd.CheckPathExists = CheckPathExists

        End Sub

    End Class

    'ファイル未選択(キャンセル)の場合
    Public Class FileNotSelectException
        Inherits ApplicationException

        Public Sub New(Optional ByVal msg As String = "")
            MyBase.New(msg)
        End Sub

    End Class

End Namespace
