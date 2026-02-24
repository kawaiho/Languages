Public Class LoginFormTest

    'DB接続文字列
    'ログインSQL
    Private loginSql As String = "SELECT	CD_USER,	NM_USER,	AUTHORITY FROM	MT_USER WHERE	DELETE_FLAG = 0 AND	ID = '{0}' AND	PASSWORD = '{1}'"
    Private pwChangeSql As String = "UPDATE MT_USER SET PASSWORD = '{0}' WHERE DELETE_FLAG = 0 AND ID = '{1}'"

    'エラーを発生させるテスト用
    'Private con As String = ""
    'Private loginSql As String = ""

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        'ログイン画面の表示
        Using f As New KLib.KForm.LoginForm(TestStart.DBConnection, loginSql)

            '▼任意項目セット
            'パスワード更新SQL
            f.PwChangeSql = pwChangeSql
            'フォームタイトル
            f.Title = "ログインテスト"
            'アカウント保存ファイル
            f.FileName = TestStart.TEMP_DIRECTORY & "pw.txt"

            Try
                f.ShowDialog()

                Select Case f.LoginResult
                    Case KLib.KForm.LoginForm.Result.Ok
                        Console.WriteLine("認証されました。")
                        Console.WriteLine(f.UserDataTable.Rows(0).Item(0).ToString())
                        Console.WriteLine(f.UserDataTable.Rows(0).Item(1).ToString())
                        Console.WriteLine(f.UserDataTable.Rows(0).Item(2).ToString())
                    Case KLib.KForm.LoginForm.Result.Cancel
                        Console.WriteLine("キャンセルされました。")
                End Select

            Catch ex As Exception
                KLib.Util.MessageUtil.ShowExceptionMessaage(ex)
                Exit Sub
            End Try

        End Using

    End Sub

End Class