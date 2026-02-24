Imports System.Runtime.CompilerServices

Public Class LogTest

    Private sql1 As String = "SELECT IMAGE1, IMAGE1_DT,	IMAGE2,	IMAGE2_DT FROM COURT_IMAGE WHERE CD_COURT = 0"
    Private sql2 As String = String.Empty

    'Public Log As MyLib.Log

    Private Sub Form1_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        'SQL文のセットする
        Dim Reader As System.IO.StreamReader
        Reader = New IO.StreamReader(Application.StartupPath & "\Sample1.sql", System.Text.Encoding.GetEncoding("Shift-JIS"))
        sql2 = Reader.ReadToEnd
        Reader.Close()
        Console.WriteLine(My.Application.Info.DirectoryPath.ToString())

    End Sub

    Private Sub ExceptionRun(ByVal sf As StackFrame, ByVal ex As Exception)
        KLib.App.Logging.Log.Output(sf, ex)
        KLib.Util.MessageUtil.ShowExceptionMessaage(ex)
    End Sub

#Region "例外エラー"

    '【テスト①】イベント内での例外エラー
    Private Sub btnEx1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnEx1.Click

        Dim file As String = "c:\test.txt"

        Try
            System.IO.File.Copy(file, file)
        Catch ex As Exception
            ExceptionRun(New StackFrame(True), ex)
        End Try

    End Sub

    '【テスト②】同じクラスの別メソッドでの例外エラー
    Private Sub btnEx2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnEx2.Click

        Try
            'try～catchなし
            'Test()

            'try～catchあり
            Test2()

        Catch ex As Exception
            ExceptionRun(New StackFrame(True), ex)
        End Try

    End Sub

    'メソッド
    Private Sub Test()

        Dim file As String = "c:\test.txt"
        System.IO.File.Copy(file, file)

    End Sub

    'メソッド
    Private Sub Test2()

        Try
            Dim file As String = "c:\test.txt"
            System.IO.File.Copy(file, file)

        Catch ex As Exception
            'スローするだけだとこのメソッドでのエラー発生行は分からない
            'Throw ex

            '以下のようにすれば特定可能（メッセージは無しの場合はstring.emptyをセット）
            Throw New Exception("フォームでのTest2", ex)

        End Try

    End Sub

    '【テスト③】別のクラスの例外情報ありの例外エラー
    Private Sub btnEx3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnEx3.Click

        Try
            Test3()

        Catch ex As Exception
            ExceptionRun(New StackFrame(True), ex)
        End Try

    End Sub

    Public Sub Test3()

        Try
            Dim c As New Dummy
            c.Main()
            Throw New Exception

        Catch ex As Exception
            Throw New Exception("フォームでのTest3", ex)
        End Try

    End Sub

    '【テスト4】メソッド途中で自作例外エラーを発生させる
    Private Sub btnEx4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnEx4.Click

        Try
            GetData()

        Catch ex As Exception
            KLib.App.AppUtil.ExceptionRun(New StackFrame(True), ex, False)
        End Try

    End Sub

    Private Sub GetData()

        Try
            '例えばここでデータ取得処理
            Dim dt As New DataTable

            If dt.Rows.Count = 0 Then
                Dim ex As New Exception("GetCardNoでエラーが発生しました。" & KLib.Util.MessageUtil.DataBase.MSG_SELECTCOUNT_ZERO)
                ex.Data.Add("SQL", "SELECT * FROM DUAL")
                Throw ex
            End If

        Catch ex As Exception
            Throw New Exception(KLib.Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
        End Try

    End Sub


#End Region

    'デバッグ情報出力
    Private Sub btnInfo_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnInfo.Click

        'Dim msg As New List(Of String)

        'msg.Add(sql2)

        'For i As Integer = 1 To 10
        '    msg.Add("デバッグ情報" & i.ToString())
        'Next

        'LogUtil.Log.Output(New StackFrame(True), msg)

        KLib.App.Logging.Log.Output(New StackFrame(True), sql1)

    End Sub

    'アクセスログ
    Private Sub btnAccess_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnAccess.Click

        For i As Integer = 0 To 9
            KLib.App.Logging.Log.Output(New StackFrame(True), KLib.App.Logging.Log.AccessLog.AccBegin)
            System.Threading.Thread.Sleep(100)
            KLib.App.Logging.Log.Output(New StackFrame(True), KLib.App.Logging.Log.AccessLog.AccEnd)
        Next

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        KLib.App.Logging.Log.WriteFile("c:\log.txt", "msg")

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        KLib.App.Logging.Log.EventLog()

    End Sub

End Class
