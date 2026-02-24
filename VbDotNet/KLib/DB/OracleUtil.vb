Imports System.Data
Imports System.Data.Common
Imports System.Data.OracleClient
Imports System.ComponentModel
Imports System.Reflection
Imports System.Configuration
Imports System.Text

Namespace DB

    ''' <summary>
    ''' オラクルのデーターベース処理
    ''' </summary>
    ''' <remarks></remarks>
    Public Class OracleUtil

#Region "変数"

        'データベースアクセスクラス
        Private _db As OracleUtil

        '更新メソッド内で、コネクション接続とトランザクション処理を一緒に行わない場合に使用する
        Private _connection As OracleConnection = Nothing
        Private _transaction As OracleTransaction = Nothing

        'DB接続文字列
        Private _StrCon As String = String.Empty
        Property ConnectionString As String
            Set(ByVal value As String)
                _StrCon = value
            End Set
            Get
                Return _StrCon
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal strCon As String)
            'DB接続文字列をセットする
            _StrCon = strCon
        End Sub

#End Region

#Region "コネクションの処理"

        ''' <summary>
        ''' コネクションを作成してOpen。作成済みならOpenのみ。
        ''' </summary>
        Public Sub StartConnection()

            'If _connection Is Nothing Then
            '    '新規作成
            '    _connection = New OracleConnection(_StrCon)
            'End If

            _connection = New OracleConnection(_StrCon)
            _connection.Open()

        End Sub

        ''' <summary>
        ''' コネクションを閉じる
        ''' </summary>
        Public Sub StopConnection()

            If _connection Is Nothing Then
                '続行可能な為、例外エラーにしない
                Exit Sub
            End If

            If _connection.State = ConnectionState.Open Then
                _connection.Close()
            Else
                '続行可能な為、例外エラーにしない
                Exit Sub
            End If

        End Sub

#End Region

