Imports System.Data.SqlClient

Namespace DB

    '----------------------------------------------------------------------------------------------
    ' 名称　　：データベースアクセスクラス
    ' 詳細　　：
    '----------------------------------------------------------------------------------------------

    Public Class SQLSeverUtil

#Region "変数"

        '更新メソッド内で、コネクション接続とトランザクション処理を一緒に行わない場合に使用する
        Private _connection As SqlConnection = Nothing
        Private _transaction As SqlTransaction = Nothing
        Private _count As Integer = 1

#End Region

#Region "変数・プロパティ"

        '更新レコード件数
        Private _UpdateCount As Integer
        Public ReadOnly Property UpdateCount() As Integer
            Get
                Return _UpdateCount
            End Get
        End Property

        '更新レコード件数(複数の更新の場合)
        Private _UpdateCount_multi As Integer()
        Public ReadOnly Property UpdateCount_multi() As Integer()
            Get
                Return _UpdateCount_multi
            End Get
        End Property

        'ストアドプロシージャの実行結果
        Private _StoredResult As Integer
        Public ReadOnly Property StoredResult() As Integer
            Get
                Return _StoredResult
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        'DB接続文字列
        Private _StrCon As String = String.Empty

        ''' <summary>
        ''' コンストラクタ
        ''' </summary>
        ''' <param name="con">接続文字列</param>
        Public Sub New(ByVal con As String)
            _StrCon = con
        End Sub

#End Region

#Region "列挙型"

        'コネクションとトランザクションの方式
        Public Enum DBAccessOption
            package    'コネクション接続とトランザクション処理を一緒に行う
            notPackage 'コネクション接続とトランザクション処理は行わない
        End Enum

#End Region

