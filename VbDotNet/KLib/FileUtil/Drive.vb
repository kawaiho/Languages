Namespace FileUtil

    ''' <summary>
    ''' ドライブに関するいろいろなメソッドを集めたクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class Drive

        ''' <summary>
        ''' ドライブが利用可能かどうか。
        ''' ドライブが存在しても、データ媒体がなければFalseを返す。
        ''' </summary>
        ''' <param name="drive"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function isUseDrive(ByVal drive As String) As Boolean
            Try
                System.IO.Directory.GetFileSystemEntries(drive & ":\")
                Return True

            Catch ex As Exception
                Return False
            End Try

        End Function

        ''' <summary>
        ''' 指定ドライブにファイルは存在するかどうか
        ''' </summary>
        ''' <param name="strDrv"></param>
        ''' <returns>ファイルが存在するならTrue</returns>
        ''' <remarks></remarks>
        Public Function isFileExist(ByVal strDrv As String) As Boolean

            Dim strFile As String = String.Empty

            Try
                'ファイル名を取得する
                For Each strPath As String In System.IO.Directory.GetFileSystemEntries(strDrv & ":\", "*")
                    strFile = strPath
                    Exit For
                Next strPath

                If strFile.Length > 0 Then
                    Return True
                Else
                    Return False
                End If

            Catch ex As Exception
                Return False
            End Try

        End Function

        ''' <summary>
        ''' Aドライブにディスクがあるか確認する
        ''' </summary>
        ''' <param name="msg">"FDを挿入してください"などのメッセージ</param>
        ''' <returns>ディスクが確認できたらtrue</returns>
        Public Function CheckDriveA(Optional ByVal msg As String = "AドライブにFDを挿入してください") As Boolean

            Try
                Do
                    'FD 挿入メッセージの表示
                    Dim result As DialogResult
                    result = MessageBox.Show(msg, "確認", MessageBoxButtons.OKCancel, MessageBoxIcon.Question)

                    If result = Windows.Forms.DialogResult.Cancel Then
                        Return False
                    End If

                    'FD 挿入確認処理
                    Dim dir As New System.IO.DirectoryInfo("A:\")

                    If dir.Exists Then
                        Return True
                    End If

                Loop

            Catch ex As Exception
                Throw New Exception("Aドライブ挿入チェック。", ex)
            End Try

        End Function

    End Class

End Namespace
