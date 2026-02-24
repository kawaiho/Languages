Imports System.Configuration
Imports System.Text.RegularExpressions

Namespace App.Logging

    ''' <summary>
    ''' ログ出力処理クラス
    ''' </summary>
    ''' <remarks>
    ''' ａ）出力する情報の種類
    ''' <newpara>①例外</newpara>
    ''' <newpara>②デバッグ情報</newpara>
    ''' <newpara>③アクセス情報</newpara>
    ''' ｂ）出力方法
    ''' <newpara>①ファイル出力</newpara>
    ''' <newpara>②コンソール出力</newpara>
    ''' <newpara>③ＤＢ出力</newpara>
    ''' </remarks>
    Public Class Log

#Region "クラス内で利用する変数"

        'CSVファイルの区切り文字
        Private Shared sep As String = ","
        '例外情報
        Private Shared _exData As ExceptionData = Nothing
        'メッセージ(デバッグ情報、アクセス情報)
        Private Shared _Info As String = String.Empty

#End Region

#Region "設定変数"

        Shared desctopPath As String = System.Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory) & "\"

        '----------------------------------------
        '共通の設定
        '----------------------------------------

        'ログ利用するかどうか（全ての出力方法に適応される）　
        Public Shared UsesLogging_Ex As Boolean     '例外
        Public Shared UsesLogging_Info As Boolean   'デバッグ情報など
        Public Shared UsesLogging_Access As Boolean 'アクセス情報

        'ログインユーザー情報
        '・ユーザーコード
        Public Shared LoginUserCD As Integer
        '・ユーザー名
        Public Shared LoginUserNM As String = "ユーザー名"

        'アセンブリ情報
        Public Shared AssemblyDate As Date


        '----------------------------------------
        'ファイル出力の設定
        '----------------------------------------
        '種類別の利用するかどうかの設定
        Public Shared OutsFile_Ex As Boolean     '例外
        Public Shared OutsFile_Info As Boolean   'デバッグ情報など
        Public Shared OutsFile_Access As Boolean 'アクセス情報

        '使用するエンコード
        Public Shared Encoding As String = "Shift-JIS"

        'ファイル出力フォルダ（デフォルトはデスクトップ）
        Public Shared Path_Root As String = desctopPath

        'ファイル出力時のファイル名
        Public Shared FileName_Ex As String = "Ex.log"
        Public Shared FileName_Info As String = "Info.log"
        Public Shared FileName_Access As String = "Access.log"

        'ファイルが使用中の場合に使用するファイル
        Private Shared tmpFile As String = "Temp.log"

        '----------------------------------------
        'コンソール出力の設定
        '----------------------------------------
        '種類別の利用するかどうかの設定
        Public Shared OutsConsole_Ex As Boolean     '例外
        Public Shared OutsConsole_Info As Boolean   'デバッグ情報など
        Public Shared OutsConsole_Access As Boolean 'アクセス情報

        '----------------------------------------
        'DB出力の設定
        '----------------------------------------
        Private Shared _DB As DB.SQLSeverUtil = Nothing
        Public Shared ConnectionString As String = String.Empty

        '種類別の利用するかどうかの設定
        Public Shared OutsDB_Ex As Boolean     '例外
        Public Shared OutsDB_Info As Boolean   'デバッグ情報など
        Public Shared OutsDB_Access As Boolean 'アクセス情報

        '----------------------------------------
        'デバッグ用出力の設定
        '----------------------------------------
        'デバッグ用出力を利用するかどうかの設定
        Public Shared OutsDebug As Boolean     '
        Public Shared DebugFile As String = desctopPath & "Debug.log"

#End Region

#Region "列挙型"

        'ログの種類
        Public Enum Kind
            Ex      '例外
            Info    'デバッグ時の情報
            Access  'アクセスログ
        End Enum

        'アクセス（ログイン）
        Public Enum AccessLog
            AccBegin   'ログイン or アクセス開始
            AccEnd     'ログアウト or アクセス終了
        End Enum

#End Region

#Region "コンストラクタ"

        'インスタンス作成不可とする
        Private Sub New()
        End Sub

#End Region

#Region "Public Method"

        ''' <summary>
        ''' ログを出力する（例外発生時）
        ''' </summary>
        ''' <param name="sf">スタックフレーム</param>
        ''' <param name="ex">例外オブジェクト</param>
        Public Overloads Shared Sub Output(ByVal sf As StackFrame, ByVal ex As Exception)
            Output_All(Kind.Ex, sf, ex, Nothing, Nothing)
        End Sub

        ''' <summary>
        ''' ログを出力する（変数の値など）
        ''' </summary>
        ''' <param name="sf">スタックフレーム</param>
        ''' <param name="info">infoのデータ型は3種類に対応（①String,②List(Of String),③info() As String）</param>
        Public Overloads Shared Sub Output(ByVal sf As StackFrame, ByVal info As String)
            Dim listInfo As New List(Of String)
            listInfo.Add(info)
            Output_All(Kind.Info, sf, Nothing, listInfo, Nothing)
        End Sub

        Public Overloads Shared Sub Output(ByVal sf As StackFrame, ByVal info As List(Of String))
            Output_All(Kind.Info, sf, Nothing, info, Nothing)
        End Sub

        Public Overloads Shared Sub Output(ByVal sf As StackFrame, ByVal info() As String)
            Dim listInfo As New List(Of String)
            For Each s As String In info
                listInfo.Add(s)
            Next
            Output_All(Kind.Info, sf, Nothing, listInfo, Nothing)
        End Sub

        ''' <summary>
        ''' ログを出力する（開始(ログイン)・終了(ログアウト)など）
        ''' </summary>
        ''' <param name="sf">スタックフレーム</param>
        ''' <param name="accessLog">列挙型AccessLog のAccBegin、AccEndのどちらかを選択</param>
        Public Overloads Shared Sub Output(ByVal sf As StackFrame, ByVal accessLog As AccessLog)
            Output_All(Kind.Access, sf, Nothing, Nothing, accessLog)
        End Sub

