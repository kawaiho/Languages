Option Strict On

Public Class TicketBaseForm
    Implements IBaseForm

#Region "変数"

    '画面を閉じた後に表示するフォーム
    Private _ToBackForm As Form

    '画面初期化した時のアクティブコントロール
    Private _FirstControl As Control = Nothing

    'データベースアクセスクラス
    Private _Db As KLib.DB.SQLSeverUtil = Nothing

    'IMEの制御
    Private _IME As KLib.App.Ime = Nothing

    'イベントハンドラー
    'Private _TicketEventClass As TicketEventClass
    Private _EventClass As KLib.App.EventClass

    'メソッド委託された時使用するデリゲート型の変数
    Private _F01Run As CallBackProc_F01Run = Nothing
    Private _F02Run As CallBackProc_F02Run = Nothing
    Private _F03Run As CallBackProc_F03Run = Nothing
    Private _F04Run As CallBackProc_F04Run = Nothing
    Private _F05Run As CallBackProc_F05Run = Nothing
    Private _F06Run As CallBackProc_F06Run = Nothing
    Private _F07Run As CallBackProc_F07Run = Nothing
    Private _F08Run As CallBackProc_F08Run = Nothing
    Private _F09Run As CallBackProc_F09Run = Nothing
    Private _F10Run As CallBackProc_F10Run = Nothing
    Private _FormInitialize As CallBackProc_FormInitialize = Nothing
    Private _TestMethod As List(Of CallBackProc_TestMethod) = Nothing

    'デリゲート
    Delegate Sub CallBackProc_F01Run()
    Delegate Sub CallBackProc_F02Run()
    Delegate Sub CallBackProc_F03Run()
    Delegate Sub CallBackProc_F04Run()
    Delegate Sub CallBackProc_F05Run()
    Delegate Sub CallBackProc_F06Run()
    Delegate Sub CallBackProc_F07Run()
    Delegate Sub CallBackProc_F08Run()
    Delegate Sub CallBackProc_F09Run()
    Delegate Sub CallBackProc_F10Run()
    Delegate Sub CallBackProc_FormInitialize()
    Delegate Sub CallBackProc_TestMethod()

    'ボタン処理実行後のEnable
    Private _F01Enable As Boolean = True
    Private _F02Enable As Boolean = True
    Private _F03Enable As Boolean = True
    Private _F04Enable As Boolean = True
    Private _F05Enable As Boolean = True
    Private _F06Enable As Boolean = True
    Private _F07Enable As Boolean = True
    Private _F08Enable As Boolean = True
    Private _F09Enable As Boolean = True
    Private _F10Enable As Boolean = True
    Private _F11Enable As Boolean = True

#End Region

#Region "プロパティ　"

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' 閉じた後に戻るフォーム
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Property ToBackForm() As Form Implements IBaseForm.ToBackForm
        Set(ByVal value As Form)
            _ToBackForm = value
        End Set
        Get
            Return _ToBackForm
        End Get
    End Property

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' フォームロード時またはクリアボタン押下時のフォーカスのあるコントロール
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Property FirstControl() As Control Implements IBaseForm.FirstControl
        Set(ByVal value As Control)
            _FirstControl = value
        End Set
        Get
            Return _FirstControl
        End Get
    End Property

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' データベースアクセスクラス
    ''' </summary>
    ''' ---------------------------------------------------------------------
    ReadOnly Property Db() As KLib.DB.SQLSeverUtil
        Get
            '初めて使う時は、インスタンスを作成する
            If _Db Is Nothing Then
                _Db = New KLib.DB.SQLSeverUtil("")
            End If

            Return _Db
        End Get
    End Property

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' IME制御クラス
    ''' </summary>
    ''' ---------------------------------------------------------------------
    ReadOnly Property IME() As KLib.App.Ime
        Get
            '初めて使う時は、インスタンスを作成する
            If _IME Is Nothing Then
                _IME = New KLib.App.Ime
                _IME.Start()
            End If

            Return _IME
        End Get
    End Property

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' イベントハンドラークラス
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Property EventClass() As KLib.App.EventClass
        Get
            '初めて使う時は、インスタンスを作成する
            If _EventClass Is Nothing Then
                _EventClass = New KLib.App.EventClass(Me)
            End If

            Return _EventClass
        End Get
        Set(ByVal value As KLib.App.EventClass)
            _EventClass = value
        End Set
    End Property

    ' ''' --------------------------------------------------------------------
    ' ''' <summary>
    ' ''' チケットシステムのイベントハンドラークラス
    ' ''' </summary>
    ' ''' ---------------------------------------------------------------------
    'Property TicketEventClass() As TicketEventClass
    '    Get
    '        '初めて使う時は、インスタンスを作成する
    '        If _TicketEventClass Is Nothing Then
    '            _TicketEventClass = New TicketEventClass(Me, _Db)
    '        End If

    '        Return _TicketEventClass
    '    End Get
    '    Set(ByVal value As TicketEventClass)
    '        _TicketEventClass = value
    '    End Set
    'End Property

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' クリックされたボタン
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Private _ClickedButton As KLib.GraphicalButtonCtrl
    ReadOnly Property ClickedButton() As KLib.GraphicalButtonCtrl
        Get
            Return _ClickedButton
        End Get
    End Property

