Namespace FileUtil

    ''' <summary>
    ''' ログインしているユーザー権限のユーザーが初期化を行う
    ''' </summary>
    ''' <remarks>
    ''' 【注意点】
    ''' アプリケーション使用前にコマンドプロンプトで以下(例)を実行しておく
    ''' "runas /user:ユーザー名 /savecred notepad"
    ''' （レジストリにパスワードが登録される）
    ''' 【コードについて】
    ''' ・procWaitMsgクラスを使用している
    ''' ・アプリケーションから実行しているコマンドプロンプトのプロセスを特定するのが困難な為、
    ''' 　プロセス名の"cmd"を全て、画面外に移動している。
    ''' ・またバッチ処理が一定時間経っても終了しない場合は、強制終了している
    ''' </remarks>
    Public Class UserFormat

#Region "変数"
        'ドライブ名
        Private driveName As String = String.Empty

#End Region

#Region "プロパティなど"

        Private _Result As E_Result = E_Result.unexpected
        ''' <summary>
        ''' 処理結果
        ''' </summary>
        Public ReadOnly Property Result() As E_Result
            Get
                Return _Result
            End Get
        End Property

        '列挙型
        Public Enum E_Result
            success    '成功
            exceptionErr '例外エラー
            userNotGet '管理者権限ユーザーがいない
            endTask    '強制終了
            unexpected '想定外の（予想外の）
        End Enum

        Private _ExceptionErr As Exception
        ''' <summary>
        ''' 例外
        ''' </summary>
        Public ReadOnly Property ExceptionErr() As Exception
            Get
                Return _ExceptionErr
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal drive As String)
            driveName = drive
        End Sub

#End Region

