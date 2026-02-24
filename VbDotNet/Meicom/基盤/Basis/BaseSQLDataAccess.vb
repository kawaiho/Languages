Imports Meicom.Afw.Utility.Utilities
Imports System.Data.SqlClient
Imports System.Reflection
Imports System.Text.RegularExpressions

''' <summary>
''' データアクセスベースクラス
''' </summary>
''' <remarks>
''' .NET Framework SQL Server 用データ プロバイダーを使用
''' 名鉄生活創建　就労システムのOracleDataProviderAccessをベースにSQLServer版を作成
''' </remarks>
Public Class BaseSQLDataAccess
    Implements IDisposable

#Region "変数・列挙型"

    Enum EntityNameStyle
        PascalCase
        SnakeCase
    End Enum
#End Region

#Region "プロパティ"

    Public ReadOnly Property ConnectionString As String =
        "Data Source=MWTMADDEV1\SQLEXPRESS;Initial Catalog=kw21;Integrated Security=False;User ID=mcsuser;Password=mcs"

    ''' <summary>
    ''' SQLコネクション
    ''' </summary>
    Public Property Con() As SqlConnection

    ''' <summary>
    ''' SQLトランザクション
    ''' </summary>
    Public Property Txn() As SqlTransaction

    ''' <summary>
    ''' SQLコマンド
    ''' </summary>
    Public Property Cmd() As SqlCommand

    ''' <summary>
    ''' 更新値がNothingの扱い
    ''' </summary>
    ''' <remarks>
    ''' True:NothingをNULLで更新
    ''' False:Nothingを空文字で更新
    ''' </remarks>
    Public Property NothingToDBNull As Boolean = True

    ''' <summary>
    ''' 更新値が空文字の扱い（スペースは空文字扱い）
    ''' </summary>
    ''' <remarks>
    ''' True:空文字をNULLで更新
    ''' False:空文字は空文字で更新
    ''' </remarks>
    Public Property EmptyToDBNull As Boolean = False

    ''' <summary>
    ''' トランザクション分離レベル
    ''' </summary>
    ''' <returns></returns>
    Public Property IsolationLevel As IsolationLevel = IsolationLevel.ReadCommitted

    ''' <summary>
    ''' エンティティの命名規則
    ''' </summary>
    ''' <returns></returns>
    Public Property EntityNameStyleValue As EntityNameStyle = EntityNameStyle.PascalCase

#End Region

#Region "コンストラクタ"
    Public Sub New()
    End Sub

#End Region

