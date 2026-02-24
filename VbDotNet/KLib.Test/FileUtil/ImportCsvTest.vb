Imports KLib.FileUtil

Public Class ImportCsvTest

    Public Shared Sub TestRun()

        '■設定
        Dim fileNM As String = String.Empty
        fileNM = "D:\Develop\KawaiSystem\Develop\VisualBasic\MyClassLibrary\Src\TestFile\Test.csv"
        Dim impCsv As New ImportCsv(fileNM)

        '■読み込み
        impCsv.ReadCSV()

        '■読み込み後の確認
        KLib.DebugUtil.Dw.Out(impCsv.Data)

    End Sub

End Class
