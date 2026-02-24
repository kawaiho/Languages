Public Class FileFolderTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim sFile As String = TestStart.TEMP_DIRECTORY & "AppFile.txt"

        Try
            Dim c As New KLib.FileUtil.FileMethod

            Console.WriteLine(c.CreateFile(sFile))

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim path As String = TestStart.TEMP_DIRECTORY
        Dim file As String = "*.txt"
        Dim getFiles As List(Of String) = Nothing

        Dim c As New KLib.FileUtil.FileMethod

        Try
            getFiles = c.GetAllFiles(path, file)

        Catch ex As Exception
            MessageBox.Show(ex.Message)

        End Try

        KLib.DebugUtil.Dw.Out(getFiles)

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        Try
            Dim dir As String = TestStart.TEMP_DIRECTORY & "AppDir"
            Dim c As New KLib.FileUtil.Directory
            Console.WriteLine(c.Create(dir))

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click

        Dim dir As String = TestStart.TEMP_DIRECTORY & "AppDir"

        Try
            Dim c As New KLib.FileUtil.Directory
            c.Delete(dir, True)

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

End Class