Public Class StringInformationTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            '数字の場合だけチェック
            MessageBox.Show(KLib.Util.StringInformation.IsNumeric(Me.TextBox1.Text).ToString)

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

End Class