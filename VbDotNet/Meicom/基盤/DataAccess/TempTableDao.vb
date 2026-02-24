Imports System.Text
Imports Entity
Imports Basis

Public Class TempTableDao
    Inherits SQLServerBaseDao

    Public Sub New(ByVal da As BaseSQLDataAccess)
        MyBase.New(da)
    End Sub

    Public Function DropTempTable(tableName As String) As Integer
        Dim cnt As Integer
        Dim sql As New StringBuilder
        sql.AppendLine($" DROP TABLE {tableName}")

        With DataAccess
            .Cmd.CommandText = sql.ToString()
            cnt = .ExecuteNonQuery()
        End With

        Return cnt
    End Function

    Public Function CreateTempTable() As Integer
        Dim cnt As Integer
        Dim sql As New StringBuilder
        sql.AppendLine(" CREATE TABLE TEMP_TABLE (")
        sql.AppendLine("     COL_SEQ INT NOT NULL")
        sql.AppendLine("   , COL_SEQ_SUB INT NOT NULL")
        sql.AppendLine("   , COL_INT INT")
        sql.AppendLine("   , COL_NUMERIC NUMERIC(5, 3)")
        sql.AppendLine("   , COL_FLOAT FLOAT(5)")
        sql.AppendLine("   , COL_CHAR CHAR(5)")
        sql.AppendLine("   , COL_VARCHAR VARCHAR(5)")
        sql.AppendLine("   , COL_NVARCHAR NVARCHAR(5)")
        sql.AppendLine("   , COL_DATE DATE")
        sql.AppendLine("   , COL_UPDATE_DATE DATE NOT NULL")
        sql.AppendLine("   , PRIMARY KEY (COL_SEQ, COL_SEQ_SUB)")
        sql.AppendLine(" )")

        With DataAccess
            .Cmd.CommandText = sql.ToString()
            cnt = .ExecuteNonQuery()
        End With

        Return cnt
    End Function

    Public Function ExistsTable(tableName As String) As Boolean

        Dim dt As DataTable
        Dim sql As String = $"
                SELECT tables.name FROM sys.tables
                WHERE tables.name = '{tableName}'
                "

        With DataAccess
            .Cmd.CommandText = sql
            dt = .Fill()
        End With

        If dt Is Nothing OrElse dt.Rows.Count = 0 Then
            Return False
        Else
            Return True
        End If

    End Function

    Public Function SelectTempTable(Optional ByVal cond As TempTable = Nothing) As List(Of TempTable)

        Dim list As List(Of TempTable)
        Dim sql As New StringBuilder

        sql.AppendLine("SELECT ")
        sql.AppendLine("  * ")
        sql.AppendLine("FROM ")
        sql.AppendLine("  TEMP_TABLE ")
        sql.AppendLine("WHERE 1=1 ")

        With DataAccess
            If cond IsNot Nothing Then
                If cond.ColSeq > 0 Then
                    sql.AppendLine("  COL_SEQ = @COL_SEQ ")
                    .AddBindParam("@COL_SEQ", cond.ColSeq)
                End If
                If cond.ColSeqSub > 0 Then
                    sql.AppendLine("  COL_SEQ_SUB = @COL_SEQ_SUB ")
                    .AddBindParam("@COL_SEQ_SUB", cond.ColSeqSub)
                End If
                If cond.ColInt IsNot Nothing Then
                    sql.AppendLine("  COL_INT = @COL_INT ")
                    .AddBindParam("@COL_INT", cond.ColInt)
                End If
                If cond.ColNumeric IsNot Nothing Then
                    sql.AppendLine("  COL_NUMERIC = @COL_NUMERIC ")
                    .AddBindParam("@COL_NUMERIC", cond.ColNumeric)
                End If
                If Not String.IsNullOrWhiteSpace(cond.ColChar) Then
                    sql.AppendLine("  COL_CHAR = @COL_CHAR ")
                    .AddBindParam("@COL_CHAR", cond.ColChar)
                End If
                If Not String.IsNullOrWhiteSpace(cond.ColVarchar) Then
                    sql.AppendLine("  COL_VARCHAR = @COL_VARCHAR ")
                    .AddBindParam("@COL_VARCHAR", cond.ColVarchar)
                End If
                If Not String.IsNullOrWhiteSpace(cond.ColNvarchar) Then
                    sql.AppendLine("  COL_NVARCHAR = @COL_NVARCHAR ")
                    .AddBindParam("@COL_NVARCHAR", cond.ColNvarchar)
                End If
            End If

            .Cmd.CommandText = sql.ToString()
            list = .ExecuteReader(Of TempTable)()
        End With

        Return list

    End Function

    Public Function DeleteTempTable(Optional ByVal cond As TempTable = Nothing) As Integer

        Dim cnt As Integer
        Dim sql As New StringBuilder
        sql.AppendLine("DELETE FROM TEMP_TABLE")
        sql.AppendLine("WHERE 1=1")

        With DataAccess
            If cond IsNot Nothing Then
                If cond.ColSeq > 0 Then
                    sql.AppendLine("  COL_SEQ = @COL_SEQ ")
                    .AddBindParam("@COL_SEQ", cond.ColSeq)
                End If
                If cond.ColSeqSub > 0 Then
                    sql.AppendLine("  COL_SEQ_SUB = @COL_SEQ_SUB ")
                    .AddBindParam("@COL_SEQ_SUB", cond.ColSeqSub)
                End If
                If cond.ColInt IsNot Nothing Then
                    sql.AppendLine("  COL_INT = @COL_INT ")
                    .AddBindParam("@COL_INT", cond.ColInt)
                End If
                If cond.ColNumeric IsNot Nothing Then
                    sql.AppendLine("  COL_NUMERIC = @COL_NUMERIC ")
                    .AddBindParam("@COL_NUMERIC", cond.ColNumeric)
                End If
                If Not String.IsNullOrWhiteSpace(cond.ColChar) Then
                    sql.AppendLine("  COL_CHAR = @COL_CHAR ")
                    .AddBindParam("@COL_CHAR", cond.ColChar)
                End If
                If Not String.IsNullOrWhiteSpace(cond.ColVarchar) Then
                    sql.AppendLine("  COL_VARCHAR = @COL_VARCHAR ")
                    .AddBindParam("@COL_VARCHAR", cond.ColVarchar)
                End If
                If Not String.IsNullOrWhiteSpace(cond.ColNvarchar) Then
                    sql.AppendLine("  COL_NVARCHAR = @COL_NVARCHAR ")
                    .AddBindParam("@COL_NVARCHAR", cond.ColNvarchar)
                End If
            End If

            .Cmd.CommandText = sql.ToString()
            cnt = .ExecuteNonQuery()
        End With

        Return cnt

    End Function

    Public Function InsertTempTable(rec As TempTable) As Integer

        Dim cnt As Integer
        Dim sql As New StringBuilder
        sql.AppendLine("INSERT INTO TEMP_TABLE ")
        sql.AppendLine("VALUES( ")
        sql.AppendLine(" @COL_SEQ")
        sql.AppendLine(",@COL_SEQ_SUB")
        sql.AppendLine(",@COL_INT")
        sql.AppendLine(",@COL_NUMERIC")
        sql.AppendLine(",@COL_FLOAT")
        sql.AppendLine(",@COL_CHAR")
        sql.AppendLine(",@COL_VARCHAR")
        sql.AppendLine(",@COL_NVARCHAR")
        sql.AppendLine(",@COL_DATE")
        sql.AppendLine(",@COL_UPDATE_DATE")
        sql.AppendLine(") ")

        With DataAccess
            .AddBindParam("@COL_SEQ", rec.ColSeq)
            .AddBindParam("@COL_SEQ_SUB", rec.ColSeqSub)
            .AddBindParam("@COL_INT", rec.ColInt)
            .AddBindParam("@COL_NUMERIC", rec.ColNumeric)
            .AddBindParam("@COL_FLOAT", rec.ColFloat)
            .AddBindParam("@COL_CHAR", rec.ColChar)
            .AddBindParam("@COL_VARCHAR", rec.ColVarchar)
            .AddBindParam("@COL_NVARCHAR", rec.ColNvarchar)
            .AddBindParam("@COL_DATE", rec.ColDate)
            .AddBindParam("@COL_UPDATE_DATE", rec.ColDate)

            .Cmd.CommandText = sql.ToString()
            cnt += .ExecuteNonQuery()
        End With

        Return cnt

    End Function

    Public Function UpdateTempTable(rec As TempTable) As Integer
        Dim cnt As Integer
        Dim sql As New StringBuilder
        sql.AppendLine("UPDATE TEMP_TABLE ")
        sql.AppendLine("SET ")
        sql.AppendLine(" COL_INT = @COL_INT")
        sql.AppendLine(",COL_NUMERIC = @COL_NUMERIC")
        sql.AppendLine(",COL_FLOAT = @COL_FLOAT")
        sql.AppendLine(",COL_CHAR = @COL_CHAR")
        sql.AppendLine(",COL_VARCHAR = @COL_VARCHAR")
        sql.AppendLine(",COL_NVARCHAR = @COL_NVARCHAR")
        sql.AppendLine(",COL_DATE = @COL_DATE")
        sql.AppendLine("WHERE 1=1")
        sql.AppendLine("  AND COL_SEQ = @COL_SEQ ")
        sql.AppendLine("  AND COL_SEQ_SUB = @COL_SEQ_SUB ")

        With DataAccess
            .AddBindParam("@COL_SEQ", rec.ColSeq)
            .AddBindParam("@COL_SEQ_SUB", rec.ColSeqSub)
            .AddBindParam("@COL_INT", rec.ColInt)
            .AddBindParam("@COL_NUMERIC", rec.ColNumeric)
            .AddBindParam("@COL_FLOAT", rec.ColFloat)
            .AddBindParam("@COL_CHAR", rec.ColChar)
            .AddBindParam("@COL_VARCHAR", rec.ColVarchar)
            .AddBindParam("@COL_NVARCHAR", rec.ColNvarchar)
            .AddBindParam("@COL_DATE", rec.ColDate)

            .Cmd.CommandText = sql.ToString()
            cnt += .ExecuteNonQuery()
        End With

        Return cnt
    End Function

End Class