#End Region

#Region "出力処理"

        Private Shared Sub Output_All( _
          ByVal kind As Kind _
        , ByVal sf As StackFrame _
        , ByVal ex As Exception _
        , ByVal info As List(Of String) _
        , ByVal accessLog As AccessLog _
        )

            Try
                '変数のクリア
                _exData = Nothing
                _Info = ""

                '----------------------------------------
                'ログ出力する設定かどうか確認
                '----------------------------------------
                Select Case kind
                    Case kind.Ex
                        If Not UsesLogging_Ex Then
                            Exit Sub
                        End If
                    Case kind.Info
                        If Not UsesLogging_Info Then
                            Exit Sub
                        End If
                    Case kind.Access
                        If Not UsesLogging_Access Then
                            Exit Sub
                        End If
                    Case Else
                        Exit Sub
                End Select

                '----------------------------------------
                'データ加工処理
                '----------------------------------------
                Select Case kind
                    Case kind.Ex
                        _exData = New ExceptionData(ex)

                    Case kind.Info
                        If info IsNot Nothing Then

                            Dim n As Integer = 1

                            If info.Count = 1 Then
                                _Info &= info(0).ToString
                            Else
                                For Each s As String In info
                                    _Info &= "【" & n.ToString() & "】" & s
                                    n += 1
                                Next
                            End If

                        End If

                    Case kind.Access
                        Select Case accessLog
                            Case Log.AccessLog.AccBegin
                                _Info = "アクセス開始"
                            Case Log.AccessLog.AccEnd
                                _Info = "アクセス終了"
                        End Select

                End Select

                '----------------------------------------
                'ファイル出力処理
                '----------------------------------------
                Output_File(kind, sf)

                '----------------------------------------
                'コンソール出力処理
                '----------------------------------------
                Output_Console(kind)

                '----------------------------------------
                'デバッグ用ファイル出力（シンプルな出力）
                '----------------------------------------
                Output_Debug(kind, sf)

                '----------------------------------------
                'DB出力処理
                '----------------------------------------
                Output_DB_TicketCenter(kind)

            Catch ex2 As Exception
                Console.WriteLine("ログ出力処理クラスで例外エラーが発生：{0}", ex2.Message)
            End Try

        End Sub

        'DB出力処理(チケットセンターシステム対応)
        Private Shared Sub Output_DB_TicketCenter( _
          ByVal kind As Kind _
        )

            '-----------------------------------------------------------
            'DB出力処理を行う設定かどうか確認して処理を行う
            '-----------------------------------------------------------
            Select Case kind
                Case kind.Ex
                    If Not OutsDB_Ex Then
                        Exit Sub
                    End If
                Case kind.Info
                    If Not OutsDB_Info Then
                        Exit Sub
                    End If
                Case kind.Access
                    If Not OutsDB_Access Then
                        Exit Sub
                    End If
            End Select

            '-----------------------------------------------------------
            '準備
            '-----------------------------------------------------------
            'Ex 例外情報
            If kind = Log.Kind.Ex Then

                '初めての場合はインスタンスの作成
                If _DB Is Nothing Then
                    _DB = New DB.SQLSeverUtil(ConnectionString)
                End If

                Dim sbStr1 As New StringBuilder
                sbStr1.Append("【メッセージ】")
                sbStr1.Append(vbNewLine)
                sbStr1.Append(_exData.MessageFlow_line.Replace("'", ""))
                sbStr1.Append(vbNewLine)
                sbStr1.Append("【追加情報】")
                sbStr1.Append(vbNewLine)
                sbStr1.Append(_exData.ExDataFlow_line.Replace("'", ""))
                sbStr1.Append("【アセンブリ情報】")
                sbStr1.Append(vbNewLine)
                sbStr1.Append("更新日付：")
                sbStr1.Append(AssemblyDate.ToString)

                Dim str2 As String = _exData.ExceptionMessage.Replace("'", "")
                Dim str3 As String = _exData.FileFlow_line.Replace("'", "")

                '-----------------------------------------------------------
                '実行
                '-----------------------------------------------------------
                Insert(sbStr1.ToString, str2, str3)

            End If

            'Info デバッグ時の情報
            ' → 必要なら実装する

            'Access アクセスログ
            ' → 必要なら実装する


        End Sub

        Private Shared Sub Insert(ByVal developerMessage As String, ByVal errorMessage As String, ByVal stackTrace As String)

            Try
                Dim conv As New Util.String.Conversion
                Dim sbSQL As New StringBuilder

                sbSQL.Length = 0
                sbSQL.Append("INSERT INTO")
                sbSQL.Append(" ErrorLog")
                sbSQL.Append("(")
                sbSQL.Append(" DeveloperMessage")
                sbSQL.Append(",ErrorMessage")
                sbSQL.Append(",StackTrace")
                sbSQL.Append(",upd_date")
                sbSQL.Append(",upd_user")
                sbSQL.Append(")")
                sbSQL.Append(" VALUES")
                sbSQL.Append("(").Append(conv.AddSingleQuotation(developerMessage))
                sbSQL.Append(",").Append(conv.AddSingleQuotation(errorMessage))
                sbSQL.Append(",").Append(conv.AddSingleQuotation(stackTrace))
                sbSQL.Append(",").Append(conv.AddSingleQuotation(Now.ToString))
                sbSQL.Append(",").Append(conv.AddSingleQuotation(LoginUserNM))
                sbSQL.Append(")")

                _DB.Update(sbSQL.ToString(), DB.SQLSeverUtil.DBAccessOption.package)

            Catch ex As Exception
                Throw New Exception(Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
            End Try

        End Sub


        'ファイル出力処理
        Private Shared Sub Output_File( _
          ByVal kind As Kind _
        , ByVal sf As StackFrame _
        )

            '出力するログファイル
            Dim logFile As String = String.Empty

            '-----------------------------------------------------------
            'ファイル出力処理を行う設定かどうか確認して処理を行う
            '-----------------------------------------------------------
            Select Case kind
                Case kind.Ex
                    If Not OutsFile_Ex Then
                        Exit Sub
                    End If
                Case kind.Info
                    If Not OutsFile_Info Then
                        Exit Sub
                    End If
                Case kind.Access
                    If Not OutsFile_Access Then
                        Exit Sub
                    End If
            End Select

            '-----------------------------------------------------------
            '準備
            '-----------------------------------------------------------
            'ログ出力ファイル名をセット
            Select Case kind
                Case kind.Ex
                    logFile = Path_Root & FileName_Ex
                Case kind.Info
                    logFile = Path_Root & FileName_Info
                Case kind.Access
                    logFile = Path_Root & FileName_Access
            End Select

            Dim isLogFile As Boolean = True

            'ログファイルがなければ作成する
            Dim c As New FileUtil.FileMethod
            isLogFile = c.CreateFile(logFile)

            Dim Writer As IO.StreamWriter

            Try
                Writer = New IO.StreamWriter(logFile, True, System.Text.Encoding.GetEncoding(Encoding))

            Catch ioEx As System.IO.IOException
                '別のプロセスで使用されている(ファイルが開かれているなどの場合)
                logFile = Path_Root & tmpFile
                isLogFile = c.CreateFile(logFile)
                Writer = New IO.StreamWriter(logFile, True, System.Text.Encoding.GetEncoding(Encoding))

            End Try

            'ログファイル新規作成時
            If Not isLogFile Then

                'ヘッダーを書き込む

                Writer.Write("種類")
                Writer.Write(sep & "年")
                Writer.Write(sep & "月")
                Writer.Write(sep & "日")
                Writer.Write(sep & "時")
                Writer.Write(sep & "分")
                Writer.Write(sep & "秒")
                Writer.Write(sep & "ミリ秒")
                Writer.Write(sep & "COM-User")
                Writer.Write(sep & "COM-Name")
                Writer.Write(sep & "APP-UserCode")
                Writer.Write(sep & "APP-UserName")
                Writer.Write(sep & "例外メッセージ")
                Writer.Write(sep & "例外発生メソッド")
                Writer.Write(sep & "例外発生ファイル")
                Writer.Write(sep & "例外追加メッセージ")
                Writer.Write(sep & "例外追加情報")
                Writer.Write(sep & "情報")
                Writer.Write(sep & "ログFile")
                Writer.Write(sep & "ログLine")
                Writer.Write(sep & "ログMethod")

                Writer.Write(vbNewLine)

            End If

            '-----------------------------------------------------------
            '書き込み開始
            '-----------------------------------------------------------
            '種類
            Select Case kind
                Case kind.Ex
                    Writer.Write("例外")
                Case kind.Info
                    Writer.Write("情報")
                Case kind.Access
                    Writer.Write("アクセス")
            End Select
            '書き込み日時
            Dim dtNow As DateTime = Now()
            Writer.Write(sep & dtNow.ToString("yyyy"))
            Writer.Write(sep & dtNow.ToString("MM"))
            Writer.Write(sep & dtNow.ToString("dd"))
            Writer.Write(sep & dtNow.ToString("HH"))
            Writer.Write(sep & dtNow.ToString("mm"))
            Writer.Write(sep & dtNow.ToString("ss"))
            Writer.Write(sep & dtNow.ToString("fffffff"))
            'マシン
            Writer.Write(sep & Environment.UserName)
            Writer.Write(sep & Environment.MachineName)
            'アプリ
            Writer.Write(sep & LoginUserCD)
            Writer.Write(sep & GetDQ(LoginUserNM))
            '例外
            If kind = Log.Kind.Ex Then
                Writer.Write(sep & GetDQ(_exData.ExceptionMessage))
                Writer.Write(sep & GetDQ(_exData.MethodFlow))
                Writer.Write(sep & GetDQ(_exData.FileFlow))
                Writer.Write(sep & GetDQ(_exData.MessageFlow))
                Writer.Write(sep & GetDQ(_exData.ExDataFlow))
            Else
                Writer.Write(sep & sep & sep & sep & sep)
            End If
            'メッセージ
            Writer.Write(sep & GetDQ(_Info))
            'スタック
            If sf IsNot Nothing Then
                Writer.Write(sep & GetDQ(sf.GetFileName))
                Writer.Write(sep & sf.GetFileLineNumber)
                Writer.Write(sep & GetDQ(sf.GetMethod.ToString))
            Else
                Writer.Write(sep & sep)
            End If

            Writer.Write(vbNewLine)

            Writer.Close()

        End Sub

        '----------------------------------------
        'デバッグ用ファイル出力
        '----------------------------------------
        Private Shared Sub Output_Debug( _
          ByVal kind As Kind _
        , ByVal sf As StackFrame _
        )

            If OutsDebug Then

                Dim debugWriter As New IO.StreamWriter(DebugFile, True, System.Text.Encoding.GetEncoding(Encoding))

                '情報
                Select Case kind
                    Case kind.Ex
                        debugWriter.Write(_exData.ExceptionMessage)
                        debugWriter.Write(sep & _exData.ListFile(_exData.Count - 1))

                    Case kind.Info, kind.Access
                        debugWriter.Write(_Info)

                End Select

                debugWriter.WriteLine("")
                debugWriter.Close()

            End If

        End Sub

        '----------------------------------------
        'コンソール出力処理
        '----------------------------------------
        Private Shared Sub Output_Console( _
          ByVal kind As Kind _
        )

            '-----------------------------------------------------------
            'コンソール出力処理を行う設定かどうか確認して処理を行う
            '-----------------------------------------------------------
            Select Case kind
                Case kind.Ex
                    If Not OutsConsole_Ex Then
                        Exit Sub
                    End If
                Case kind.Info
                    If Not OutsConsole_Info Then
                        Exit Sub
                    End If
                Case kind.Access
                    If Not OutsConsole_Access Then
                        Exit Sub
                    End If
            End Select

            '-----------------------------------------------------------
            '以下出力開始
            '-----------------------------------------------------------
            'Console.WriteLine("【基本情報】")
            '種類
            Select Case kind
                Case kind.Ex
                    Console.Write("例外　　：")
                Case kind.Info
                    Console.Write("情報　　：")
                Case kind.Access
                    Console.Write("アクセス：")
            End Select
            '書き込み日時
            Dim dtNow As DateTime = Now()
            Console.Write(dtNow.ToString("HH時mm分ss秒fffffff"))

            If kind = Log.Kind.Ex Then
                Console.Write("：" & _exData.ExceptionMessage)
            End If

            Console.Write(" ")

            '例外
            If kind = Log.Kind.Ex Then
                Console.WriteLine()

                Console.WriteLine("【ファイル名】")
                Console.Write(_exData.FileFlow_line)

                Console.WriteLine("【メッセージ】")
                Console.Write(_exData.MessageFlow_line)

                Console.WriteLine("【追加情報】")
                Console.Write(_exData.ExDataFlow_line)

            Else
                'メッセージ
                Console.WriteLine(_Info)
            End If

        End Sub

#End Region

#Region "その他のログ出力処理"

        ''' <summary>
        ''' シンプルなログ出力処理
        ''' </summary>
        ''' <param name="path">出力するフルパスのファイル名(例 C:\TEST.TXT)</param>
        ''' <param name="strOutput">出力したい文字列</param>
        Public Shared Sub WriteFile(ByVal path As String, ByVal strOutput As String)

            Try
                'Dim swFile As New System.IO.StreamWriter(path, True, System.Text.Encoding.Default)
                'swFile.WriteLine(String.Format("{0:yyyy/MM/dd HH:mm:ss} ", DateTime.Now) & strOutput)
                Dim swFile As New System.IO.StreamWriter(path, True, System.Text.Encoding.GetEncoding(932))
                swFile.WriteLine(strOutput)
                swFile.Close()

            Catch ex As Exception
                MessageBox.Show(ex.Message)

            End Try

        End Sub

        ''' <summary>
        ''' イベントログ出力処理
        ''' </summary>
        Public Shared Sub EventLog()

            'ソース
            Dim sourceName As String = "MySource"

            Try
                'ソースが存在していない時は、作成する
                If Not System.Diagnostics.EventLog.SourceExists(sourceName) Then
                    'ログ名を空白にすると、"Application"となる
                    System.Diagnostics.EventLog.CreateEventSource(sourceName, "")
                End If

                'テスト用にイベントログエントリに付加するデータを適当に作る
                Dim myData() As Byte = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9}

                'イベントログにエントリを書き込む
                'ここではエントリの種類をエラー、イベントIDを1、分類を1000とする
                System.Diagnostics.EventLog.WriteEntry( _
                sourceName, "イベントログに書き込む文字列", _
                System.Diagnostics.EventLogEntryType.Error, 1, 1000, myData)

            Catch ex As Exception
                MessageBox.Show(ex.Message)
            End Try

        End Sub

