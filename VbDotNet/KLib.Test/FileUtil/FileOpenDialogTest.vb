Public Class FileOpenDialogTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim c As New KLib.FileUtil.FileOpenDialog

        'はじめに表示されるフォルダの指定
        'c.InitialDirectory = AppSet.TEMP_DIRECTORY

        '拡張子の指定をすると、表示が限定される
        'c.Filter = "CSVファイル(*.log;*.csv;*.txt)|*.log;*.csv;*.txt"

        Try
            Dim msg As String = String.Empty
            msg += c.GetFileName()
            msg += " が選択されました。"
            MessageBox.Show(msg)

        Catch ex As KLib.FileUtil.FileNotSelectException
            'ファイルが選択されなかった場合
            'MessageBox.Show(ex.Message)

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub
End Class