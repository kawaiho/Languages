Public Class DriveTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim drive As New KLib.FileUtil.Drive
        Console.WriteLine(drive.isUseDrive("E"))

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim drive As New KLib.FileUtil.Drive
        Console.WriteLine(drive.isFileExist("E"))

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Dim c As New KLib.FileUtil.Drive
        Dim msg As String = "FD Çë}ì¸ÇµÇƒÇ≠ÇæÇ≥Ç¢ÅB"

        'If c.CheckDriveA(msg) Then
        If c.CheckDriveA() Then
            Console.WriteLine("ok")
        Else
            Console.WriteLine("cancel")
        End If

    End Sub

End Class
