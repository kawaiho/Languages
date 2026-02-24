Imports KLib.FileUtil

Public Class CsvTest

    Private inputFile As String = "csvTest.csv"
    Private outputFile As String = "outputFile.csv"
    'Private csvFileName As String = "csvTest_エラーテスト.csv"
    Private csv As CsvFromFile
    Private csv2 As CsvToFile

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            csv = New CsvFromFile(inputFile, KLib.KConst.Encode.SHIFT)

            'データの確認
            Dim c As New CsvDataCheck
            c.CheckAll(csv)

            Me.dgv.DataSource = csv.CsvDataTable

        Catch ex As Exception
            'MyLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'MyLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        End Try


    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Try
            csv2 = New CsvToFile(csv.CsvDataTable, outputFile, KLib.KConst.Encode.SHIFT2)

            'ヘッダーを付けないなら以下
            csv2.IsHeader = False
            csv2.OutputRun()

        Catch ex As Exception
            'MyLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'MyLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        End Try

    End Sub
End Class