#End Region

#Region "プロパティ デリゲート型にメソッドをセット"

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F01Run() As CallBackProc_F01Run
        Set(ByVal value As CallBackProc_F01Run)
            _F01Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F02Run() As CallBackProc_F02Run
        Set(ByVal value As CallBackProc_F02Run)
            _F02Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F03Run() As CallBackProc_F03Run
        Set(ByVal value As CallBackProc_F03Run)
            _F03Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F04Run() As CallBackProc_F04Run
        Set(ByVal value As CallBackProc_F04Run)
            _F04Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F05Run() As CallBackProc_F05Run
        Set(ByVal value As CallBackProc_F05Run)
            _F05Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F06Run() As CallBackProc_F06Run
        Set(ByVal value As CallBackProc_F06Run)
            _F06Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F07Run() As CallBackProc_F07Run
        Set(ByVal value As CallBackProc_F07Run)
            _F07Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F08Run() As CallBackProc_F08Run
        Set(ByVal value As CallBackProc_F08Run)
            _F08Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F09Run() As CallBackProc_F09Run
        Set(ByVal value As CallBackProc_F09Run)
            _F09Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property F10Run() As CallBackProc_F10Run
        Set(ByVal value As CallBackProc_F10Run)
            _F10Run = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property FormInitialize() As CallBackProc_FormInitialize
        Set(ByVal value As CallBackProc_FormInitialize)
            _FormInitialize = value
        End Set
    End Property

    ''' <summary>
    ''' デリゲート型にメソッドをセットする
    ''' </summary>
    Public WriteOnly Property TestMethod() As CallBackProc_TestMethod
        Set(ByVal value As CallBackProc_TestMethod)
            If _TestMethod Is Nothing Then
                _TestMethod = New List(Of CallBackProc_TestMethod)
            End If
            _TestMethod.Add(value)
        End Set
    End Property

#End Region

#Region "プロパティ ボタン処理実行後のボタンのEnableをセット"

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F01Enable() As Boolean
        Set(ByVal value As Boolean)
            _F01Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F02Enable() As Boolean
        Set(ByVal value As Boolean)
            _F02Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F03Enable() As Boolean
        Set(ByVal value As Boolean)
            _F03Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F04Enable() As Boolean
        Set(ByVal value As Boolean)
            _F04Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F05Enable() As Boolean
        Set(ByVal value As Boolean)
            _F05Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F06Enable() As Boolean
        Set(ByVal value As Boolean)
            _F06Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F07Enable() As Boolean
        Set(ByVal value As Boolean)
            _F07Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F08Enable() As Boolean
        Set(ByVal value As Boolean)
            _F08Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F09Enable() As Boolean
        Set(ByVal value As Boolean)
            _F09Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F10Enable() As Boolean
        Set(ByVal value As Boolean)
            _F10Enable = value
        End Set
    End Property

    ''' <summary>
    ''' ボタン処理実行後のボタンのEnableをセットする。
    ''' 一回しか処理しない(バッチ処理)などの場合にFalseをセットする。
    ''' デフォルトはTrue。
    ''' </summary>
    Public WriteOnly Property F11Enable() As Boolean
        Set(ByVal value As Boolean)
            _F11Enable = value
        End Set
    End Property

#End Region

