Public Class Form1

    Private _waitDialogMessage As String            'お待ちくださいダイアログの表示メッセージ
    Private _opacity As Double                     'お待ちくださいダイアログの透明度


#Region "イベント　"

    Protected Overridable Sub Form1_KeyUp(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyEventArgs) _
    Handles Me.KeyUp

        Try
            If (e.KeyCode = Keys.S) Then
                If e.Control Then
                    'Dim f As New InformationForm(InformationForm.用途.操作説明, Me.Name)
                    'f.Show()
                End If

                'ElseIf (e.KeyCode = Keys.A) Then
                '    If e.Control Then
                '        Dim f As New InformationForm(InformationForm.用途.メモ用, Me.Name)
                '        f.Show()
                '    End If

            End If

        Catch ex As Exception
            'MyLib.App.ExceptionRun(New StackFrame(True), ex, clsBaseData.bolDebug)
        End Try

    End Sub

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' ステータスバーの初期設定
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Private Sub Form1_Load(ByVal sender As Object, ByVal e As System.EventArgs) Handles Me.Load

        Me.ToolStripPcName.Text = My.Computer.Name
        Me.ToolStripMsg.Text = ""
        Me.ToolStripUser.Text = ""
        Me.ToolStripDate.Text = Now.ToString
        Me.TimerUpdateTime.Enabled = True

    End Sub

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' ステータスバーの現在時刻更新
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Private Sub Timer1_Tick(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles TimerUpdateTime.Tick
        Me.ToolStripDate.Text = Now.ToString
    End Sub

    '''' --------------------------------------------------------------------
    '''' <summary>
    '''' お待ちくださいダイアログ表示
    '''' </summary>
    '''' ---------------------------------------------------------------------
    'Private Sub waitDialogWorker_DoWork(ByVal sender As System.Object, ByVal e As System.ComponentModel.DoWorkEventArgs) Handles waitDialogWorker.DoWork
    '    showWaitDialog(sender, e, _waitDialogMessage, _opacity)
    'End Sub

    '2010/05/17 追加
    'フォーム上をダブルクリックでウィンドウを最小化する
    Private Sub TicketBaseForm_DoubleClick(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles MyBase.DoubleClick
        Me.WindowState = FormWindowState.Minimized
    End Sub


#End Region


#Region "オーバーライド　"

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' エンターキー押下時に次のフォーカスへ移動
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Protected Overridable _
    Sub Form1_KeyDown(ByVal sender As Object, ByVal e As System.Windows.Forms.KeyEventArgs) Handles Me.KeyDown
        Select Case e.KeyCode
            Case Keys.Enter
                Dim forward As Boolean = e.Modifiers <> Keys.Shift
                Me.SelectNextControl(Me.ActiveControl, forward, True, True, True)
                'e.Handled = True
        End Select
    End Sub


    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' フォームの移動を不可にする
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Protected Overrides Sub WndProc(ByRef m As Message)
        Const WM_SYSCOMMAND As Integer = &H112
        Const SC_MOVE As Integer = &HF010
        Const SC_MASK As Integer = &HFFF0

        ' フォームの移動を捕捉したら以降の制御をカットする
        If m.Msg = WM_SYSCOMMAND AndAlso (m.WParam.ToInt32() And SC_MASK) = SC_MOVE Then
            Return
        End If

        ' 基本クラスのメソッドを実行する
        MyBase.WndProc(m)
    End Sub


#End Region


#Region "プライベートメソッド　"

    ''''*/-----------------------------------------------------------------/*
    '''' <summary>
    '''' しばらくお待ちくださいダイアログを表示
    '''' </summary>
    '''' <param name="worker">DoWorkイベントのsenderをセット</param>
    '''' <param name="e">DoWorkイベントのeをセット</param>
    '''' <param name="titleString">XXX中です。のXXXを変えたい場合セット</param>
    '''' <param name="opacity">ダイアログが移動可能ならTUREをセット</param>
    ''''*/-----------------------------------------------------------------/*
    'Private Sub showWaitDialog(ByVal worker As System.ComponentModel.BackgroundWorker, ByVal e As System.ComponentModel.DoWorkEventArgs, Optional ByVal titleString As String = Nothing, Optional ByVal opacity As Double = 1)

    '    Dim waitDialog As New frmInfo



    '    'タイトル設定ありならセットする
    '    If titleString IsNot Nothing Then
    '        waitDialog.SetTitle = titleString
    '    End If

    '    '透明度セット
    '    waitDialog.Opacity = opacity

    '    'お待ちくださいフォームを開く
    '    waitDialog.Show()
    '    waitDialog.Focus()

    '    Try
    '        Do
    '            '画面リフレッシュ
    '            waitDialog.Refresh()
    '            Threading.Thread.Sleep(200)
    '            Application.DoEvents()


    '            'キャンセルされていればイベントを終了し、ダイアログを閉じる
    '            If worker.CancellationPending = True Then
    '                e.Cancel = True
    '                Return
    '            End If
    '        Loop

    '    Catch ex As Exception
    '        ShowErrorMessage("お待ちくださいダイアログでエラーが発生しました", ex)
    '    Finally
    '        waitDialog.Close()
    '        waitDialog.Dispose()
    '    End Try

    'End Sub

#End Region


#Region "プロテクトメソッド "

    '''' --------------------------------------------------------------------
    '''' <summary>
    '''' お待ちくださいメッセージの表示
    '''' </summary>
    '''' <param name="waitMessage">メッセージ内容 (デフォルトは「処理中です。」)</param>
    '''' <param name="opacity">ダイアログの透明度</param>
    '''' ---------------------------------------------------------------------
    'Protected Sub ShowWaitDialog(Optional ByVal waitMessage As String = Nothing, Optional ByVal opacity As Double = 1)

    '    Try
    '        '指定文字があれば使用する
    '        If waitMessage IsNot Nothing Then
    '            _waitDialogMessage = waitMessage
    '        End If

    '        '透明度セット
    '        _opacity = opacity

    '        '既にダイアログが表示されていないか確認後バックグラウンドで実行
    '        If waitDialogWorker.IsBusy = False Then
    '            waitDialogWorker.RunWorkerAsync()
    '        End If

    '    Catch ex As Exception
    '        ShowErrorMessage("お待ちくださいメッセージ表示処理でエラーが発生しました", ex)
    '    End Try

    'End Sub

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' お待ちくださいメッセージを閉じる
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Protected Sub CloseWaitDialog()

        Try
            'ダイアログが表示中なら閉じる
            If waitDialogWorker.IsBusy = True Then
                waitDialogWorker.CancelAsync()
                _waitDialogMessage = "処理中です。"
            End If

        Catch ex As Exception
            ShowErrorMessage("お待ちくださいメッセージを閉じる処理でエラーが発生しました", ex)
        End Try

    End Sub

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' エラーメッセージを表示
    ''' </summary>
    ''' <param name="errorMessage">表示するエラーメッセージ</param>
    ''' <param name="ex">エラー詳細を表示させる為の例外クラス</param>
    ''' ---------------------------------------------------------------------
    Protected Sub ShowErrorMessage(ByVal errorMessage As String, Optional ByVal ex As Exception = Nothing)

        'Dim dataAccess As New clsCommonDataAccess

        'お待ちくださいダイアログが開いていれば閉じる。
        CloseWaitDialog()

        '例外クラスを引数に入れてあるなら詳細なエラー内容を表示
        If ex IsNot Nothing Then

            MessageBox.Show(errorMessage & vbCrLf & vbCrLf & "エラーメッセージ：" & vbCrLf & ex.Message & vbCrLf & vbCrLf & "発生場所：" & vbCrLf & ex.StackTrace & vbCrLf & vbCrLf, "Error", MessageBoxButtons.OK, MessageBoxIcon.Error, MessageBoxDefaultButton.Button1, MessageBoxOptions.DefaultDesktopOnly)

            'エラーログをDBに登録する
            'If dataAccess.EntryErrorLog(errorMessage, ex.Message, ex.StackTrace) = False Then
            '    MessageBox.Show("エラーログのDB登録に失敗しました" & vbCrLf & "その他に影響はありません", "Error", MessageBoxButtons.OK, MessageBoxIcon.Error, MessageBoxDefaultButton.Button1, MessageBoxOptions.DefaultDesktopOnly)
            'End If
        Else
            MessageBox.Show(errorMessage & vbCrLf, "Error", MessageBoxButtons.OK, MessageBoxIcon.Error, MessageBoxDefaultButton.Button1, MessageBoxOptions.DefaultDesktopOnly)
        End If



        Me.Refresh()

    End Sub

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' 情報メッセージを表示
    ''' </summary>
    ''' <param name="infoMessage">表示する情報メッセージ</param>
    ''' ---------------------------------------------------------------------
    Protected Sub ShowInfoMessage(ByVal infoMessage As String)

        MessageBox.Show(infoMessage, "Info", MessageBoxButtons.OK, MessageBoxIcon.Information, MessageBoxDefaultButton.Button1, MessageBoxOptions.DefaultDesktopOnly)

        Me.Refresh()

    End Sub


    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' 確認メッセージを表示
    ''' </summary>
    ''' <param name="confirmMessage">表示する確認メッセージ</param>
    ''' <returns>メッセージボックスのDialogResultと同一</returns>
    ''' ---------------------------------------------------------------------
    Protected Function ShowConfirmMessage(ByVal confirmMessage As String) As DialogResult
        Dim result As DialogResult

        result = MessageBox.Show(confirmMessage, "確認", MessageBoxButtons.OKCancel, MessageBoxIcon.Information, MessageBoxDefaultButton.Button3, MessageBoxOptions.DefaultDesktopOnly)

        Me.Refresh()

        Return result

    End Function

    '''' --------------------------------------------------------------------
    '''' <summary>
    '''' 印刷確認メッセージを表示
    '''' </summary>
    '''' <param name="confirmMessage">表示する確認メッセージ</param>
    '''' <param name="previewFlag">設定されるプレビューフラグ</param>
    '''' <returns>押下されたボタンを表す列挙体 </returns>
    '''' ---------------------------------------------------------------------
    'Protected Function ShowPrintConfirmMessage(ByVal confirmMessage As String, ByRef previewFlag As Boolean) As Integer

    '    '確認メッセージをセット
    '    ConfirmDialogPrintOrPreview.Message = confirmMessage

    '    '確認メッセージ表示
    '    ConfirmDialogPrintOrPreview.ShowDialog()

    '    '押下されたボタンによりプレビューフラグ設定
    '    Select Case ConfirmDialogPrintOrPreview.Result

    '        Case ConfirmDialogPrintOrPreview.ClickButtonType.print
    '            '印刷
    '            previewFlag = False

    '        Case ConfirmDialogPrintOrPreview.ClickButtonType.preview
    '            'プレビュー
    '            previewFlag = True

    '    End Select

    '    '押されたボタンを表す列挙体を返す　(印刷, プレビュー, キャンセル)
    '    Return ConfirmDialogPrintOrPreview.Result

    'End Function

    ''''*/----------------------------------------------------------------------------------------
    '''' <summary>
    '''' 選択されている締日をチェックして、正しい締日なら引数にセット
    '''' </summary>
    '''' <param name="nullAbleDtPicker">チェック対象のNullAbleDateTimePicker</param>
    '''' <param name="締日">日付型の締日がセットされる</param>
    '''' <returns>TRUE:正しい締日なので引数にセットされた
    '''' 　　　　 FALSE:無効の締日なので引数にセットされていない</returns>
    ''''*/----------------------------------------------------------------------------------------
    'Protected Function CheckAndSet締日(ByVal nullAbleDtPicker As NullableDateTimePicker, ByRef 締日 As Date) As Boolean

    '    Try
    '        '日付空欄かチェック
    '        If nullAbleDtPicker.Value Is Nothing Then
    '            Return False
    '        End If

    '        '日付型締日をセット
    '        締日 = DirectCast(nullAbleDtPicker.Value, Date)

    '        '正しい締日かチェック   
    '        If Not (締日.Day = 10 OrElse 締日.Day = 15 OrElse 締日.Day = 20 OrElse 締日.Day = 25 OrElse 締日.AddDays(1).Day = 1) Then
    '            Return False
    '        End If

    '        Return True

    '    Catch ex As Exception
    '        Return False
    '    End Try

    'End Function



#End Region


#Region "プロパティ　"

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' お待ちくださいメッセージのメッセージを設定
    ''' </summary>
    ''' <value>表示したいメッセージ</value>
    ''' ---------------------------------------------------------------------
    Protected WriteOnly Property WaitDialogMessage() As String
        Set(ByVal value As String)
            _waitDialogMessage = value
        End Set
    End Property

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' ステータスバーの表示設定
    ''' </summary>
    ''' <value>TRUE:表示　FALSE:非表示</value>
    ''' ---------------------------------------------------------------------
    Protected WriteOnly Property VisbleStatusBar() As Boolean
        Set(ByVal value As Boolean)
            Me.StatusStrip1.Visible = value
        End Set
    End Property

#End Region


End Class