#Region "トランザクション処理"

        ''' <summary>
        ''' トランザクション開始
        ''' </summary>
        Public Sub BeginTransaction()

            If _connection Is Nothing Then
                '続行不可能な為、例外とする
                Throw New OracleUtilException("コネクションが作成されていません。")
            End If

            'その他の例外チェックは組み込まれた例外処理に任せる
            _transaction = _connection.BeginTransaction

        End Sub

        ''' <summary>
        ''' コミット処理
        ''' </summary>
        Public Sub CommitTransaction()

            If _connection Is Nothing Then
                '続行不可能な為、例外とする
                Throw New OracleUtilException("コネクションが作成されていません。")
            End If

            If _transaction Is Nothing Then
                '続行不可能な為、例外とする
                Throw New OracleUtilException("トランザクションオブジェクトが作成されていません。")
            Else
                _transaction.Commit()
            End If

        End Sub

        ''' <summary>
        ''' ロールバック処理
        ''' </summary>
        Public Sub RollbackTransaction()

            If _connection Is Nothing Then
                '続行不可能な為、例外とする
                Throw New OracleUtilException("コネクションが作成されていません。")
            End If

            If _transaction Is Nothing Then
                '続行不可能な為、例外とする
                Throw New OracleUtilException("トランザクションオブジェクトが作成されていません。")
            Else
                _transaction.Rollback()
            End If

        End Sub

#End Region

#Region "データの取得"

        ''' <summary>
        ''' SQLを発行して、DataTableを取得する（バインド変数あり）
        ''' </summary>
        ''' <param name="sql">発行するSQL文</param>
        ''' <param name="timeOut">時間切れにする時間。省略時は時間無制限</param>
        ''' <returns>取得したDataTable</returns>
        Public Function GetDataTable(ByVal sql As String, ByVal params As List(Of OracleParameter), Optional ByVal timeOut As Short = 0) As Object

            Using cmd As New OracleCommand

                Dim da As New OracleDataAdapter
                Dim dt As New DataTable

                'コマンドのセット
                cmd.Connection = _connection
                cmd.CommandText = sql
                cmd.CommandType = CommandType.Text

                'データアダプタのセット
                da.SelectCommand = cmd

                '時間制限指定ありの場合
                If timeOut <> 0 Then
                    da.SelectCommand.CommandTimeout = timeOut
                End If

                For Each param As DbParameter In params
                    cmd.Parameters.Add(param)
                Next

                da.Fill(dt)

                Return dt

            End Using

        End Function

        ''' <summary>
        ''' SQLを発行して、DataTableを取得する（バインド変数なし）
        ''' </summary>
        ''' <param name="sql">発行するSQL文</param>
        ''' <param name="timeOut">時間切れにする時間。省略時は時間無制限</param>
        ''' <returns>取得したDataTable</returns>
        Public Function GetDataTable(ByVal sql As String, Optional ByVal timeOut As Short = 0) As DataTable

            Using cmd As New OracleCommand

                Dim da As New OracleDataAdapter
                Dim dt As New DataTable

                'コマンドのセット
                cmd.Connection = _connection
                cmd.CommandText = sql
                cmd.CommandType = CommandType.Text

                'データアダプタのセット
                da.SelectCommand = cmd

                '時間制限指定ありの場合
                If timeOut <> 0 Then
                    da.SelectCommand.CommandTimeout = timeOut
                End If

                da.Fill(dt)

                Return dt

            End Using

        End Function

#End Region

#Region "データの更新"

        ''' <summary>
        ''' 更新ＳＱＬを実行（バインド変数あり）
        ''' </summary>
        ''' <param name="sql">バインド変数ありSQL</param>
        ''' <param name="params">バインド変数の配列</param>
        ''' <param name="timeOut">時間制限</param>
        ''' <remarks></remarks>
        Public Function Update(ByVal sql As String, ByVal params As List(Of OracleParameter), Optional ByVal timeOut As Short = 0) As Integer

            '初期化
            Dim cnt As Integer

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using cmd As New OracleCommand

                'コマンドのセット
                cmd.CommandText = sql
                cmd.Connection = _connection
                cmd.Transaction = _transaction

                If timeOut <> 0 Then
                    'タイムアウト指定
                    cmd.CommandTimeout = timeOut
                End If

                For Each param As DbParameter In params
                    cmd.Parameters.Add(param)
                Next

                cnt = cmd.ExecuteNonQuery()

                Return cnt

            End Using

        End Function


        ''' <summary>
        ''' 更新ＳＱＬを実行（バインド変数なし）
        ''' </summary>
        ''' <param name="sql">バインド変数なしSQL</param>
        ''' <param name="timeOut">時間制限</param>
        ''' <remarks></remarks>
        Public Function Update(ByVal sql As String, Optional ByVal timeOut As Short = 0) As Integer

            '初期化
            Dim cnt As Integer

            'オブジェクトの破棄（dispose）を保障する為、Usingを使用する
            Using cmd As New OracleCommand

                'コマンドのセット
                cmd.Connection = _connection
                cmd.Transaction = _transaction
                cmd.CommandText = sql

                If timeOut <> 0 Then
                    'タイムアウト指定
                    cmd.CommandTimeout = timeOut
                End If

                cnt = cmd.ExecuteNonQuery()

                Return cnt

            End Using

        End Function

#End Region

#Region "その他"

        ''' <summary>
        ''' バインド変数作成
        ''' </summary>
        ''' <param name="name"></param>
        ''' <param name="value"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Shared Function NewParameter(ByVal name As String, ByVal value As Object) As OracleParameter

            If TypeOf value Is String Then
                Dim p As New OracleParameter(name, value)
                p.OracleType = OracleType.Char
                Return p
            Else
                Return New OracleParameter(name, value)
            End If

        End Function

#End Region

    End Class

    ''' <summary>
    ''' オラクルのデーターベース処理の例外エラー
    ''' </summary>
    ''' <remarks></remarks>
    Public Class OracleUtilException
        Inherits ApplicationException

        Public Sub New(ByVal Message As String)
            MyBase.New(Message)
        End Sub

    End Class

End Namespace