#Region "コンストラクタ"

    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。

        Try
            'ハンドルを追加する
            ButtonClickAddHandler()

            'インスタンス作成
            '_Db = New MyLib.DBAccess(clsBaseData.strMainConString)
            '_IME = New MyLib.MyIme
            '_IME.Start()
            '_TicketEventClass = New TicketEventClass(Me, _Db)

        Catch ex As Exception
            'Throw New Exception(MyLib.MyMessage.GetSimpleExceptionMessaage(MethodBase.GetCurrentMethod()), ex)
        End Try

    End Sub

#End Region

#Region "フォームイベント"

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' フォームロード
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Private Sub TicketBaseForm_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles MyBase.Load

        Try
            '一時的なアクティブコントロール
            Me.ActiveControl = Me.btnF12

            If _FormInitialize IsNot Nothing Then
                _FormInitialize()
            End If

            'アクティブコントロール
            If _FirstControl IsNot Nothing Then
                Me.ActiveControl = _FirstControl
            End If

            Me.ToolStripMsg.Text = "フォームがロードされました。"

        Catch ex As Exception
            'MyLib.App.ExceptionRun(New StackFrame(True), ex, clsBaseData.bolDebug)
        End Try

    End Sub

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' フォームのキーダウンイベント
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Protected Overrides Sub Form1_KeyDown(ByVal sender As Object, ByVal e As System.Windows.Forms.KeyEventArgs)

        Try
            'Enterキーで移動
            'If MyLib.MyForm.Form_KeyDown(Me, e) Then
            '    Exit Sub
            'End If

            Select Case e.KeyCode
                Case Keys.F1
                    If (_F01Run IsNot Nothing) AndAlso Me.btnF01.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF01
                        buttonClick(Me.btnF01, e)
                    End If

                Case Keys.F2
                    If (_F02Run IsNot Nothing) AndAlso Me.btnF02.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF02
                        buttonClick(Me.btnF02, e)
                    End If

                Case Keys.F3
                    If (_F03Run IsNot Nothing) AndAlso Me.btnF03.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF03
                        buttonClick(Me.btnF03, e)
                    End If

                Case Keys.F4
                    If (_F04Run IsNot Nothing) AndAlso Me.btnF04.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF04
                        buttonClick(Me.btnF04, e)
                    End If

                Case Keys.F5
                    If (_F05Run IsNot Nothing) AndAlso Me.btnF05.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF05
                        buttonClick(Me.btnF05, e)
                    End If

                Case Keys.F6
                    If (_F06Run IsNot Nothing) AndAlso Me.btnF06.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF06
                        buttonClick(Me.btnF06, e)
                    End If

                Case Keys.F7
                    If (_F07Run IsNot Nothing) AndAlso Me.btnF07.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF07
                        buttonClick(Me.btnF07, e)
                    End If

                Case Keys.F8
                    If (_F08Run IsNot Nothing) AndAlso Me.btnF08.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF08
                        buttonClick(Me.btnF08, e)
                    End If

                Case Keys.F9
                    If (_F09Run IsNot Nothing) AndAlso Me.btnF09.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF09
                        buttonClick(Me.btnF09, e)
                    End If

                Case Keys.F10
                    If (_F10Run IsNot Nothing) AndAlso Me.btnF10.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF10
                        buttonClick(Me.btnF10, e)
                    End If

                    'If clsBaseData.bolDebug Then
                    '    If _TestMethod IsNot Nothing Then
                    '        Console.WriteLine("■テストを開始します。")
                    '        For i As Integer = 0 To _TestMethod.Count - 1
                    '            Console.WriteLine("-- テスト" & i + 1 & " --")
                    '            _TestMethod(i).Invoke()
                    '        Next

                    '        Console.WriteLine("■テストが終了しました。")
                    '    End If
                    'End If

                Case Keys.F11
                    'クリアボタン
                    If (_FormInitialize IsNot Nothing) AndAlso Me.btnF11.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF11
                        btnF11_Click(Me.btnF11, e)
                    End If

                Case Keys.F12
                    '閉じるボタン
                    If Me.btnF12.Enabled Then
                        '2010/08/05 追加
                        Me.ActiveControl = Me.btnF12
                        btnF12_Click(Me.btnF12, e)
                    End If

            End Select

        Catch ex As Exception
            'MyLib.App.ExceptionRun(New StackFrame(True), ex, clsBaseData.bolDebug)
        End Try

    End Sub

#End Region