#Region "メソッド"

        ''' <summary>
        ''' 初期化スタート
        ''' </summary>
        ''' <remarks></remarks>
        Public Sub StartFormat()

            Using frmWait As New KLib.KDialog.procWaitMsg()

                frmWait.Proc = AddressOf RunFormat
                frmWait.ShowDialog()
                frmWait.Close()

                Select Case _Result
                    Case E_Result.success
                        MessageBox.Show("初期化が終了しました。", "初期化", MessageBoxButtons.OK, MessageBoxIcon.Information)

                    Case E_Result.exceptionErr
                        MessageBox.Show(_ExceptionErr.Message, "初期化", MessageBoxButtons.OK, MessageBoxIcon.Error)

                    Case E_Result.userNotGet
                        MessageBox.Show("管理者権限を持つユーザーが見つかりません。" & vbNewLine & "手動でファイルを削除して下さい", "初期化", MessageBoxButtons.OK, MessageBoxIcon.Warning)

                    Case E_Result.endTask
                        MessageBox.Show("処理に時間がかかった為、強制終了しました。ドライブを確認して下さい。", "初期化", MessageBoxButtons.OK, MessageBoxIcon.Warning)

                    Case E_Result.unexpected
                        MessageBox.Show("想定外のエラーが発生しました。", "初期化", MessageBoxButtons.OK, MessageBoxIcon.Error)

                End Select

            End Using

        End Sub

        '初期化を実行
        Private Sub RunFormat()

            '初期化するバッチファイル
            Dim formatBatFile As String = System.IO.Path.GetTempPath & "UserFormat.bat"

            Dim formatCmd As String = String.Empty
            Dim sw As System.IO.StreamWriter = Nothing

            'Admin権限のあるユーザーID
            Dim adminUserID As String = String.Empty

            'プロセスのクラス
            Dim clsProcess As New SystemUtil.ProcessUtil

            'ドライブのクラス
            Dim clsDrive As New Drive

            'ユーザーのクラス
            Dim clsUser As New SystemUtil.Wmi

            Dim psi As New System.Diagnostics.ProcessStartInfo()
            Dim cmd As String = String.Empty
            Dim processRun As System.Diagnostics.Process = Nothing

            Dim cntLoop As Integer
            Dim isEndFormat As Boolean = False
            Dim isEndCmd As Boolean = False

            Try
                '▼管理者権限のユーザーを取得しセットする
                adminUserID = clsUser.GetAdminUser

                If adminUserID.Equals("") Then
                    _Result = E_Result.userNotGet
                    Exit Sub
                End If

                '▼フォーマットするバッチファイルの作成

                '/Q ⇒ クイックフォーマット
                '/Y ⇒ エンターキーを押して下さいのメッセージに対応
                '/V ⇒ ボリュームラベルはなし
                formatCmd = String.Format("Format {0}: /Q /Y /V:", driveName.Substring(0, 1))
                sw = New System.IO.StreamWriter(formatBatFile, False, System.Text.Encoding.GetEncoding(932))
                sw.Write(formatCmd)
                sw.Close()

                '▼バッチファイルを起動

                'ComSpecのパスを取得する（コマンドプロンプト）
                psi.FileName = System.Environment.GetEnvironmentVariable("ComSpec")
                psi.UseShellExecute = False ' シェル機能を使用しない
                psi.CreateNoWindow = True   'ウィンドウを表示しないようにする
                '********************************************************************************
                '"runas"コマンドは別のユーザーとして実行する為のコマンド
                '"/savecred"は資格情報を利用するオプションで、一度入力されたパスワードは聞かれなくなる
                '"/c"は実行後閉じるために必要
                '********************************************************************************
                cmd = String.Format("/c runas /user:{0} /savecred ""{1}""", adminUserID, formatBatFile)

                psi.Arguments = cmd

                '起動
                processRun = System.Diagnostics.Process.Start(psi)

                '0.5秒待機
                System.Threading.Thread.Sleep(500)

                Dim arrP As System.Diagnostics.Process() = System.Diagnostics.Process.GetProcessesByName("cmd")

                '配列から1つずつ取り出す
                Dim nowP As System.Diagnostics.Process
                For Each nowP In arrP
                    '操作できないように、画面の外に移動させる
                    Dim rtn As Integer = MoveWindow(nowP.MainWindowHandle, 1000, 1000, 300, 200, 1)
                Next nowP

                'フォーマット中かどうかプロセスを調べる
                While (True)
                    If Not clsProcess.isExistProcess("format.com") Then
                        'フォーマット終了
                        isEndFormat = True
                    End If

                    If Not clsProcess.isExistProcess("cmd") Then
                        'コマンドプロンプトの処理が終了
                        isEndCmd = True
                    End If

                    If (isEndFormat = True) And (isEndCmd = True) Then
                        Exit While
                    End If

                    If cntLoop > 20 Then '10秒以上たっても終了していない為、強制終了する

                        '強制終了
                        Try
                            clsProcess.KillProcess("cmd")
                            clsProcess.KillProcess("runas")

                        Catch ex As Exception
                        End Try

                        _Result = E_Result.endTask

                        Exit Sub

                    End If

                    '0.5秒待機
                    System.Threading.Thread.Sleep(500)
                    cntLoop += 1

                End While

                'ファイルがないことを確認
                If clsDrive.isFileExist(driveName) Then
                    '想定外のエラー
                    _Result = E_Result.unexpected
                    Exit Sub
                End If

            Catch ex As Exception
                '例外エラー
                _ExceptionErr = ex
                _Result = E_Result.exceptionErr
                Exit Sub
            Finally
                If sw IsNot Nothing Then
                    sw.Dispose()
                End If
                System.IO.File.Delete(formatBatFile)
            End Try

            '成功
            _Result = E_Result.success

        End Sub

        'ウィンドウを移動する
        Private Declare Function MoveWindow Lib "user32" Alias "MoveWindow" _
            (ByVal hwnd As IntPtr, ByVal x As Integer, ByVal y As Integer, _
            ByVal nWidth As Integer, ByVal nHeight As Integer, _
            ByVal bRepaint As Integer) As Integer

#End Region

    End Class

End Namespace
