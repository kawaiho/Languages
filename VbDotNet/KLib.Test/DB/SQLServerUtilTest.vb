Imports System.Data.SqlClient
Imports System.Windows.Forms

Public Class SQLServerUtilTest

    Private con As String = "Data Source=localhost\sqlexpress; Database=Tennis;Trusted_Connection=SSPI; Persist Security Info=True;"

    '複数メソッドで共有して使用する場合
    Private _db As KLib.DB.SQLSeverUtil

    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。
        _db = New KLib.DB.SQLSeverUtil(con)

    End Sub
#Region "データ取得"

    'データテーブルを取得
    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim sql As String = String.Empty
        Dim protoSql As String = "SELECT CD_USER, NM_USER, AUTHORITY FROM MT_USER WHERE	DELETE_FLAG = 0"

        sql = String.Format(protoSql)

        Dim dt As DataTable = Nothing
        Dim c As New KLib.DB.SQLSeverUtil(con)

        Try
            dt = c.GetDataTable(sql)
            MessageBox.Show(dt.Rows.Count & "件のレコードを取得しました。", "データ抽出", MessageBoxButtons.OK, MessageBoxIcon.Information)
            KLib.DebugUtil.Dw.Out(dt)

        Catch ex As Exception
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            'DebugWrite.Ex(ex)
            Exit Sub

        Finally
            If dt IsNot Nothing Then
                dt.Dispose()
            End If

        End Try

    End Sub

    '指定テーブル列の最大値を返す
    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click

        Dim c As New KLib.DB.SQLSeverUtil(con)

        Try
            Dim i As Integer = c.GetMaxValue("TEST_TABLE2", "COL1") + 1

            MessageBox.Show("取得しました。", "データ抽出", MessageBoxButtons.OK, MessageBoxIcon.Information)
            Console.WriteLine(i)

        Catch ex As Exception
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        End Try

    End Sub

    'ストアドプロシージャでデータ取得
    Private Sub Button8_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button8.Click

        Dim dt As DataTable = Nothing
        Dim c As New KLib.DB.SQLSeverUtil(con)
        Dim cmd As New SqlCommand

        Try
            cmd.CommandType = CommandType.StoredProcedure

            'パラメータなし
            dt = c.GetDataTableByStored("select_data2")

            'パラメータあり１
            'cmd.Parameters.Add(New SqlParameter("@cd_court", 13))
            'dt = c.GetDataTable_StoredProcedure("select_data_p1", , cmd)

            'パラメータあり２
            'cmd.Parameters.Add(New SqlParameter("@nm_court", "コート"))
            'cmd.Parameters.Add(New SqlParameter("@ki_charge", 500))
            'dt = c.GetDataTable_StoredProcedure("select_data_p2", , cmd)

            MessageBox.Show(dt.Rows.Count & "件のレコードを取得しました。", "データ抽出", MessageBoxButtons.OK, MessageBoxIcon.Information)
            KLib.DebugUtil.Dw.Out(dt)

        Catch ex As Exception
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Finally
            If dt IsNot Nothing Then
                dt.Dispose()
            End If
        End Try

    End Sub

#End Region

    Private Sub Button6_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button6.Click

        'Dim sql As String = String.Empty
        'Dim protoSql As String = "UPDATE TEST_DataType SET col_image = @Img1 WHERE col_bigint = '{0}'"
        'Dim img1 As Byte() = Nothing

        'sql = String.Format(protoSql, 100)

        'Dim c As New DBAccess(con)

        'Try
        '    c.UpdateImage(sql, img1)
        '    MessageBox.Show(c.UpdateCount.ToString() & "件のレコードを更新しました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)

        'Catch ex As DbNoUpdateException
        '    '更新なしでも問題ないならこのCatch文を追加する

        'Catch ex As Exception
        '    Dim myEx As New MyException(String.Empty, ex)
        '    KLib.LogUtil.Log.Output(New StackFrame(True), myEx)
        '    KLib.Forms.MyMessage.ShowExceptionMessaage(myEx)
        '    Exit Sub

        'Finally

        'End Try

    End Sub