#Region "トランザクション・コネクションの処理"

        '■コネクション

        ''' <summary>
        ''' コネクションを作成してOpen。作成済みならOpenのみ。
        ''' </summary>
        Public Sub StartConnection()

            Try
                If _connection Is Nothing Then
                    '新規作成
                    _connection = New SqlConnection(_StrCon)

                End If

                _connection.Open()

            Catch ex As Exception
                Throw New Exception("コネクションを開く処理", ex)
            End Try

        End Sub

        ''' <summary>
        ''' コネクションを閉じる
        ''' </summary>
        Public Sub StopConnection()

            Try
                If _connection Is Nothing Then
                    '続行可能な為、例外にしない
                    MessageBox.Show("コネクションが作成されていません。", "警告", MessageBoxButtons.OK, MessageBoxIcon.Warning)
                    Exit Sub
                End If

                If _connection.State = ConnectionState.Open Then
                    _connection.Close()
                Else
                    '続行可能な為、例外にしない
                    MessageBox.Show("オープンしていないコネクションを閉じようとしました。", "警告", MessageBoxButtons.OK, MessageBoxIcon.Warning)
                    Exit Sub
                End If

            Catch ex As Exception
                Throw New Exception("コネクションを閉じる処理", ex)
            End Try

        End Sub

        '■トランザクション

        ''' <summary>
        ''' トランザクション開始
        ''' </summary>
        Public Sub BeginTransaction()

            Try
                If _connection Is Nothing Then
                    '続行不可能な為、例外とする
                    Throw New DBAccessException("コネクションが作成されていません。")
                End If

                'その他の例外チェックは組み込まれた例外処理に任せる
                _transaction = _connection.BeginTransaction

            Catch ex As Exception
                Throw New Exception("トランザクション開始処理", ex)
            End Try

        End Sub

        ''' <summary>
        ''' コミット処理
        ''' </summary>
        Public Sub CommitTransaction()

            Try
                If _connection Is Nothing Then
                    '続行不可能な為、例外とする
                    Throw New DBAccessException("コネクションが作成されていません。")
                End If

                If _transaction Is Nothing Then
                    '続行不可能な為、例外とする
                    Throw New DBAccessException("トランザクションオブジェクトが作成されていません。")
                Else
                    _transaction.Commit()
                End If

            Catch ex As Exception
                Throw New Exception("コミット処理", ex)
            End Try

        End Sub

        ''' <summary>
        ''' ロールバック処理
        ''' </summary>
        Public Sub RollbackTransaction()

            Try
                If _connection Is Nothing Then
                    '続行不可能な為、例外とする
                    Throw New DBAccessException("コネクションが作成されていません。")
                End If

                If _transaction Is Nothing Then
                    '続行不可能な為、例外とする
                    Throw New DBAccessException("トランザクションオブジェクトが作成されていません。")
                Else
                    _transaction.Rollback()
                End If

            Catch ex As Exception
                Throw New Exception("ロールバック処理", ex)
            End Try

        End Sub

#End Region

#Region "データの取得"

        ''' <summary>
        ''' SQLを発行して、DataTableを取得する
        ''' </summary>
        ''' <param name="sql">発行するSQL文</param>
        ''' <param name="timeOut">時間切れにする時間。省略時は時間無制限</param>
        ''' <returns>取得したDataTable</returns>
        Public Function GetDataTable(ByVal sql As String, Optional ByVal timeOut As Short = 0) As DataTable

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using cmd As New SqlCommand
                Using da As New SqlDataAdapter
                    Using dt As New DataTable

                        'コネクションのインスタンスが作成されているかどうか
                        ' ⇒ 更新中の場合などは、true
                        ' ⇒ 更新中ではなくて、この抽出のみの場合は、false
                        Dim hasConnected As Boolean

                        Try
                            'コネクションの開始処理
                            If _connection IsNot Nothing Then
                                If _connection.State = ConnectionState.Open Then
                                    hasConnected = True
                                Else
                                    'クローズしている状態
                                    StartConnection()
                                    hasConnected = False
                                End If
                            Else
                                'インスタンスを作成してオープン
                                StartConnection()
                                hasConnected = False
                            End If

                            'MyStopWatch.TimeStart(_count.ToString())

                            'コマンドのセット
                            cmd.Connection = _connection
                            cmd.CommandText = sql
                            cmd.CommandType = CommandType.Text

                            'データアダプタのセット
                            da.SelectCommand = cmd
                            If timeOut <> 0 Then
                                '指定ありの場合
                                da.SelectCommand.CommandTimeout = timeOut
                            Else
                                '指定なしの場合
                                da.SelectCommand.CommandTimeout = 60
                            End If

                            If (hasConnected = True) AndAlso (_transaction IsNot Nothing) Then
                                da.SelectCommand.Transaction = _transaction
                            End If

                            da.Fill(dt)

                            Return dt

                        Catch ex As Exception
                            Dim ex2 As New Exception("データの取得処理で例外エラーが発生しました。", ex)
                            ex2.Data.Add("SQL", sql)
                            ex2.Data.Add("Connection", _connection.ConnectionString)
                            Throw ex2
                        Finally
                            'LogUtil.Log.Output(New StackFrame(True), sql)
                            _count += 1
                            'MyStopWatch.TimeStop()

                            If Not hasConnected Then
                                'コネクションの終了処理
                                StopConnection()
                            End If
                        End Try
                    End Using
                End Using
            End Using

        End Function

        ''' <summary>
        ''' ストアドプロシージャで、DataTableを取得する
        ''' </summary>
        ''' <param name="sql">発行するストアドプロシージャの名称</param>
        ''' <param name="timeOut">時間切れにする時間。省略時は時間無制限</param>
        ''' <returns>取得したDataTable</returns>
        Public Function GetDataTableByStored(ByVal sql As String, Optional ByVal timeOut As Short = 0, Optional ByVal cmd As SqlCommand = Nothing) As DataTable

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using da As New SqlDataAdapter
                Using dt As New DataTable

                    Dim hasConnected As Boolean

                    Try
                        'コネクションの開始処理
                        If _connection IsNot Nothing Then
                            If _connection.State = ConnectionState.Open Then
                                hasConnected = True
                            Else
                                'クローズしている状態
                                StartConnection()
                                hasConnected = False
                            End If
                        Else
                            'インスタンスを作成してオープン
                            StartConnection()
                            hasConnected = False
                        End If

                        '引数にコマンド無いなら作成
                        If cmd Is Nothing Then
                            cmd = New SqlCommand
                        End If

                        'コマンドのセット
                        cmd.Connection = _connection
                        cmd.CommandText = sql
                        cmd.CommandType = CommandType.StoredProcedure

                        'データアダプタのセット
                        da.SelectCommand = cmd
                        If timeOut <> 0 Then
                            '指定ありの場合
                            da.SelectCommand.CommandTimeout = timeOut
                        Else
                            '指定なしの場合
                            da.SelectCommand.CommandTimeout = 60
                        End If

                        If (hasConnected = True) AndAlso (_transaction IsNot Nothing) Then
                            da.SelectCommand.Transaction = _transaction
                        End If

                        'データ取得
                        da.Fill(dt)
                        Return dt

                    Catch ex As Exception
                        Dim ex2 As New Exception("データの取得処理で例外エラーが発生しました。", ex)
                        ex2.Data.Add("SQL", sql)
                        Throw ex2
                    Finally
                        'LogUtil.Log.Output(New StackFrame(True), sql)

                        If cmd IsNot Nothing Then
                            cmd.Dispose()
                        End If

                        If Not hasConnected Then
                            'コネクションの終了処理
                            StopConnection()
                        End If

                    End Try
                End Using
            End Using

        End Function

        ''' <summary>
        ''' 指定テーブル列の最大値を返す（列は数値型を指定）
        ''' </summary>
        ''' <param name="tableName">テーブル名</param>
        ''' <param name="columnName">列名</param>
        ''' <returns>取得した最大値</returns>
        Public Function GetMaxValue(ByVal tableName As String, ByVal columnName As String) As Integer

            Using cmd As New SqlCommand
                Using da As New SqlDataAdapter
                    Using dt As New DataTable

                        Dim hasConnected As Boolean
                        Dim MaxId As Integer = 0

                        'SQL文
                        Dim Sql As String = String.Empty
                        Dim Sql_where As String = String.Empty

                        Sql = "SELECT  MAX(" & columnName & ") AS MAX FROM " & tableName

                        Try
                            'コネクションの開始処理
                            If _connection IsNot Nothing Then
                                If _connection.State = ConnectionState.Open Then
                                    hasConnected = True
                                Else
                                    'クローズしている状態
                                    StartConnection()
                                    hasConnected = False
                                End If
                            Else
                                'インスタンスを作成してオープン
                                StartConnection()
                                hasConnected = False
                            End If

                            'コマンドのセット
                            cmd.Connection = _connection
                            cmd.CommandText = Sql

                            'データアダプタのセット
                            da.SelectCommand = cmd
                            If (hasConnected = True) AndAlso (_transaction IsNot Nothing) Then
                                da.SelectCommand.Transaction = _transaction
                            End If

                            '実行
                            da.Fill(dt)

                            If IsNumeric(dt.Rows(0)("MAX")) Then
                                MaxId = Convert.ToInt32(dt.Rows(0)("MAX"))
                            End If

                        Catch ex As Exception
                            Dim ex2 As New Exception("データの取得処理で例外エラーが発生しました。", ex)
                            ex2.Data.Add("テーブル名", tableName)
                            ex2.Data.Add("列名", columnName)
                            Throw ex2
                        Finally
                            'LogUtil.Log.Output(New StackFrame(True), Sql)

                            If Not hasConnected Then
                                'コネクションの終了処理
                                StopConnection()
                            End If
                        End Try

                        Return MaxId

                    End Using
                End Using
            End Using

        End Function

        ''' <summary>
        ''' コンボボックス用のデータテーブルを取得する。
        ''' データ件数がゼロの場合は、"no data"を追加して返す。
        ''' </summary>
        ''' <param name="sql">発行するSQL文</param>
        ''' <returns>取得したDataTable</returns>
        Public Function GetDataTableForCombo(ByVal Sql As String) As DataTable

            Using cmd As New SqlCommand
                Using da As New SqlDataAdapter
                    Using dt As New DataTable

                        Dim hasConnected As Boolean

                        Try
                            'コネクションの開始処理
                            If _connection IsNot Nothing Then
                                If _connection.State = ConnectionState.Open Then
                                    hasConnected = True
                                Else
                                    'クローズしている状態
                                    StartConnection()
                                    hasConnected = False
                                End If
                            Else
                                'インスタンスを作成してオープン
                                StartConnection()
                                hasConnected = False
                            End If

                            'コマンドのセット
                            cmd.Connection = _connection
                            cmd.CommandText = Sql
                            cmd.CommandType = CommandType.Text

                            'データアダプタのセット
                            da.SelectCommand = cmd
                            If (hasConnected = True) AndAlso (_transaction IsNot Nothing) Then
                                da.SelectCommand.Transaction = _transaction
                            End If

                            '実行
                            da.Fill(dt)

                            Dim row As DataRow = dt.NewRow

                            If dt.Rows.Count = 0 Then 'データ件数がゼロの場合

                                row(0) = "-1"
                                row(1) = "no data"

                                'データテーブルの先頭に設定なしを追加しておく
                                dt.Rows.InsertAt(row, 0)

                            End If

                        Catch ex As Exception
                            Dim ex2 As New Exception("データの取得処理で例外エラーが発生しました。", ex)
                            ex2.Data.Add("SQL", Sql)
                            Throw ex2

                        Finally
                            'LogUtil.Log.Output(New StackFrame(True), Sql)

                            If Not hasConnected Then
                                'コネクションの終了処理
                                StopConnection()
                            End If

                        End Try

                        Return dt

                    End Using
                End Using
            End Using

        End Function

#End Region

#Region "データの更新"

        '■更新処理

        ''' <summary>
        ''' SQLを発行して更新する（挿入、更新、削除）。
        ''' </summary>
        ''' <param name="sql">発行するSQL文</param>
        ''' <param name="dbAccessOption">コネクションとトランザクションの方式。
        ''' コネクション接続とトランザクション処理を同メソッド内で行うかどうか。
        ''' <param name="timeOut">時間切れにする時間。省略時は時間無制限</param>
        ''' </param>
        Public Sub Update( _
          ByVal sql As String _
        , Optional ByVal dbAccessOption As DBAccessOption = DBAccessOption.notPackage _
        , Optional ByVal timeOut As Short = 0 _
        )

            If dbAccessOption = DB.SQLSeverUtil.DBAccessOption.package Then
                Update_package(sql, timeOut)
            Else
                Update_notPackage(sql, timeOut)
            End If

        End Sub

        '更新（コネクションとトランザクションの一括処理する）
        Private Sub Update_package(ByVal sql As String, ByVal timeOut As Short)

            '更新件数をゼロにしておく
            _UpdateCount = 0

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using cn As New SqlConnection

                Try
                    'コネクションオープン
                    '⇒トランザクションを使用する為、ここでオープンする
                    cn.ConnectionString = _StrCon
                    cn.Open()
                Catch ex As Exception
                    Dim ex2 As New Exception("データベースアクセスでエラーが発生しました。", ex)
                    Throw ex2
                End Try

                Using cmd As New SqlCommand
                    Using tran As SqlTransaction = cn.BeginTransaction()

                        Try
                            'コマンドのセット
                            cmd.Connection = cn
                            cmd.CommandText = sql
                            cmd.Transaction = tran
                            If timeOut <> 0 Then
                                'タイムアウト指定
                                cmd.CommandTimeout = timeOut
                            End If

                            _UpdateCount = cmd.ExecuteNonQuery()

                            tran.Commit()

                        Catch ex As Exception
                            tran.Rollback()
                            Dim ex2 As New Exception("データの更新処理で例外エラーが発生しました。", ex)
                            ex2.Data.Add("SQL", sql)
                            Throw ex2
                        Finally
                            'LogUtil.Log.Output(New StackFrame(True), sql)

                            If cn IsNot Nothing Then
                                cn.Close()
                            End If
                        End Try

                    End Using
                End Using
            End Using

        End Sub

        '更新（コネクションとトランザクションの一括処理しない）
        Private Sub Update_notPackage(ByVal sql As String, Optional ByVal timeOut As Short = 0)

            '更新件数をゼロにしておく
            _UpdateCount = 0

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する

            Using cmd As New SqlCommand

                Try
                    'コマンドのセット
                    cmd.Connection = _connection
                    cmd.CommandText = sql
                    cmd.Transaction = _transaction

                    If timeOut <> 0 Then
                        'タイムアウト指定
                        cmd.CommandTimeout = timeOut
                    End If

                    _UpdateCount = cmd.ExecuteNonQuery()

                Catch ex As Exception
                    Dim ex2 As New Exception("データの更新処理で例外エラーが発生しました。", ex)
                    ex2.Data.Add("SQL", sql)
                    Throw ex2
                Finally
                    'LogUtil.Log.Output(New StackFrame(True), sql)
                End Try

            End Using

        End Sub

        '■更新処理（複数）

        ''' <summary>
        ''' 複数のSQLを発行して更新する。（挿入、更新、削除）
        ''' </summary>
        ''' <param name="listSql">発行するSQL文</param>
        ''' <param name="dbAccessOption">コネクションとトランザクションの方式。
        ''' コネクション接続とトランザクション処理を同メソッド内で行うかどうか。
        ''' <param name="timeOut">時間切れにする時間。省略時は時間無制限</param>
        ''' </param>
        Public Sub UpdateMulti( _
          ByVal listSql As List(Of String) _
        , Optional ByVal dbAccessOption As DBAccessOption = DBAccessOption.notPackage _
        , Optional ByVal timeOut As Short = 0 _
        )

            If dbAccessOption = DB.SQLSeverUtil.DBAccessOption.package Then
                UpdateMulti_package(listSql, timeOut)
            Else
                UpdateMulti_notPackage(listSql, timeOut)
            End If

        End Sub

        '複数のＳＱＬで更新（コネクションとトランザクションの一括処理する）
        Private Sub UpdateMulti_package(ByVal listSql As List(Of String), Optional ByVal timeOut As Short = 0)

            '初期化
            ReDim _UpdateCount_multi(listSql.Count - 1)

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using cn As New SqlConnection
                'コネクションオープン
                'トランザクションを使用する為、ここでオープンする
                cn.ConnectionString = _StrCon
                cn.Open()

                Using cmd As New SqlCommand
                    Using tran As SqlTransaction = cn.BeginTransaction()

                        Dim i As Integer
                        Dim Sql As String = String.Empty

                        Try
                            'コマンドのセット
                            cmd.Connection = cn
                            cmd.Transaction = tran
                            If timeOut <> 0 Then
                                'タイムアウト指定
                                cmd.CommandTimeout = timeOut
                            End If

                            'ＳＱＬの件数文ループする
                            For i = 0 To listSql.Count - 1
                                Sql = listSql(i).ToString()

                                cmd.CommandText = Sql

                                _UpdateCount_multi(i) = cmd.ExecuteNonQuery()
                            Next

                            tran.Commit()

                        Catch ex As Exception
                            tran.Rollback()
                            Dim ex2 As New Exception("データの更新処理で例外エラーが発生しました。", ex)
                            ex2.Data.Add("SQL", Sql)
                            Throw ex2
                        Finally
                            'LogUtil.Log.Output(New StackFrame(True), Sql)

                            If cn IsNot Nothing Then
                                cn.Close()
                            End If
                        End Try

                    End Using
                End Using
            End Using
        End Sub

        '複数のＳＱＬで更新（コネクションとトランザクションの一括処理しない）
        Private Sub UpdateMulti_notPackage(ByVal listSql As List(Of String), Optional ByVal timeOut As Short = 0)

            '初期化
            ReDim _UpdateCount_multi(listSql.Count - 1)

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using cmd As New SqlCommand

                Dim i As Integer
                Dim Sql As String = String.Empty

                Try
                    'コマンドのセット
                    cmd.Connection = _connection
                    cmd.Transaction = _transaction

                    If timeOut <> 0 Then
                        'タイムアウト指定
                        cmd.CommandTimeout = timeOut
                    End If

                    'ＳＱＬの件数文ループする
                    For i = 0 To listSql.Count - 1
                        Sql = listSql(i).ToString()

                        cmd.CommandText = Sql

                        _UpdateCount_multi(i) = cmd.ExecuteNonQuery()
                    Next


                Catch ex As Exception
                    Dim ex2 As New Exception("データの更新処理で例外エラーが発生しました。", ex)
                    ex2.Data.Add("SQL", Sql)
                    Throw ex2
                Finally
                    'LogUtil.Log.Output(New StackFrame(True), Sql)
                End Try

            End Using

        End Sub

        '■ストアドで更新

        ''' <summary>
        ''' ストアドプロシージャで更新する。
        ''' </summary>
        ''' <param name="sql">ストアドプロシージャ名</param>
        ''' <param name="dbAccessOption">コネクションとトランザクションの方式。
        ''' コネクション接続とトランザクション処理を同メソッド内で行うかどうか。
        ''' <param name="timeOut">時間切れにする時間。省略時は時間無制限</param>
        ''' <param name="cmd">SQLCommnad。省略可能で、参照渡し。</param>
        ''' </param>
        Public Sub UpdateByStored( _
          ByVal sql As String _
        , Optional ByVal dbAccessOption As DBAccessOption = DB.SQLSeverUtil.DBAccessOption.notPackage _
        , Optional ByVal timeOut As Short = 0, Optional ByRef cmd As SqlCommand = Nothing _
        )

            If dbAccessOption = DB.SQLSeverUtil.DBAccessOption.package Then
                UpdateByStored_package(sql, timeOut, cmd)
            Else
                UpdateByStored_notPackage(sql, timeOut, cmd)
            End If

        End Sub

        'ストアドで更新（コネクションとトランザクションの一括処理する）
        Private Sub UpdateByStored_package(ByVal sql As String, ByVal timeOut As Short, ByRef cmd As SqlCommand)

            Dim p As New SqlParameter
            Dim cnt As Integer

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using cn As New SqlConnection

                Try
                    'コネクションオープン
                    '⇒トランザクションを使用する為、ここでオープンする
                    cn.ConnectionString = _StrCon
                    cn.Open()
                Catch ex As Exception
                    Dim ex2 As New Exception("データベースアクセスでエラーが発生しました。", ex)
                    Throw ex2
                End Try

                Using tran As SqlTransaction = cn.BeginTransaction()

                    Try
                        '引数にコマンド無いなら作成
                        If cmd Is Nothing Then
                            cmd = New SqlCommand
                        End If

                        '処理結果用の戻り値をセット
                        p.ParameterName = "RETURN_VALUE"
                        p.SqlDbType = SqlDbType.Int
                        p.Direction = ParameterDirection.ReturnValue
                        cmd.Parameters.Add(p)

                        'コマンドのセット
                        cmd.Connection = cn
                        cmd.CommandText = sql
                        cmd.CommandType = CommandType.StoredProcedure
                        cmd.Transaction = tran
                        If timeOut <> 0 Then
                            'タイムアウト指定
                            cmd.CommandTimeout = timeOut
                        End If

                        '処理実行
                        '以下どちらでもよい
                        'Dim reader As SqlDataReader = cmd.ExecuteReader()
                        'reader.Close()
                        cnt = cmd.ExecuteNonQuery()
                        Console.WriteLine("処理件数：{0}", cnt)

                        _StoredResult = CType(cmd.Parameters("RETURN_VALUE").Value, Integer)

                        If _StoredResult <> 0 Then
                            Throw New StoredProcedureException("ストアドプロシージャの処理でエラーが発生しました。")
                        End If

                        tran.Commit()

                    Catch ex As StoredProcedureException
                        tran.Rollback()
                        Dim ex2 As New StoredProcedureException(ex)
                        ex2.Data.Add("ストアドのファイル名", sql)
                        Throw ex2
                    Catch ex As Exception
                        tran.Rollback()
                        Dim ex2 As New Exception("ストアドプロシージャの処理で想定外の例外エラーが発生しました。", ex)
                        ex2.Data.Add("ストアドのファイル名", sql)
                        Throw ex2
                    Finally
                        'LogUtil.Log.Output(New StackFrame(True), sql)

                        If cn IsNot Nothing Then
                            cn.Close()
                        End If
                    End Try

                End Using
            End Using

        End Sub

        'ストアドで更新（コネクションとトランザクションの一括処理しない）
        Private Sub UpdateByStored_notPackage(ByVal sql As String, ByVal timeOut As Short, ByRef cmd As SqlCommand)

            Dim p As New SqlParameter
            Dim cnt As Integer

            Try
                '引数にコマンド無いなら作成
                If cmd Is Nothing Then
                    cmd = New SqlCommand
                End If

                '処理結果用の戻り値をセット
                p.ParameterName = "RETURN_VALUE"
                p.SqlDbType = SqlDbType.Int
                p.Direction = ParameterDirection.ReturnValue
                cmd.Parameters.Add(p)

                'コマンドのセット
                cmd.Connection = _connection
                cmd.CommandText = sql
                cmd.CommandType = CommandType.StoredProcedure
                cmd.Transaction = _transaction

                If timeOut <> 0 Then
                    'タイムアウト指定
                    cmd.CommandTimeout = timeOut
                End If

                '処理実行
                '以下どちらでもよい
                'Dim reader As SqlDataReader = cmd.ExecuteReader()
                'reader.Close()
                cnt = cmd.ExecuteNonQuery()
                Console.WriteLine("処理件数：{0}", cnt)

                _StoredResult = CType(cmd.Parameters("RETURN_VALUE").Value, Integer)

                If _StoredResult <> 0 Then
                    Throw New StoredProcedureException("ストアドプロシージャの処理でエラーが発生しました。")
                End If

            Catch ex As StoredProcedureException
                Dim ex2 As New StoredProcedureException(ex)
                ex2.Data.Add("ストアドのファイル名", sql)
                Throw ex2
            Catch ex As Exception
                Dim ex2 As New Exception("ストアドプロシージャの処理で想定外の例外エラーが発生しました。", ex)
                ex2.Data.Add("ストアドのファイル名", sql)
                Throw ex2
            Finally
                'LogUtil.Log.Output(New StackFrame(True), sql)
            End Try

        End Sub

#End Region

    End Class

    '----------------------------------------------------------------------------------------------
    ' 名称　　：データベースアクセスクラスの例外クラス
    '----------------------------------------------------------------------------------------------

    'ストアドプロシージャの例外
    Public Class StoredProcedureException
        Inherits ApplicationException

        Public Sub New(ByVal ex As Exception)
            MyBase.New(String.Empty, ex)
        End Sub

        Public Sub New(ByVal msg As String)
            MyBase.New(msg)
        End Sub

    End Class

    'データベースアクセス例外処理
    Public Class DBAccessException
        Inherits ApplicationException

        Public Sub New(ByVal msg As String)
            MyBase.New(msg)
        End Sub

    End Class

End Namespace