#Region "メソッド"

    Public Sub Connect()
        Con = New SqlConnection
        Con.ConnectionString = ConnectionString
        Con.Open()
        Cmd = New SqlCommand("", Con)
    End Sub

    Public Sub Disconnect()
        EndTran()

        If Con IsNot Nothing Then
            Con.Close()
            Con = Nothing
        End If
    End Sub

    Public Sub BeginTran()
        If Con Is Nothing Then
            Throw New Exception("コネクションが作成されていません。")
        Else
            Txn = Con.BeginTransaction(IsolationLevel)
        End If
    End Sub

    Public Sub EndTran()
        If Txn IsNot Nothing Then
            Txn.Dispose()
        End If
    End Sub

    Public Sub Commit()
        If Cmd.Transaction IsNot Nothing Then
            Txn.Commit()
        End If
    End Sub

    Public Sub Rollback()
        If Cmd.Transaction IsNot Nothing Then
            Txn.Rollback()
        End If
    End Sub

    Sub AddBindParam(name As String, value As Object)
        If Cmd Is Nothing Then
            Throw New Exception("SQLコマンドが作成されていません。")
        End If

        Dim val As Object

        If value Is Nothing Then
            If NothingToDBNull Then
                val = DBNull.Value
            Else
                val = ""
            End If
        ElseIf String.IsNullOrWhiteSpace(value.ToString) Then
            If EmptyToDBNull Then
                val = DBNull.Value
            Else
                val = ""
            End If
        Else
            val = value
        End If

        Cmd.Parameters.AddWithValue(name, val)
    End Sub

    ''' <summary>
    ''' コマンドオブジェクトを実行します
    ''' </summary>
    ''' <returns>処理件数</returns>
    Public Function ExecuteNonQuery() As Integer

        Try
            If Txn IsNot Nothing Then
                Cmd.Transaction = Txn
            End If

            Return Cmd.ExecuteNonQuery()
        Finally
            Cmd.Parameters.Clear()
        End Try

    End Function

    ''' <summary>
    ''' データを抽出します
    ''' </summary>
    ''' <typeparam name="TClass"></typeparam>
    ''' <returns>エンティティリスト</returns>
    ''' <remarks>
    ''' 取得データをエンティティへ自動でセットします
    ''' </remarks>
    Public Function ExecuteReader(Of TClass As New)() As List(Of TClass)

        Dim resultList As New List(Of TClass)
        Dim resultData As New TClass
        Dim t As Type = resultData.GetType
        'Dim properties() As PropertyInfo = t.GetProperties
        Dim pname As String = String.Empty

        Try
            Dim dr As SqlDataReader = Cmd.ExecuteReader

            Do While dr.Read
                resultData = New TClass

                For i As Integer = 0 To dr.FieldCount - 1
                    If EntityNameStyleValue = EntityNameStyle.PascalCase Then
                        pname = StringUtil.ToPascalCase(dr.GetName(i))
                    Else
                        pname = dr.GetName(i)
                    End If

                    Dim pi As PropertyInfo = t.GetProperty(pname)
                    If (pi IsNot Nothing) AndAlso (dr(i) IsNot DBNull.Value) Then
                        pi.SetValue(resultData, dr(i))
                    End If
                Next
                resultList.Add(resultData)
            Loop

            dr.Close()
        Finally
            Cmd.Parameters.Clear()
        End Try

        Return resultList

    End Function

    ''' <summary>
    ''' データを抽出します
    ''' </summary>
    ''' <returns>データテーブル</returns>
    ''' <remarks>
    ''' 取得データをエンティティへ自動でセットします
    ''' </remarks>
    Public Function Fill() As DataTable
        Dim adp As SqlDataAdapter
        Dim tbl As New DataTable
        Dim cnt As Integer

        Try
            adp = New SqlDataAdapter(Cmd)
            cnt = adp.Fill(tbl)
        Finally
            Cmd.Parameters.Clear()
        End Try

        Return tbl
    End Function

#End Region

#Region "値を変換"

    '''' <summary>
    '''' キャメルケースの文字列からスネークケースの文字列に変換します
    '''' </summary>
    '''' <param name="val"></param>
    '''' <returns></returns>
    '''' <remarks>CamelCase→CAMEL_CASE
    '''' </remarks>
    'Private Function ToSnakeCase(ByVal val As String) As String
    '    Dim regex = New Regex("[a-z][A-Z]")
    '    Return regex.Replace(val, Function(s) $"{s.Groups(0).Value(0)}_{s.Groups(0).Value(1)}").ToUpper()
    'End Function

    '''' <summary>
    '''' スネークケースの文字列からパスカルケースの文字列に変換します
    '''' </summary>
    '''' <param name="val"></param>
    '''' <returns></returns>
    '''' <remarks>SNAKE_CASE→SnakeCase
    '''' </remarks>
    'Private Function ToPascalCase(ByVal val As String) As String
    '    Dim s1 = val.ToLower.Replace("_", " ")
    '    Dim s2 = Regex.Replace(s1, "\b[a-z]", Function(r) r.Value.ToUpper)
    '    Return s2.Replace(" ", "")
    'End Function

    Public Function GetString(ByVal dt As DataTable, ByVal row As Integer, ByVal col As String) As String

        If dt.Rows(row).Item(col) Is DBNull.Value Then
            Return ""
        Else
            Return CType(dt.Rows(row).Item(col), String)
        End If

    End Function

    Public Function GetInteger(ByVal dt As DataTable, ByVal row As Integer, ByVal col As String) As Integer

        If dt.Rows(row).Item(col) Is DBNull.Value Then
            Return Nothing
        Else
            Return CType(dt.Rows(row).Item(col), Integer)
        End If

    End Function

    Public Function GetDecimal(ByVal dt As DataTable, ByVal row As Integer, ByVal col As String) As Decimal

        If dt.Rows(row).Item(col) Is DBNull.Value Then
            Return Nothing
        Else
            Return CType(dt.Rows(row).Item(col), Decimal)
        End If

    End Function

    Public Function GetDate(ByVal dt As DataTable, ByVal row As Integer, ByVal col As String) As DateTime

        If dt.Rows(row).Item(col) Is DBNull.Value Then
            Return Nothing
        Else
            Return CType(dt.Rows(row).Item(col), Date)
        End If

    End Function

#End Region

#Region "IDisposable Support"
    Private disposedValue As Boolean

    Protected Overridable Sub Dispose(disposing As Boolean)
        If Not disposedValue Then
            If disposing Then
            End If
        End If
        disposedValue = True
    End Sub

    Public Sub Dispose() Implements IDisposable.Dispose
        Dispose(True)
    End Sub

#End Region

End Class