#Region "データ更新"

    '1つのSQLで更新
    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim sql As String = String.Empty
        Dim protoSql As String = "UPDATE TEST_TABLE2 SET COL2 = '{0}' WHERE COL1 = {1}"
        sql = String.Format(protoSql, "B", 1)

        Dim c As New KLib.DB.SQLSeverUtil(con)

        Try
            c.Update(sql, KLib.DB.SQLSeverUtil.DBAccessOption.package, 1)
            MessageBox.Show(c.UpdateCount.ToString() & "件のレコードを更新しました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)

        Catch ex As Exception
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub

        Finally

        End Try

    End Sub

    '複数のSQLで更新
    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Dim listSql As New List(Of String)
        listSql.Add("UPDATE TEST_TABLE2 SET COL2 = 100 WHERE COL1 = 1")
        listSql.Add("UPDATE TEST_TABLE2 SET COL2 = 200 WHERE COL1 = 2")

        Dim c As New KLib.DB.SQLSeverUtil(con)

        Try
            c.UpdateMulti(listSql, KLib.DB.SQLSeverUtil.DBAccessOption.package, 1)
            MessageBox.Show(c.UpdateCount_multi.Length.ToString() & "回の更新処理をしました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)

            For Each cnt As Integer In c.UpdateCount_multi
                Console.WriteLine("{0}件の更新", cnt)
            Next

        Catch ex As Exception
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub

        Finally

        End Try

    End Sub

    'ストアドプロシージャでデータ更新
    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        Dim c As New KLib.DB.SQLSeverUtil(con)
        Dim cmd As New SqlCommand
        'Dim p As New SqlParameter

        Try
            cmd.CommandType = CommandType.StoredProcedure

            Dim p1 As New SqlParameter
            p1.ParameterName = "@error_code"
            p1.SqlDbType = SqlDbType.Int
            p1.Direction = ParameterDirection.Output
            cmd.Parameters.Add(p1)

            Dim p2 As New SqlParameter
            p2.ParameterName = "@error_desc"
            p2.SqlDbType = SqlDbType.VarChar
            p2.Size = 256
            p2.Direction = ParameterDirection.Output
            cmd.Parameters.Add(p2)

            cmd.Parameters.Add(New SqlParameter("@arg_cd", 2))
            'cmd.Parameters.Add(New SqlParameter("@col_varchar", "あ"))
            'cmd.Parameters.Add(New SqlParameter("@col_tinyint", 10))
            'cmd.Parameters.Add(New SqlParameter("@col_smallint", 100))
            'cmd.Parameters.Add(New SqlParameter("@col_datetime", Now()))

            'パラメータあり１
            c.UpdateByStored("TEST_TABLE_UPD2", KLib.DB.SQLSeverUtil.DBAccessOption.package, 1, cmd)

            'パラメータなし
            'dt = c.GetDataTable_StoredProcedure("select_data2")

            'パラメータあり２
            'cmd.Parameters.Add(New SqlParameter("@nm_court", "コート"))
            'cmd.Parameters.Add(New SqlParameter("@ki_charge", 500))
            'dt = c.GetDataTable_StoredProcedure("select_data_p2", , cmd)

            MessageBox.Show("ストアドプロシージャのデータ更新が正常に終了しました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)
            Console.WriteLine("終了コード：{0}", c.StoredResult.ToString())

        Catch ex As KLib.DB.StoredProcedureException
            ex.Data.Add("Error Code", cmd.Parameters("@error_code").Value)
            ex.Data.Add("Error Desc", cmd.Parameters("@error_desc").Value)
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Catch ex As Exception
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        End Try

    End Sub


#End Region

#Region "データ更新（コネクションとトランザクションは別）"

    Private Sub Button11_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button11.Click

        Dim sql As String = String.Empty
        Dim protoSql As String = String.Empty
        Dim c As New KLib.DB.SQLSeverUtil(con)

        Try
            'protoSql = "UPDATE TEST_TABLE2 SET COL2 = '{0}' WHERE COL1 = {1}"
            'sql = String.Format(protoSql, "A", 1)

            protoSql = "INSERT INTO TEST_TABLE(COL_INT) VALUES('{0}')"
            sql = String.Format(protoSql, 4)

            'protoSql = "DELETE FROM TEST_TABLE WHERE COL_INT='{0}'"
            'sql = String.Format(protoSql, 4)

            c.StartConnection()
            c.BeginTransaction()

            c.Update(sql, KLib.DB.SQLSeverUtil.DBAccessOption.notPackage)
            Console.WriteLine(c.UpdateCount)

            c.CommitTransaction()

            MessageBox.Show(c.UpdateCount.ToString() & "件のレコードを更新しました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)


        Catch ex As Exception
            c.RollbackTransaction()
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Finally
            c.StopConnection()
        End Try

    End Sub

    Private Sub Button10_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button10.Click
        Dim listSql As New List(Of String)

        listSql.Add("UPDATE TEST_TABLE2 SET COL2 = 100 WHERE COL1 = 1")
        listSql.Add("UPDATE TEST_TABLE2 SET COL2 = 200 WHERE COL1 = 2")

        Dim c As New KLib.DB.SQLSeverUtil(con)

        Try
            c.StartConnection()
            c.BeginTransaction()

            c.UpdateMulti(listSql, KLib.DB.SQLSeverUtil.DBAccessOption.notPackage)
            MessageBox.Show(c.UpdateCount_multi.Length.ToString() & "回の更新処理をしました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)

            c.CommitTransaction()

            For Each cnt As Integer In c.UpdateCount_multi
                Console.WriteLine("{0}件の更新", cnt)
            Next

        Catch ex As Exception
            c.RollbackTransaction()
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Finally
            c.StopConnection()
        End Try
    End Sub

    Private Sub Button9_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button9.Click

        Dim listSql As New List(Of String)
        listSql.Add("UPDATE TEST_TABLE2 SET COL2 = 1000 WHERE COL1 = 1")
        listSql.Add("UPDATE TEST_TABLE2 SET COL2 = 2000 WHERE COL1 = 2")

        Dim c As New KLib.DB.SQLSeverUtil(con)

        Try
            c.StartConnection()
            c.BeginTransaction()

            For i As Integer = 0 To listSql.Count - 1
                c.Update(listSql(i), KLib.DB.SQLSeverUtil.DBAccessOption.notPackage)
            Next

            MessageBox.Show("更新処理をしました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)

            c.CommitTransaction()

        Catch ex As Exception
            c.RollbackTransaction()
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Finally
            c.StopConnection()
        End Try

    End Sub

    Private Sub Button7_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button7.Click

        Dim c As New KLib.DB.SQLSeverUtil(con)
        Dim cmd As New SqlCommand
        'Dim p As New SqlParameter

        Try
            'コマンドの作成
            cmd.CommandType = CommandType.StoredProcedure

            Dim p1 As New SqlParameter
            p1.ParameterName = "@error_code"
            p1.SqlDbType = SqlDbType.Int
            p1.Direction = ParameterDirection.Output
            cmd.Parameters.Add(p1)

            Dim p2 As New SqlParameter
            p2.ParameterName = "@error_desc"
            p2.SqlDbType = SqlDbType.VarChar
            p2.Size = 256
            p2.Direction = ParameterDirection.Output
            cmd.Parameters.Add(p2)

            cmd.Parameters.Add(New SqlParameter("@arg_cd", 3))
            'cmd.Parameters.Add(New SqlParameter("@col_varchar", "あ"))
            'cmd.Parameters.Add(New SqlParameter("@col_tinyint", 10))
            'cmd.Parameters.Add(New SqlParameter("@col_smallint", 100))
            'cmd.Parameters.Add(New SqlParameter("@col_datetime", Now()))

            '開始
            c.StartConnection()
            c.BeginTransaction()

            'パラメータあり１
            c.UpdateByStored("TEST_TABLE_UPD2", KLib.DB.SQLSeverUtil.DBAccessOption.notPackage, , cmd)

            'パラメータなし
            'dt = c.GetDataTable_StoredProcedure("select_data2")

            'パラメータあり２
            'cmd.Parameters.Add(New SqlParameter("@nm_court", "コート"))
            'cmd.Parameters.Add(New SqlParameter("@ki_charge", 500))
            'dt = c.GetDataTable_StoredProcedure("select_data_p2", , cmd)

            c.CommitTransaction()

            MessageBox.Show("ストアドプロシージャのデータ更新が正常に終了しました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)
            Console.WriteLine("終了コード：{0}", c.StoredResult.ToString())

        Catch ex As KLib.DB.StoredProcedureException
            c.RollbackTransaction()
            ex.Data.Add("Error Code", cmd.Parameters("@error_code").Value)
            ex.Data.Add("Error Desc", cmd.Parameters("@error_desc").Value)
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Catch ex As Exception
            c.RollbackTransaction()
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Finally
            c.StopConnection()
        End Try

    End Sub

#End Region

    Private Sub Button12_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button12.Click

        'トランザクションの開始後の更新処理中に、アクセスする処理があるとタイムアウトになる
        'トランザクションの開始後であっても更新処理中でなければ、別のコネクションで更新コミット可能
        'システムのリソースが少なくなると行ロックからテーブルロックに自動的に変更（ロックエスカレーション機能）。

        Dim sql As String = String.Empty
        Dim protoSql As String = String.Empty
        Dim c As New KLib.DB.SQLSeverUtil(con)
        Dim dt As DataTable

        Try
            c.StartConnection()
            c.BeginTransaction()

            protoSql = "SELECT * FROM TEST_TABLE2 WHERE COL1 = 2"
            sql = String.Format(protoSql)
            dt = c.GetDataTable(sql, 3)

            protoSql = "UPDATE TEST_TABLE2 SET COL2 = '{0}' WHERE COL1 = {1}"
            sql = String.Format(protoSql, "C", 1)
            c.Update(sql, KLib.DB.SQLSeverUtil.DBAccessOption.notPackage, 3)

            protoSql = "SELECT * FROM TEST_TABLE2 WHERE COL1 = 2"
            sql = String.Format(protoSql)
            dt = c.GetDataTable(sql, 3)

            protoSql = "UPDATE TEST_TABLE2 SET COL2 = '{0}' WHERE COL1 = {1}"
            sql = String.Format(protoSql, "A", 1)
            c.Update(sql, KLib.DB.SQLSeverUtil.DBAccessOption.notPackage, 3)

            c.CommitTransaction()

            MessageBox.Show(c.UpdateCount.ToString() & "件のレコードを更新しました。", "レコード更新処理", MessageBoxButtons.OK, MessageBoxIcon.Information)

        Catch ex As Exception
            c.RollbackTransaction()
            'KLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'KLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        Finally
            c.StopConnection()
        End Try

    End Sub

End Class