#End Region

#Region "Privateメソッド"

        'SQL文の整形
        Private Shared Function ChangeSql(ByVal sql As String) As String

            Dim varSql As String = String.Empty

            If Not sql.Equals("") Then
                varSql = sql
                '改行をスペースに置換
                varSql = varSql.Replace(ControlChars.NewLine, " ")
                'タブをスペースに置換
                varSql = varSql.Replace(ControlChars.Tab, " ")
                '行頭のスペースを削除
                varSql = Regex.Replace(varSql, "^ ", "")
                '行末のスペースを削除
                varSql = Regex.Replace(varSql, " $", "")
                '2個以上のスペースを1個のスペースに置換
                varSql = Regex.Replace(varSql, "  +", " ")
            Else
                varSql = sql
            End If

            Return varSql

        End Function

        'ダブルクォーテーションで囲む
        Private Shared Function GetDQ(ByVal s As String) As String
            Return ControlChars.Quote & s & ControlChars.Quote
        End Function

        'スタックフレームのリストからメソッド遷移を作成
        Private Function GetProcessFlow(ByVal listSF As List(Of StackFrame)) As String

            If listSF.Count = 0 Then
                Return ""
            End If

            Dim processFlow As String = String.Empty
            Dim i As Integer = 1

            For Each sf As StackFrame In listSF

                If i = 1 Then
                    processFlow += "【" & i & "】"
                Else
                    processFlow += " ←【" & i & "】"
                End If

                processFlow += System.IO.Path.GetFileName(sf.GetFileName.ToString())
                processFlow += "(" & sf.GetFileLineNumber.ToString() & ")-"
                processFlow += sf.GetMethod.ToString()
                i += 1

            Next

            Return processFlow

        End Function

#End Region

    End Class

End Namespace