#Region "ボタンクリックのハンドル"

    'ハンドルを追加する
    Private Sub ButtonClickAddHandler()
        AddHandler btnF01.Click, AddressOf buttonClick
        AddHandler btnF02.Click, AddressOf buttonClick
        AddHandler btnF03.Click, AddressOf buttonClick
        AddHandler btnF04.Click, AddressOf buttonClick
        AddHandler btnF05.Click, AddressOf buttonClick
        AddHandler btnF06.Click, AddressOf buttonClick
        AddHandler btnF07.Click, AddressOf buttonClick
        AddHandler btnF08.Click, AddressOf buttonClick
        AddHandler btnF09.Click, AddressOf buttonClick
        AddHandler btnF10.Click, AddressOf buttonClick
        AddHandler btnF11.Click, AddressOf btnF11_Click
        AddHandler btnF12.Click, AddressOf btnF12_Click
    End Sub

    'ハンドルを外す
    Private Sub ButtonClickRemoveHandler()
        RemoveHandler btnF01.Click, AddressOf buttonClick
        RemoveHandler btnF02.Click, AddressOf buttonClick
        RemoveHandler btnF03.Click, AddressOf buttonClick
        RemoveHandler btnF04.Click, AddressOf buttonClick
        RemoveHandler btnF05.Click, AddressOf buttonClick
        RemoveHandler btnF06.Click, AddressOf buttonClick
        RemoveHandler btnF07.Click, AddressOf buttonClick
        RemoveHandler btnF08.Click, AddressOf buttonClick
        RemoveHandler btnF09.Click, AddressOf buttonClick
        RemoveHandler btnF10.Click, AddressOf buttonClick
        RemoveHandler btnF11.Click, AddressOf btnF11_Click
        RemoveHandler btnF12.Click, AddressOf btnF12_Click
    End Sub

#End Region

