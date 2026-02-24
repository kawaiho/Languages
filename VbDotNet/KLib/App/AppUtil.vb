Namespace App

    ''' <summary>
    ''' アプリケーションレベルの処理をするクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class AppUtil

        ''' <summary>
        ''' 例外発生時の処理
        ''' </summary>
        ''' <param name="sf">スタックフレーム</param>
        ''' <param name="ex">例外オブジェクト</param>
        ''' <param name="debugMode">デバッグモードならTrue</param>
        ''' <remarks></remarks>
        Public Shared Sub ExceptionRun(ByVal sf As StackFrame, ByVal ex As Exception, ByVal debugMode As Boolean)

            Try
                'ログ出力処理
                'LogUtil.Log.Output(sf, ex)

                'メッセージを表示する
                If debugMode Then
                    'テスト環境
                    'Forms.MyMessage.ShowExceptionMessaage(ex, Forms.MyMessage.ShowMessaageKb.全てのメッセージ)

                Else
                    '本番環境
                    Dim msg As String = "エラーが発生しました。" & vbNewLine & "システム管理者に連絡してください。"
                    '最前面に表示する
                    MessageBox.Show(msg, "例外エラー", MessageBoxButtons.OK, MessageBoxIcon.Error, MessageBoxDefaultButton.Button1, MessageBoxOptions.DefaultDesktopOnly)
                End If

            Catch exception As Exception
                Console.WriteLine(exception.Message)
            End Try

        End Sub

    End Class

End Namespace
