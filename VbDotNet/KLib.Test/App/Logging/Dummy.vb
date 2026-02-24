Imports System.Runtime.CompilerServices

Public Class Dummy

    Public Sub Main()

        Try
            Test()

        Catch ex As Exception
            Throw New Exception("ダミークラスのメイン処理", ex)
        End Try

    End Sub

    Public Sub Test()

        Dim file As String = "c:\test.txt"

        Try
            System.IO.File.Copy(file, file)

        Catch ex As Exception
            Dim ex2 As New Exception("ダミークラスのTest", ex)
            ex2.Data.Add("コピーファイル", file)
            ex2.Data.Add("SQL", "SELECT * FROM TABLE")
            Throw ex2

        End Try

    End Sub

End Class
