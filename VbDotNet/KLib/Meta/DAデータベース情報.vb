Namespace Meta

    Public Class DAデータベース情報
        Inherits DB.DataAccessBasicClass

        Private _conv As New Util.String.Conversion

#Region "コンストラクタ"

        Public Sub New(ByVal db As DB.SQLSeverUtil)
            MyBase.New(db)
        End Sub

#End Region

        Public Function GetStoredInfo() As DataTable

            Try
                Dim dt As DataTable
                Dim sbSql As New StringBuilder

                sbSql.Append("SELECT ")
                sbSql.Append("	sys_o.name as name ")
                sbSql.Append(",	sys_c.text as text ")
                sbSql.Append("FROM ")
                sbSql.Append("	syscomments sys_c ")
                sbSql.Append(",	sysobjects  sys_o ")
                sbSql.Append("WHERE ")
                sbSql.Append("	sys_c.id = sys_o.id ")
                sbSql.Append("AND	sys_o.name like'sp_%' ")
                sbSql.Append("ORDER BY ")
                sbSql.Append("	sys_o.name ")
                sbSql.Append(",	sys_c.colid ")

                dt = DB.GetDataTable(sbSql.ToString)

                Return dt

            Catch ex As Exception
                Throw New Exception(Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
            End Try

        End Function

        Public Function GetTableInfo(ByVal tableName As String) As DataTable

            Try
                Dim dt As DataTable
                Dim sbSql As New StringBuilder

                sbSql.Append(" SELECT")
                sbSql.Append("     ORDINAL_POSITION")
                sbSql.Append("    ,COLUMN_NAME")
                sbSql.Append("    ,COLUMN_DEFAULT")
                sbSql.Append("    ,IS_NULLABLE")
                sbSql.Append("    ,DATA_TYPE")
                sbSql.Append("    ,CHARACTER_MAXIMUM_LENGTH")
                sbSql.Append("    ,NUMERIC_SCALE")
                sbSql.Append(" FROM")
                sbSql.Append("    INFORMATION_SCHEMA.COLUMNS")
                sbSql.Append(" WHERE")
                sbSql.Append("    TABLE_NAME =")
                sbSql.Append(_conv.AddSingleQuotation(tableName))

                dt = DB.GetDataTable(sbSql.ToString)

                Return dt

            Catch ex As Exception
                Throw New Exception(Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
            End Try

        End Function

    End Class

End Namespace
