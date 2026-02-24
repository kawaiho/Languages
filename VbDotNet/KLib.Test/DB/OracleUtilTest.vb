Imports System.Text
Imports System.Configuration
Imports System.Data.OracleClient

Public Class OracleUtilTest

    Private Shared _Con As String = String.Empty
    Private Shared _DB As KLib.DB.OracleUtil
    Private Shared _Schemas As New List(Of String)

    Public Shared Sub TestRun()

        _Schemas.Add(ConfigurationManager.AppSettings("schema1"))
        _Schemas.Add(ConfigurationManager.AppSettings("schema2"))

        _Con = ConfigurationManager.AppSettings("DBConnectionForDebug")
        _DB = New KLib.DB.OracleUtil(_Con)

        SelectTest()
        'UpdateTest()
        'UpdateTest_Para()

    End Sub

    Private Shared Sub SelectTest()

        Dim sql As New StringBuilder
        Dim strSql(1) As String
        Dim dt As DataTable

        sql.Length = 0
        sql.Append("SELECT COUNT(*) FROM {0}.T_HANKEI")
        strSql(0) = sql.ToString()

        sql.Length = 0
        sql.Append("SELECT COUNT(HACHDNO) FROM {0}.T_HACHUH")
        strSql(1) = sql.ToString()

        _DB.StartConnection()
        dt = _DB.GetDataTable(String.Format(strSql(0), _Schemas(0)))
        KLib.DebugUtil.Dw.Out(dt)

        dt = _DB.GetDataTable(String.Format(strSql(1), _Schemas(1)))
        KLib.DebugUtil.Dw.Out(dt)

        _DB.StopConnection()

    End Sub

    Private Shared Sub UpdateTest()

        Dim sql As New StringBuilder

        Try
            sql.Length = 0
            sql.Append("DELETE FROM T_HANKEI")

            _DB.StartConnection()
            _DB.BeginTransaction()
            _DB.Update(sql.ToString())
            _DB.CommitTransaction()

        Catch ex As Exception
            _DB.RollbackTransaction()
            Throw ex
        Finally
            _DB.StopConnection()
        End Try

    End Sub

    Private Shared Sub UpdateTest_Para()

        Dim sql As New StringBuilder
        Dim strSql As String = String.Empty
        Dim params As List(Of OracleParameter)

        Dim now As DateTime
        Dim intDate As Integer
        Dim intTime As Integer

        Try
            now = DateTime.Now
            intDate = CInt(now.ToString("yyyyMMdd"))
            intTime = CInt(now.ToString("HHmmss"))

            sql.Length = 0
            sql.Append(" INSERT INTO")
            sql.Append(" T_HANKEI")
            sql.Append(" (")
            sql.Append("  PROMONO")
            sql.Append(" ,CATHKDT")
            sql.Append(" ,UPDATDT")
            sql.Append(" ,UPDATTM")
            sql.Append(" ,CREATDT")
            sql.Append(" ,CREATTM")
            sql.Append(" ) VALUES(")
            sql.Append("  :PROMONO")
            sql.Append(" ,:CATHKDT")
            sql.Append(" ,:UPDATDT")
            sql.Append(" ,:UPDATTM")
            sql.Append(" ,:CREATDT")
            sql.Append(" ,:CREATTM")
            sql.Append(" )")

            strSql = sql.ToString()

            _DB.StartConnection()
            _DB.BeginTransaction()

            For ind As Integer = 0 To 1

                params = New List(Of OracleParameter)

                params.Add(KLib.DB.OracleUtil.NewParameter("PROMONO", ind))
                params.Add(KLib.DB.OracleUtil.NewParameter("CATHKDT", ""))
                '更新日付
                params.Add(KLib.DB.OracleUtil.NewParameter("UPDATDT", intDate))
                '更新時刻
                params.Add(KLib.DB.OracleUtil.NewParameter("UPDATTM", intTime))
                '作成日付
                params.Add(KLib.DB.OracleUtil.NewParameter("CREATDT", intDate))
                '作成時刻
                params.Add(KLib.DB.OracleUtil.NewParameter("CREATTM", intTime))

                _DB.Update(strSql, params)
            Next

            _DB.CommitTransaction()

        Catch ex As Exception
            _DB.RollbackTransaction()
            Throw ex
        Finally
            _DB.StopConnection()
        End Try

    End Sub


End Class
