Namespace FileUtil

    '----------------------------------------------------------------------------------------------
    'クラス名　：ファイル・フォルダに関する処理
    '機能　　　：
    '----------------------------------------------------------------------------------------------
    Public Class FileMethod

        ''' <summary>
        ''' 既にファイル存在する場合は、何もしないでtrueを返す。
        ''' ファイル存在しない場合は、ファイルを作成してfalseを返す。
        ''' 深い階層のファイルであっても階層まるごと+ファイルが作成される。
        ''' 引数には絶対パスを指定する(ドライブの指定が無い場合は、exeのあるフォルダに作成される)。
        ''' パスが無効などの場合は例外をthrowする。
        ''' </summary>
        ''' <param name="fileName">ファイル名のフルパス</param>
        ''' <returns>ファイルがあればtrue</returns>
        Public Function CreateFile(ByVal fileName As String) As Boolean

            Try

                'ファイルが存在するなら終了
                If System.IO.File.Exists(fileName) Then
                    Return True
                End If

                'ディレクトリとファイルは一緒に作成できないので、別々に対処する

                'フォルダの作成（作成済みであっても問題なし）
                Dim dir As String = System.IO.Path.GetDirectoryName(fileName)

                If Not dir.Equals("") Then
                    System.IO.Directory.CreateDirectory(dir)
                End If

                'ファイルの作成
                Dim hStream As System.IO.FileStream = Nothing

                ' hStream が破棄されることを保証するために Try ～ Finally を使用する
                Try
                    ' hStream が閉じられることを保証するために Try ～ Finally を使用する
                    Try
                        ' 指定したパスのファイルを作成する
                        hStream = System.IO.File.Create(fileName)
                    Finally
                        ' 作成時に返される FileStream を利用して閉じる
                        If hStream IsNot Nothing Then
                            hStream.Close()
                        End If
                    End Try
                Finally
                    ' hStream を破棄する
                    If hStream IsNot Nothing Then
                        Dim cDisposable As System.IDisposable = hStream
                        cDisposable.Dispose()
                    End If
                End Try

                Return False

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' 指定フォルダのファイル一覧を取得する。
        ''' ファイル名にはワイルドカードを使用。
        ''' ファイルまたはフォルダが無い場合はゼロ件のリストを返す。
        ''' </summary>
        ''' <param name="dir">フォルダ名のフルパス</param>
        ''' <param name="fileName">ファイル名</param>
        ''' <returns>ファイル名のジェネリックリスト</returns>
        Public Function GetAllFiles(ByVal dir As String, ByVal fileName As String) As List(Of String)

            Dim files As New List(Of String)

            Try

                If System.IO.Directory.Exists(dir) Then

                    'ファイル名にはワイルドカードを使用
                    For Each file As String In System.IO.Directory.GetFiles(dir, fileName)
                        files.Add(file)
                    Next

                End If

            Catch ex As Exception
                Throw ex

            End Try

            Return files

        End Function

    End Class

End Namespace
