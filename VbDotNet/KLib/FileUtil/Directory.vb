Namespace FileUtil

    '----------------------------------------------------------------------------------------------
    'クラス名　：ディレクトリに関する処理
    '機能　　　：
    '----------------------------------------------------------------------------------------------
    Public Class Directory

        ''' <summary>
        ''' 指定したディレクトリと、特に指定されている場合はディレクトリ内の任意のサブディレクトリを削除します。
        ''' ディレクトリが存在しない場合は、エラー無く終了します。
        ''' </summary>
        ''' <param name="path">削除するディレクトリの名前。</param>
        ''' <param name="recursive">path のディレクトリ、サブディレクトリ、およびファイルを削除する場合は true。それ以外の場合は false。</param>
        Public Sub Delete(ByVal path As String, ByVal recursive As Boolean)

            Try
                'ディレクトリが存在しないなら終了
                If System.IO.Directory.Exists(path) Then
                    'ディレクトリの削除
                    System.IO.Directory.Delete(path, recursive)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' 既にフォルダが存在する場合は、何もしないでtrueを返す。
        ''' フォルダが存在しない場合は、フォルダを作成してfalseを返す。
        ''' 深い階層のファイルであっても階層まるごと作成される。
        ''' </summary>
        ''' <param name="dirPath">ファイル名のフルパス</param>
        ''' <returns>ファイルがあればtrue</returns>
        Public Function Create(ByVal dirPath As String) As Boolean

            Try
                'フォルダが存在するなら終了
                If System.IO.Directory.Exists(dirPath) Then
                    Return True
                Else
                    'フォルダの作成
                    System.IO.Directory.CreateDirectory(dirPath)
                    Return False

                End If

            Catch ex As Exception
                '同名のファイルが存在したら例外エラーが発生する
                Throw ex
            End Try

        End Function

    End Class

End Namespace
