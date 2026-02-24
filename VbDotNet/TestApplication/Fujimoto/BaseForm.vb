Imports System.Windows.Forms
Imports System.Data.SqlClient
Imports System.Text

Namespace KForm

    Public Class BaseForm

        ''' <summary>
        ''' 一つ前のコントロールを表す
        ''' 現在フォーカスを持っているコントロールのひとつ前にフォーカスを持っていたコントロールを保持する
        ''' </summary>
        ''' <remarks></remarks>
        Friend _PrevControl As Control = Nothing

        ''' <summary>
        ''' 一つ前の入力系コントロールを表す
        ''' </summary>
        ''' <remarks></remarks>
        Friend _PrevInputControl As Control = Nothing

        ''' <summary>
        ''' 最後に入力されたキーイベントを保持する
        ''' </summary>
        ''' <remarks></remarks>
        Friend _LastKey As KeyEventArgs

        ''' <summary>
        ''' Enterキー(もしくは↑↓)を押したことで移動する移動先を保持する
        ''' Kng～コントロールのOnLeaveで移動先(ActiveControl)をセットすること
        ''' EnabledchangeOnLeave()
        ''' で変更されていない場合は、再度SelectNextControlで移動させる
        ''' （変更されている場合は、Validatedの途中で明示的にフォーカスの再セットを
        ''' 　していると考えられるため）
        ''' </summary>
        ''' <remarks></remarks>
        Friend _SelectedNextControl As Control = Nothing

        ''' <summary>
        ''' 直前にフォーカスを保持していたコントロールを返す
        ''' 「F3」キーを押した際に、"直前"のコントロールに対して検索を行うために必要
        ''' </summary>
        ''' <value></value>
        ''' <returns>"直前"のコントロール</returns>
        ''' <remarks>
        ''' "直前"とは？
        ''' ファンクションボタンの押され方で、ファンクション処理対象コントロールの取得方法を変える
        ''' 必要がある。
        ''' <para>
        ''' １：キーボードの「ファンクションキー」を押した場合
        ''' 　　ファンクションボタンにフォーカスが移動しないので、ActiveControlが処理対象コントロール</para>
        ''' <para>
        ''' ２：「ファンクションボタンをクリック」した場合
        ''' 　　ファンクションボタンにフォーカスが遷移済みなので、_PrevControleが処理対象コントロール</para>
        ''' <para>
        ''' PrevControlInFunctionKeyというような名前にすべきだが今更変更できない
        ''' </para>
        ''' </remarks>
        Public ReadOnly Property PrevControlInFunctionKey() As Control
            Get
                '' ファンクションキーを押した場合は、フォーカスが移動しない
                '' クリックした場合は、ボタンにフォーカスが移動する
                '' そのため、以下の判断を加える
                '' ActiveControl がTextBoxの場合は、ファンクションキーを押した(ActiveControlが直前）
                '' ActiveControl がButtonの場合は、クリックした(_PrevControleが直前）
                'If TypeOf ActiveControl Is GrapeCity.Win.Input.Edit Then
                '    Return ActiveControl
                'ElseIf TypeOf ActiveControl Is GrapeCity.Win.Input.Number Then
                '    Return ActiveControl
                'ElseIf TypeOf ActiveControl Is GrapeCity.Win.Input.Date Then
                '    Return ActiveControl
                'ElseIf TypeOf ActiveControl Is GrapeCity.Win.Input.Combo Then
                '    Return ActiveControl
                'ElseIf TypeOf ActiveControl Is GrapeCity.Win.ElTabelle.MultiRowSheet Then
                '    Return ActiveControl
                'ElseIf TypeOf ActiveControl Is SNCommonLib.SNControls.SNRadio Then
                '    Return ActiveControl
                'ElseIf TypeOf ActiveControl Is SNCommonLib.SNControls.SNCheck Then
                '    Return ActiveControl
                'ElseIf TypeOf ActiveControl Is SNCommonLib.SNControls.SNButton AndAlso Not DirectCast(ActiveControl, SNCommonLib.SNControls.SNButton).IsFunctionButton Then 'A-20110323
                '    ' FunctionKey以外のボタンは、「前」コントロール対象とする
                '    Return ActiveControl 'A-20110323
                'Else
                '    Return _PrevInputControl
                'End If

                Return ActiveControl
            End Get
        End Property

        ''' <summary>
        ''' 現在フォーカスを持っているコントロールの前にフォーカスを保持していたコントロールを返す
        ''' PrevControlInFunctionKeyプロパティーとは異なり、ファンクションボタンをクリックしたときと、
        ''' ファンクションキーを押した場合で取得できるコントロールが異なる
        ''' （純粋に一つ前のコントロールを返す）
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>本来ならこちらがPrevControl</remarks>
        Public Property PrevControl() As Control
            Get
                Return Me._PrevControl
            End Get
            Set(ByVal value As Control)
                _PrevControl = value
                'If TypeOf value Is GrapeCity.Win.Input.Edit Then
                '    _PrevInputControl = value
                'ElseIf TypeOf value Is GrapeCity.Win.Input.Number Then
                '    _PrevInputControl = value
                'ElseIf TypeOf value Is GrapeCity.Win.Input.Date Then
                '    _PrevInputControl = value
                'ElseIf TypeOf value Is GrapeCity.Win.Input.Combo Then
                '    _PrevInputControl = value
                'ElseIf TypeOf value Is GrapeCity.Win.ElTabelle.MultiRowSheet Then
                '    _PrevInputControl = value
                'ElseIf TypeOf value Is SNCommonLib.SNControls.SNRadio Then
                '    _PrevInputControl = value
                'ElseIf TypeOf value Is SNCommonLib.SNControls.SNCheck Then
                '    _PrevInputControl = value
                'ElseIf TypeOf value Is SNCommonLib.SNControls.SNButton AndAlso Not DirectCast(value, SNCommonLib.SNControls.SNButton).IsFunctionButton Then 'A-20110323
                '    ' FunctionKey以外のボタンは、「前」コントロール対象とする
                '    _PrevInputControl = value 'A-20110323
                'End If
            End Set
        End Property

        Public Sub New()
            ' この呼び出しは、Windows フォーム デザイナで必要です。
            InitializeComponent()
            ' InitializeComponent() 呼び出しの後で初期化を追加します。

            'Me.FuncKeyManager = New FunctionKeyManager(Me)

            'Me.SetStyle(ControlStyles.DoubleBuffer, True)
            'Me.SetStyle(ControlStyles.UserPaint, True)
            'Me.SetStyle(ControlStyles.AllPaintingInWmPaint, True)

            ' 画面表示時のちらつきを抑える
            Me.Opacity = 0 'A-20090115 画面のちらつきを抑えるためコンストラクタで透明にするよう設定
        End Sub

        ''' <summary>
        ''' 画面のちらつきを消すため、親ウィンドウロード時に「ウィンドウの不透明度0%」にセットする
        ''' その後Application｡Idleイベントにて不透明度を1にして画面を表示させる
        ''' </summary>
        ''' <param name="e"></param>
        ''' <remarks></remarks>
        Protected Overrides Sub OnLoad(ByVal e As System.EventArgs)

            Me.Opacity = 0 'A-20090115 画面のちらつきを抑えるためOnLoadの先頭へ移動

            If IO.File.Exists("system.ico") Then
                Dim btnIcon As New Drawing.Icon("system.ico")
                Me.Icon = btnIcon
            End If

            ' 法人ごとにアイコンを変更
            'Dim uinfo As UserInfo = UserInfo.GetCurrentInfo()
            'If uinfo IsNot Nothing Then
            '    Dim icoFile As String = String.Format("system{0}.ico", uinfo.KOJO_CD)
            '    If IO.File.Exists(icoFile) Then
            '        Dim btnIcon As New Drawing.Icon(icoFile)
            '        Me.Icon = btnIcon
            '    End If
            'End If


            ' ラベルやボタンに'&'が入っても問題ないようにするためUseMnemonicプロパティーをfalseにセットする
            'FormUtil.SetUseMnemonicFalse(Me)


            '  日付のTwoYearMaxを2099に変更する。
            'FormUtil.SetTwoDigitYearMax2099(Me)

            Dim ScreenWidth As Integer = SystemInformation.WorkingArea.Width
            Dim ScreenHeight As Integer = SystemInformation.WorkingArea.Height
            If Not Me.DesignMode Then
                '画面中央へ移動
                Me.Location = New Drawing.Point(CInt((ScreenWidth - Me.Width) / 2), CInt((ScreenHeight - Me.Height) / 2))
            End If

            '20090302↓ HACK Load中にVisibleをFalse→Trueで切り替えることで、Loadイベント内で.focus()メソッドに
            '                よるフォーカス切り替えが有効になる。
            '               （通常はcontrol.focus()は失敗する。form.ActiveControl = controlで行う必要がある）
            'Me.Visible = False
            'Me.Visible = True
            '20090302↑
            MyBase.OnLoad(e)

            'A-20110408 OnLoadより前で実行した場合、継承先フォームのLoadイベントでF2が復活している場合がある
            ' 問題回避のため、Loadイベント後にF2を削除する
            ' 明細コントロールの場合は、F2のショートカットを削除する
            'FormUtil.RemoveF2ElTabelle(Me)

            'D-20091126 ↓
            ''A-MINE ↓ バージョン情報と更新日を画面のタイトルバーに出力
            ''If Me.GetType().Name <> "UedaKbnKensakuUI" Then                                    'D-20090205
            ''If Me.GetType().Name <> "UedaKbnKensakuUI" AndAlso Not VersionExisted(Me.Text) Then 'A-20090205    'D-Ueda-20090930
            'If Not VersionExisted(Me.Text) Then                                                                 'A-Ueda-20090930
            '    Dim asm As System.Reflection.Assembly = Me.GetType().Assembly
            '    Dim version As System.Version = asm.GetName().Version
            '    Dim lastUpdate As Date = System.IO.File.GetLastWriteTime(asm.Location)
            '    'Me.Text = String.Format("{0} {1} {2}", Me.Text, version.ToString(), lastUpdate.ToString("yyyy/MM/dd"))
            '    'Me.Text = String.Format("{0}   [{1}]", Me.Text, lastUpdate.ToString("yyMMddHHmm")) 'D-20090223
            '    Me.Text = String.Format("{0}   [{1}:{2}]", Me.Text, asm.GetName().Name, lastUpdate.ToString("yyMMddHHmm")) 'A-20090223
            'End If
            ''A-MINE ↑
            'D-20091126 ↑

            'If Me.Width > 1024 Then
            '    Me.Text &= String.Format(" 画面サイズが大きすぎます({0}×{1})", Me.Width, Me.Height)
            'ElseIf Me.Height > 738 Then
            '    Me.Text &= String.Format(" 画面サイズが大きすぎます({0}×{1})", Me.Width, Me.Height)
            'End If

            'Log.TraceFormat("フォーム OnLoad:{0} ", Me.GetType().FullName)
            'If Not Me.IsDisposed Then
            '    Me.Opacity = 1
            '    AddHandler Application.Idle, AddressOf IdleFunc
            'End If
        End Sub

        ''' <summary>
        ''' A-20090205
        ''' Hideされた場合にバージョン情報が複数表示されてしまうので
        ''' [+10桁+]はバージョンが既に表示されていると判断する
        ''' </summary>
        ''' <param name="str"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Private Function VersionExisted(ByVal str As String) As Boolean

            '"[9999999999]"の書式をﾊﾞｰｼﾞｮﾝ情報とする
            Dim fstIndex As Integer = str.LastIndexOf("["c)
            Dim lstIndex As Integer = str.LastIndexOf("]"c)
            If fstIndex < 0 Then
                '"["が存在しない場合
            Else
                'If fstIndex + 18 = lstIndex Then
                '    Return True
                'End If
                If fstIndex > 0 AndAlso fstIndex < lstIndex Then
                    Return True
                End If
            End If
            Return False

        End Function

        Protected Overrides Sub OnClosed(ByVal e As System.EventArgs)
            MyBase.OnClosed(e)
            'Log.TraceFormat("フォーム OnClosed:{0} ", Me.GetType().FullName)
        End Sub

        'Private Sub IdleFunc(ByVal sender As Object, ByVal e As EventArgs)

        '    ' Loadイベント内でCloseされた場合、Disposeされてしまうためプロパティーに対し
        '    ' アクセスすることができない(例外が発生するため）
        '    ' しかしメニューへの通知は必要なので以下のようにしている。
        '    If Not Me.IsDisposed Then
        '        '透明ウィンドウを不透明にする
        '        Me.Opacity = 1
        '        '画面表示時にフォーカスを持っているコントロールをPrevControlにセットする
        '        Me.PrevControl = Me.ActiveControl
        '    End If

        '    ' メニューへ通知する
        '    Dim rUtil As RemoteAccessUtil(Of RemoteMessage)
        '    If AppDomain.CurrentDomain.GetData(ConstValue.AppCommonConst.REMOTE_SERVER_KEY) IsNot Nothing Then
        '        rUtil = CType(AppDomain.CurrentDomain.GetData(ConstValue.AppCommonConst.REMOTE_SERVER_KEY), RemoteAccessUtil(Of RemoteMessage))
        '        Dim remoteObj As RemoteMessage = rUtil.GetRemoteObject()
        '        remoteObj.Func(Me.GetType().FullName)
        '    End If

        '    RemoveHandler Application.Idle, AddressOf IdleFunc
        'End Sub

        Private Sub SNForm_PreviewKeyDown(ByVal sender As Object, ByVal e As System.Windows.Forms.PreviewKeyDownEventArgs) Handles Me.PreviewKeyDown

        End Sub

    End Class

End Namespace
