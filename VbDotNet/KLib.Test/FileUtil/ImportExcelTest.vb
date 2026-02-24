Imports KLib.FileUtil

Public Class ImportExcelTest

    Public Shared Sub TestRun()

        '■設定
        Dim fileNM As String = String.Empty
        fileNM = "D:\Develop\KawaiSystem\Develop\VisualBasic\MyClassLibrary\Src\TestFile\Test.xlsx"

        Dim impEx As New ImportExcel(fileNM)
        impEx.SetColumns(New ImportColumn("社員ID", ImportColumn.ColumnType.NumberType, 10, True))
        impEx.SetColumns(New ImportColumn("社員名", ImportColumn.ColumnType.CharType, 20, True, "no name"))
        impEx.SetColumns(New ImportColumn("年齢", ImportColumn.ColumnType.NumberType, 3, False))
        impEx.SetColumns(New ImportColumn("小数", ImportColumn.ColumnType.DecimalType, CDec(5.5), False))
        impEx.SetColumns(New ImportColumn("入社日", ImportColumn.ColumnType.DateType, 0, False))
        impEx.SetColumns(New ImportColumn("更新日時", ImportColumn.ColumnType.DateTimeType, 0, False, Now.ToString("yyyy/MM/dd hh:mm:ss")))


        'エラーがあった時点でチェック終了するなら
        'impEx.IsContinueToCheck = False

        '開始列、行の指定
        '開始列を指定する場合はSetColumnsもそれに合わせる
        'impEx.BeginColNo = 2
        'impEx.BeginRowNo = 3

        'シート№の指定
        'impEx.SheetNo = 3


        '■読み込み
        impEx.ReadExcel()

        '■読み込み後の確認
        KLib.DebugUtil.Dw.Out(impEx.Data)

        Dim errList As List(Of String) = impEx.GetErrorMessages

        For i As Integer = 0 To errList.Count - 1
            Console.WriteLine(errList(i))
        Next

    End Sub

End Class