#Region "ボタンクリック"

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' F01～F10のボタンクリック処理
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Private Sub buttonClick(ByVal sender As System.Object, ByVal e As System.EventArgs)

        Me.ToolStripMsg.Text = ""
        Dim exDataKey As String = "基底フォームでのメソッド名"
        Dim exDataValue As String = String.Empty

        Try
            Me.Cursor = Cursors.WaitCursor

            'ハンドルを外す
            ButtonClickRemoveHandler()

            'クリックされたボタン
            _ClickedButton = CType(sender, KLib.GraphicalButtonCtrl)

            'アクティブコントロールを退避
            Me.ActiveControl = Me.btnF12

            Select Case True
                Case sender Is Me.btnF01
                    exDataValue = "btnF01_Click"
                    If (_F01Run IsNot Nothing) AndAlso Me.btnF01.Enabled Then
                        '二重クリックを防止する為、使用不可にしておく
                        btnF01.Enabled = False
                        btnF01_Click()
                        btnF01.Enabled = _F01Enable
                    End If
                Case sender Is Me.btnF02
                    exDataValue = "btnF02_Click"
                    If (_F02Run IsNot Nothing) AndAlso Me.btnF02.Enabled Then
                        btnF02.Enabled = False
                        btnF02_Click()
                        btnF02.Enabled = _F02Enable
                    End If
                Case sender Is Me.btnF03
                    exDataValue = "btnF03_Click"
                    If (_F03Run IsNot Nothing) AndAlso Me.btnF03.Enabled Then
                        btnF03.Enabled = False
                        btnF03_Click()
                        btnF03.Enabled = _F03Enable
                    End If
                Case sender Is Me.btnF04
                    exDataValue = "btnF04_Click"
                    If (_F04Run IsNot Nothing) AndAlso Me.btnF04.Enabled Then
                        btnF04.Enabled = False
                        btnF04_Click()
                        btnF04.Enabled = _F04Enable
                    End If
                Case sender Is Me.btnF05
                    exDataValue = "btnF05_Click"
                    If (_F05Run IsNot Nothing) AndAlso Me.btnF05.Enabled Then
                        btnF05.Enabled = False
                        btnF05_Click()
                        btnF05.Enabled = _F05Enable
                    End If
                Case sender Is Me.btnF06
                    exDataValue = "btnF06_Click"
                    If (_F06Run IsNot Nothing) AndAlso Me.btnF06.Enabled Then
                        btnF06.Enabled = False
                        btnF06_Click()
                        btnF06.Enabled = _F06Enable
                    End If
                Case sender Is Me.btnF07
                    exDataValue = "btnF07_Click"
                    If (_F07Run IsNot Nothing) AndAlso Me.btnF07.Enabled Then
                        btnF07.Enabled = False
                        btnF07_Click()
                        btnF07.Enabled = _F07Enable
                    End If
                Case sender Is Me.btnF08
                    exDataValue = "btnF08_Click"
                    If (_F08Run IsNot Nothing) AndAlso Me.btnF08.Enabled Then
                        btnF08.Enabled = False
                        btnF08_Click()
                        btnF08.Enabled = _F08Enable
                    End If
                Case sender Is Me.btnF09
                    exDataValue = "btnF09_Click"
                    If (_F09Run IsNot Nothing) AndAlso Me.btnF09.Enabled Then
                        btnF09.Enabled = False
                        btnF09_Click()
                        btnF09.Enabled = _F09Enable
                    End If
                Case sender Is Me.btnF10
                    exDataValue = "btnF10_Click"
                    If (_F10Run IsNot Nothing) AndAlso Me.btnF10.Enabled Then
                        btnF10.Enabled = False
                        btnF10_Click()
                        btnF10.Enabled = _F10Enable
                    End If
            End Select

        Catch ex As Exception
            ex.Data.Add(exDataKey, exDataValue)
            'MyLib.App.ExceptionRun(New StackFrame(True), ex, clsBaseData.bolDebug)
        Finally
            Application.DoEvents()
            'ハンドルを戻す
            ButtonClickAddHandler()
            Me.Cursor = Cursors.Default
        End Try

    End Sub

    Private Sub btnF01_Click()
        _F01Run()
    End Sub

    Private Sub btnF02_Click()
        _F02Run()
    End Sub

    Private Sub btnF03_Click()
        _F03Run()
    End Sub

    Private Sub btnF04_Click()
        _F04Run()
    End Sub

    Private Sub btnF05_Click()
        _F05Run()
    End Sub

    Private Sub btnF06_Click()
        _F06Run()
    End Sub

    Private Sub btnF07_Click()
        _F07Run()
    End Sub

    Private Sub btnF08_Click()
        _F08Run()
    End Sub

    Private Sub btnF09_Click()
        _F09Run()
    End Sub

    Private Sub btnF10_Click()
        _F10Run()
    End Sub

    Overridable Sub btnF11_Click(ByVal sender As System.Object, ByVal e As System.EventArgs)

        Dim exDataKey As String = "基底フォームでのメソッド名"
        Dim exDataValue As String = "btnF11_Click"

        Try
            'ハンドルを外す
            ButtonClickRemoveHandler()
            btnF11.Enabled = False
            FormInitialize_Run()
            btnF11.Enabled = _F11Enable

        Catch ex As Exception
            ex.Data.Add(exDataKey, exDataValue)
            'MyLib.App.ExceptionRun(New StackFrame(True), ex, clsBaseData.bolDebug)
        Finally
            Application.DoEvents()
            'ハンドルを戻す
            ButtonClickAddHandler()
        End Try

    End Sub

    Public Sub FormInitialize_Run()


        Try
            '一時的なアクティブコントロール
            Me.ActiveControl = Me.btnF12

            Me.ToolStripMsg.Text = ""
            _FormInitialize()

            'アクティブコントロール
            If _FirstControl IsNot Nothing Then
                Me.ActiveControl = _FirstControl
            End If

            Me.ToolStripMsg.Text = "クリアされました。"

        Catch ex As Exception
            'Throw New Exception(MyLib.MyMessage.GetSimpleExceptionMessaage(MethodBase.GetCurrentMethod()), ex)
        End Try

    End Sub

    ''' --------------------------------------------------------------------
    ''' <summary>
    ''' F12ボタンクリック処理（閉じるボタン）
    ''' </summary>
    ''' ---------------------------------------------------------------------
    Overridable Sub btnF12_Click(ByVal sender As System.Object, ByVal e As System.EventArgs)

        Try
            If (_ToBackForm IsNot Nothing) AndAlso (Not _ToBackForm.IsDisposed) Then
                _ToBackForm.Show()
            Else
                'MessageBox.Show("戻るフォームがセットされていません。")
                'Dim f As New frmMain
                'f.Show()
            End If

            Me.Close()

        Catch ex As Exception
            'MyLib.App.ExceptionRun(New StackFrame(True), ex, clsBaseData.bolDebug)
        End Try

    End Sub

#End Region

End Class
