Namespace SystemUtil

    Public Class ProcessUtil

        ''' <summary>
        ''' 指定プロセスがあるかどうか
        ''' </summary>
        ''' <param name="pName">プロセス名</param>
        ''' <returns>あればTrue</returns>
        Public Function isExistProcess(ByVal pName As String) As Boolean

            'ローカルコンピュータ上で実行されている指定の名前の
            'すべてのプロセスを取得
            Dim ps As System.Diagnostics.Process() = _
                System.Diagnostics.Process.GetProcessesByName(pName)

            If ps.Length > 0 Then

                '配列から1つずつ取り出す
                Dim p As System.Diagnostics.Process
                For Each p In ps
                    'IDとメインウィンドウのキャプションを出力する
                    'Log("{0}/{1}", p.Id, p.MainWindowTitle)
                Next p

                Return True
            Else
                Return False
            End If

        End Function

        ''' <summary>
        ''' 指定した名前のプロセスを全て強制終了する
        ''' </summary>
        ''' <param name="pName">プロセス名</param>
        ''' <remarks></remarks>
        Public Sub KillProcess(ByVal pName As String)

            Dim ps As System.Diagnostics.Process() = _
                System.Diagnostics.Process.GetProcessesByName("cmd")

            Try
                If ps.Length > 0 Then

                    '配列から1つずつ取り出す
                    Dim p As System.Diagnostics.Process
                    For Each p In ps
                        p.Kill()
                    Next p

                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

    End Class

End Namespace
