Public Class ProcessUtilTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim c As New KLib.SystemUtil.ProcessUtil
        Console.WriteLine(c.isExistProcess("explorer"))
        '.exe‚Í•s—v
        Console.WriteLine(c.isExistProcess("explorer.exe"))

    End Sub


    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim c As New KLib.SystemUtil.ProcessUtil

        Try
            c.KillProcess("cmd")

        Catch ex As Exception
            MessageBox.Show(ex.Message)

        End Try

    End Sub

End Class
