Public Class UserIniTest

    Private Sub btnFormat_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnFormat.Click

        Dim c As New KLib.FileUtil.UserFormat("E")
        c.StartFormat()

    End Sub

End Class
