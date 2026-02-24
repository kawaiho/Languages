'Imports System.Windows.Forms
'Imports System.Collections.Generic

Public Class FunctionKeyManager

    ''' <summary>
    ''' ファンクションボタンに対する処理を結びつけるクラス
    ''' 
    ''' テキスト(Edit,Number,Date)コントロール毎に、ファンクションボタンのTextと処理
    ''' を設定しておく。
    ''' 
    ''' フォーカスが遷移するタイミングで、ファンクションボタンのTextと処理の切り替えを
    ''' 行う。
    ''' 
    ''' 
    ''' </summary>
    ''' 
    ''' <example>
    ''' ★記述例
    ''' <code>
    ''' Public Sub Form_Load()
    '''      ' いったん設定をクリアする
    '''      FuncKeyManager.ClearFuncKeyHandler(コントロール.Name)
    ''' 
    '''      ' コントロール.Name がフォーカスを取得するタイミングで「F3」のボタンに「検索」を表示する
    '''      ' ボタンが押されたときにF3Handlerを呼び出す
    '''      FuncKeyManager.SetFuncKeyHandler(コントロール.Name, Keys.F3, "検索", AddressOf F3Handler)
    ''' 
    '''      ' コントロール.Name がフォーカスを取得しかつ、Is追加条件()がTrueを返した場合に
    '''      '「F5」のボタンに「クリア」を表示する。 ボタンが押されたときにF5Handlerを呼び出す
    '''      FuncKeyManager.SetFuncKeyHandler(コントロール.Name, Keys.F5, "クリア", AddressOf F5Handler, AddressOf Is追加条件)
    ''' 
    '''      ' コントロール.Name がフォーカスを取得するタイミングでステータスバーに"入力ガイド文字列"を表示する
    '''      FuncKeyManager.SetInputGuide(コントロール.Name, "入力ガイド文字列")
    ''' End Sub
    ''' </code>
    ''' 
    ''' </example>
    ''' 
    ''' <remarks>
    ''' 
    ''' </remarks>
    Public Class FunctionKeyManager
        Public Enum CheckOnFocusChangeEnum
            LeaveCurrentValAndMove      '今の値を残して移動
            ReturnPreviousValAndMove    '元の値に戻して移動
            MoveAfterCheck              'チェック後に移動
        End Enum

        Private _prnt As Form

        ''' <summary>
        ''' コンストラクタ
        ''' KingFormクラス内部で自動的に生成されるため呼び出す必要はありません。
        ''' </summary>
        ''' <param name="prnt">SNFormを継承したクラス</param>
        ''' <remarks></remarks>
        Public Sub New(ByVal prnt As Form)
            MyBase.New()
            _prnt = prnt

        End Sub
#Region "ButtonDataクラス(内部で使用)"


        ''' <summary>
        ''' ボタン名と処理を保持するクラス
        ''' </summary>
        ''' <remarks></remarks>
        Class ButtonData

            ''' <summary>
            ''' デフォルトコンストラクタ
            ''' </summary>
            ''' <remarks></remarks>
            Public Sub New()
            End Sub

            '''' <summary>
            '''' ボタン名と処理を受け取るコンストラクタ
            '''' </summary>
            '''' <param name="btnName">ボタン名</param>
            '''' <param name="btnHandler">ボタンに対応する処理</param>
            '''' <remarks></remarks>
            'Public Sub New(ByVal btnName As String, ByVal btnHandler As EventHandler)
            '    Name = btnName
            '    Handler = btnHandler
            '    Condition = AddressOf AlwaysReturnTrue
            'End Sub

            ''' <summary>
            ''' ボタン名と処理を受け取るコンストラクタ
            ''' </summary>
            ''' <param name="btnName">ボタン名</param>
            ''' <param name="btnHandler">ボタンに対応する処理</param>
            ''' <remarks></remarks>
            Public Sub New(ByVal btnName As String, ByVal btnHandler As EventHandler, ByVal focusCheck As CheckOnFocusChangeEnum)
                Name = btnName
                Handler = btnHandler
                Condition = AddressOf AlwaysReturnTrue
                Me.FocusCheck = focusCheck
            End Sub

            Private Function AlwaysReturnTrue() As Boolean
                Return True
            End Function

            ''' <summary>
            ''' ボタン名と処理と「追加条件」を受け取るコンストラクタ
            ''' </summary>
            ''' <param name="btnName"></param>
            ''' <param name="btnHandler"></param>
            ''' <param name="btnCondition"></param>
            ''' <remarks></remarks>
            Public Sub New(ByVal btnName As String, ByVal btnHandler As EventHandler, ByVal btnCondition As ExCondition, ByVal focusCheck As CheckOnFocusChangeEnum)
                Name = btnName
                Handler = btnHandler
                Condition = btnCondition
                Me.FocusCheck = focusCheck
            End Sub

            Private _handler As EventHandler
            Public Property Handler() As EventHandler
                Get
                    Return _handler
                End Get
                Set(ByVal value As EventHandler)
                    _handler = value
                End Set
            End Property


            Private _Name As String
            Public Property Name() As String
                Get
                    Return _Name
                End Get
                Set(ByVal value As String)
                    _Name = value
                End Set
            End Property


            Private _condition As ExCondition
            Public Property Condition() As ExCondition
                Get
                    Return _condition
                End Get
                Set(ByVal value As ExCondition)
                    _condition = value
                End Set
            End Property



            Private _focusCheck As CheckOnFocusChangeEnum
            Public Property FocusCheck() As CheckOnFocusChangeEnum
                Get
                    Return _focusCheck
                End Get
                Set(ByVal value As CheckOnFocusChangeEnum)
                    _focusCheck = value
                End Set
            End Property


        End Class
#End Region
        ' ファンクションキーと処理を結びつけるクラス
        Class FunctionMap
            Inherits Dictionary(Of Keys, ButtonData)
        End Class

        ''' <summary>
        ''' 管理するファンクションボタン保持用変数
        ''' </summary>
        ''' <remarks></remarks>
        Private _funcButtons As Dictionary(Of Keys, Button) = New Dictionary(Of Keys, Button)
        Private _funcLabels As Dictionary(Of Keys, Label) = New Dictionary(Of Keys, Label)

        ' コントロール名をキーにして、ボタンと処理のコレクションを返す
        Private _ctrlFunctionMap As New SortedDictionary(Of String, FunctionMap)

        ''' <summary>
        ''' コントロール名をキーに、ファンクションとその処理を結びつけるクラスを返す
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Property CtrlFunctionMap() As SortedDictionary(Of String, FunctionMap)
            Get
                Return _ctrlFunctionMap
            End Get
            Set(ByVal value As SortedDictionary(Of String, FunctionMap))
                _ctrlFunctionMap = value
            End Set
        End Property

        Private _EscHandler As EventHandler = AddressOf DefaultCloseFunction
        ''' <summary>
        ''' 終了確認を行うESC用イベントハンドラ
        ''' </summary>
        Public ReadOnly Property EscHandler() As EventHandler
            Get
                Return _EscHandler
            End Get
        End Property


        Private _EscNonConfirmHandler As EventHandler = AddressOf NonConfirmCloseFunction
        ''' <summary>
        ''' 終了確認を行わないESC用イベントハンドラ
        ''' </summary>
        Public ReadOnly Property EscNonConfirmHandler() As EventHandler
            Get
                Return _EscNonConfirmHandler
            End Get
        End Property

        ''' <summary>
        ''' A-20081020
        ''' Escボタン
        ''' </summary>
        ''' <remarks></remarks>
        Private _escButton As Button
        Public ReadOnly Property EscButton() As Button
            Get
                Return _escButton
            End Get
        End Property

        ''' <summary>
        ''' A-20081018
        ''' </summary>
        ''' <param name="btn"></param>
        ''' <remarks></remarks>
        Public Sub SetEscButton(ByVal btn As Button)
            Me._escButton = btn
        End Sub

        ''' <summary>
        ''' A-Ueda-20091001
        ''' Escラベル
        ''' </summary>
        ''' <remarks></remarks>
        Private _escLabel As Label
        Public ReadOnly Property EscLabel() As Label
            Get
                Return _escLabel
            End Get
        End Property

        ''' <summary>
        ''' A-Ueda-20091001
        ''' </summary>
        ''' <param name="lbl"></param>
        ''' <remarks></remarks>
        Public Sub SetEscLabel(ByVal lbl As Label)
            Me._escLabel = lbl
        End Sub

        ''' <summary>
        ''' 管理するボタンを追加する。
        ''' </summary>
        ''' <param name="funcKey">ファンクションキー</param>
        ''' <param name="btn">ボタンコントロール</param>
        ''' <remarks></remarks>
        Public Sub AddFuncButton(ByVal funcKey As Keys, ByVal btn As Button, ByVal lbl As Label)
            _funcButtons(funcKey) = btn
            _funcLabels(funcKey) = lbl

            ' ファンクションボタンとして利用するために必要なフラグ

            'todo 
            'btn.IsFunctionButton = True


        End Sub

        ''' <summary>
        ''' 利用しないボタンを画面から消す
        ''' </summary>
        ''' <param name="funcKey"></param>
        ''' <remarks></remarks>
        Public Sub HideButton(ByVal funcKey As Keys)
            _funcButtons(funcKey).Visible = False
            _funcLabels(funcKey).Visible = False
        End Sub

        ''' <summary>
        ''' ボタンを再表示する
        ''' </summary>
        ''' <param name="funcKey"></param>
        ''' <remarks></remarks>
        Public Sub ShowButton(ByVal funcKey As Keys)
            _funcButtons(funcKey).Visible = True
            _funcLabels(funcKey).Visible = True
        End Sub


        ''' <summary>
        ''' ファンクションボタンの幅を変更する
        ''' ファンクションキーで変更するボタンを指定する。
        ''' </summary>
        ''' <param name="funcKey">ファンクションキー</param>
        ''' <param name="width">ボタンの幅</param>
        ''' <param name="leftMargin">ボタンの左側の隙間の幅</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function ChangeButtonSize(ByVal funcKey As Keys, ByVal width As Integer, ByVal leftMargin As Integer) As Boolean

            Dim btnSize As New System.Drawing.Size(width, 20)

            ' レイアウト変更停止
            _prnt.SuspendLayout()

            ' 変更前のボタンの間の隙間を取得する
            Dim btnMargin As New Dictionary(Of Keys, Integer)
            Dim prevBtnRigth As Integer = 0
            For Each ite As KeyValuePair(Of Keys, Button) In _funcButtons
                If ite.Value.Visible Then
                    btnMargin(ite.Key) = ite.Value.Location.X - prevBtnRigth
                    prevBtnRigth += btnMargin(ite.Key) + ite.Value.Size.Width
                End If
            Next

            ' ボタンを並び替えなおす
            Dim prevPoint As Integer = 0
            Dim firstButton As Boolean = True
            For Each ite As KeyValuePair(Of Keys, Button) In _funcButtons
                If ite.Value.Visible Then
                    If ite.Key = funcKey Then
                        Dim size As System.Drawing.Size
                        size.Width = width
                        size.Height = ite.Value.Size.Height
                        ite.Value.Size = size
                        If prevPoint = 0 Then
                            btnMargin(ite.Key) = leftMargin + 86 'ESC分
                            firstButton = False
                        Else
                            btnMargin(ite.Key) = leftMargin
                        End If

                    End If

                    ' ボタンの位置をセット
                    Dim location As System.Drawing.Point
                    location.Y = ite.Value.Location.Y
                    location.X = prevPoint + btnMargin(ite.Key)
                    ite.Value.Location = location
                    prevPoint = ite.Value.Location.X + ite.Value.Size.Width

                    ' ラベルの位置をセット
                    Dim lbl As Label = _funcLabels(ite.Key)
                    location.Y = lbl.Location.Y
                    lbl.Location = location
                End If
            Next

            ' レイアウト変更再開
            _prnt.ResumeLayout(False)
        End Function



        ''' <summary>
        ''' キーコードから、処理を探し実行する
        ''' </summary>
        ''' <param name="fkey">キーコード</param>
        ''' <param name="sender"></param>
        ''' <param name="e"></param>
        ''' <returns>処理が実行された場合：True
        ''' 何も処理が実行されなかった場合：False</returns>
        ''' <remarks></remarks>
        Public Function ProcessFunctionKey(ByVal fkey As Keys, ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyEventArgs) As Boolean
            '' ボタンが追加されているANDエスケープキーの場合は終了する
            'If _funcButtons.Count > 0 And fkey = Keys.Escape Then
            '    'A-20081018 ↓
            '    If fkey = Keys.Escape Then
            '        If Not _escButton Is Nothing Then
            '            _escButton.Focus()
            '        End If
            '    End If
            '    'A-20081018 ↑
            '    _EscHandler(sender, e)
            '    Return True
            'End If

            ' 現在割り当てられているファンクション処理から該当キーを探し、処理を呼び出す
            If _currentFunctionMap.ContainsKey(fkey) Then
                Dim handler As EventHandler = _currentFunctionMap(fkey)
                ' 該当ボタンへフォーカスを一旦移動させる(クリックした場合と動作をあわせるため）
                If fkey = Keys.Escape Then
                    Dim targetTypeName As String = ""
                    If handler.Target IsNot Nothing Then
                        targetTypeName = handler.Target.GetType.Name
                    End If
                    'todo
                    'Log.TraceFormat("ファンクション:{0} 処理名{1}.{2} {3}", fkey.ToString, targetTypeName, handler.Method.Name, "開始")
                    ' フォーカス移動に成功した場合は、処理を実行する
                    _currentFunctionMap(fkey)(sender, e)
                    'todo
                    'Log.TraceFormat("ファンクション:{0} 処理名{1}.{2} {3}", fkey.ToString, targetTypeName, handler.Method.Name, "終了")
                ElseIf _funcButtons(fkey).Focus() Then
                    Dim targetTypeName As String = ""
                    If handler.Target IsNot Nothing Then
                        targetTypeName = handler.Target.GetType.Name
                    End If
                    'todo
                    'Log.TraceFormat("ファンクション:{0} 処理名{1}.{2} {3}", fkey.ToString, targetTypeName, handler.Method.Name, "開始")
                    ' フォーカス移動に成功した場合は、処理を実行する
                    _currentFunctionMap(fkey)(sender, e)
                    'todo
                    'Log.TraceFormat("ファンクション:{0} 処理名{1}.{2} {3}", fkey.ToString, targetTypeName, handler.Method.Name, "終了")
                End If
                Return True
            Else
                Return False
            End If
        End Function


        Private Sub NullFunction(ByVal sender As Object, ByVal e As EventArgs)
            ' なにもしないメソッド　
        End Sub

        ' デフォルト終了メソッド
        Private Sub DefaultCloseFunction(ByVal sender As Object, ByVal e As EventArgs)
            'todo
            'If _prnt.ShowMessage("G001", String.Empty) = Windows.Forms.DialogResult.Yes Then
            '    _prnt.Close()
            'Else
            '    If Not _prnt.PrevControlInFunctionKey Is Nothing Then
            '        _prnt.PrevControlInFunctionKey.Focus()
            '    End If
            'End If
        End Sub

        ' 終了メソッド(終了確認無し)
        Private Sub NonConfirmCloseFunction(ByVal sender As Object, ByVal e As EventArgs)
            _prnt.Close()
        End Sub

        'Private Sub DefaultClearFunction(ByVal sender As Object, ByVal e As EventArgs)
        '    FormUtil.ClearTextBox(_prnt)
        'End Sub


        ''' <summary>
        ''' コントロールにセットされているファンクションボタンの設定をクリアする
        ''' </summary>
        ''' <param name="ctrlName">コントロール名</param>
        ''' <remarks></remarks>
        Public Sub ClearFuncKeyHandler(ByVal ctrlName As String)
            ' ctrl.Nameをキーに紐づいてる処理をクリアする
            CtrlFunctionMap.Remove(ctrlName)
        End Sub

        ''' <summary>
        ''' A-MINE
        ''' コントロールにセットされているファンクションボタンの設定をクリアする
        ''' </summary>
        ''' <param name="ctrlNames">コントロール名</param>
        ''' <remarks></remarks>
        Public Sub ClearFuncKeyHandler(ByVal ctrlNames() As String)
            ' ctrl.Nameをキーに紐づいてる処理をクリアする
            For Each ctrlName As String In ctrlNames
                CtrlFunctionMap.Remove(ctrlName)
            Next
        End Sub

        Public Delegate Function ExCondition() As Boolean
        ''' <summary>
        ''' コントロール名ごとに、ファンクションキーの設定を行う
        ''' 
        ''' </summary>
        ''' <param name="ctrlName">コントロール名</param>
        ''' <param name="funcKey">ファンクションキー</param>
        ''' <param name="btnName">ファンクションボタンに表示する文字列</param>
        ''' <param name="handler">ファンクションボタンの処理</param>
        ''' <param name="condition">追加条件(Trueを返すとボタン機能を有効にする)</param>
        ''' <remarks>
        ''' エルタブレに関しては、セルごとにファンクションボタンの切り替えを行いたいので
        ''' 「コントロール名,セルキー」というコントロール名をセットしてセル毎に
        ''' 処理の切り替えを行えるようにする。
        ''' セルキーがない場合は、コントロール名のみで設定を探す。
        ''' </remarks>
        Public Sub SetFuncKeyHandler(ByVal ctrlName As String, ByVal funcKey As Keys, ByVal btnName As String, _
            ByVal handler As EventHandler, ByVal condition As ExCondition, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)

            If Not CtrlFunctionMap.ContainsKey(ctrlName) Then
                CtrlFunctionMap.Add(ctrlName, New FunctionMap())
            End If
            Dim fMap As FunctionMap = CtrlFunctionMap(ctrlName)
            fMap(funcKey) = New FunctionKeyManager.ButtonData(btnName, handler, condition, focusCheck)
        End Sub




        ''' <summary>
        ''' コントロール名ごとに、ファンクションキーの設定を行う
        ''' </summary>
        ''' <param name="ctrlName">コントロール名</param>
        ''' <param name="funcKey">ファンクションキー</param>
        ''' <param name="btnName">ファンクションボタンに表示する文字列</param>
        ''' <param name="handler">ファンクションボタンの処理</param>
        ''' <remarks>
        ''' エルタブレに関しては、セルごとにファンクションボタンの切り替えを行いたいので
        ''' 「コントロール名,セルキー」というコントロール名をセットしてセル毎に
        ''' 処理の切り替えを行えるようにする。
        ''' セルキーがない場合は、コントロール名のみで設定を探す。
        ''' </remarks>
        Public Sub SetFuncKeyHandler(ByVal ctrlName As String, ByVal funcKey As Keys, _
            ByVal btnName As String, ByVal handler As EventHandler, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)
            If Not CtrlFunctionMap.ContainsKey(ctrlName) Then
                CtrlFunctionMap.Add(ctrlName, New FunctionMap())
            End If
            Dim fMap As FunctionMap = CtrlFunctionMap(ctrlName)
            fMap(funcKey) = New FunctionKeyManager.ButtonData(btnName, handler, focusCheck)
        End Sub



        ''' <summary>
        ''' コントロール名ごとに、ファンクションキーの設定を行う
        ''' </summary>
        ''' <param name="ctrlNames">コントロール名(複数セット可能)</param>
        ''' <param name="funcKey">ファンクションキー</param>
        ''' <param name="btnName">ファンクションボタンに表示する文字列</param>
        ''' <param name="handler">ファンクションボタンの処理</param>
        ''' <remarks></remarks>
        Public Sub SetFuncKeyHandler(ByVal ctrlNames As String(), ByVal funcKey As Keys, ByVal btnName As String, ByVal handler As EventHandler, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)
            For Each ctrlName As String In ctrlNames
                If Not CtrlFunctionMap.ContainsKey(ctrlName) Then
                    CtrlFunctionMap.Add(ctrlName, New FunctionMap())
                End If
                Dim fMap As FunctionMap = CtrlFunctionMap(ctrlName)
                fMap(funcKey) = New FunctionKeyManager.ButtonData(btnName, handler, focusCheck)
            Next

        End Sub

        ''' <summary>
        ''' 終了処理を設定する（デフォルト処理）
        ''' </summary>
        ''' <remarks></remarks>
        Public Sub SetEscKeyHandler(ByVal btn As Button)
            'RemoveHandler btn.Click, _EscHandler
            'AddHandler btn.Click, _EscHandler
            _EscHandler = AddressOf DefaultCloseFunction
        End Sub

        ''' <summary>
        ''' 終了処理を変更する（デフォルトからの変更）
        ''' </summary>
        ''' <param name="handler"></param>
        ''' <remarks></remarks>
        Public Sub SetEscKeyHandler(ByVal btn As Button, ByVal handler As EventHandler)
            'RemoveHandler btn.Click, _EscHandler
            _EscHandler = handler
            'AddHandler btn.Click, _EscHandler
        End Sub

        Private _CtrlGuideMap As New System.Collections.Specialized.StringDictionary

        ''' <summary>
        ''' ctrlNameがフォーカスを受け取ったタイミングで、ステータスバーに
        ''' guideMessageを表示するように初期設定を行う
        ''' </summary>
        ''' <param name="ctrlName">コントロール名</param>
        ''' <param name="guideMessage">入力ガイド文字列</param>
        ''' <remarks></remarks>
        Public Sub SetInputGuide(ByVal ctrlName As String, ByVal guideMessage As String)
            _CtrlGuideMap(ctrlName) = guideMessage
        End Sub


        ''' <summary>
        ''' 一時的にファンクションキーの設定を変更します
        ''' フォーカスが移動したタイミングで設定はクリアされます
        ''' 初期設定を一時的に変更したい場合に利用してください
        ''' </summary>
        ''' <param name="funcKey">ファンクションキー</param>
        ''' <param name="btnName">ファンクションボタンに表示する文字列</param>
        ''' <param name="handler">ファンクションボタンの処理</param>
        ''' <remarks></remarks>
        Public Sub SetFuncKeyHandler(ByVal funcKey As Keys, ByVal btnName As String, ByVal handler As EventHandler)
            Dim btn As Button = _funcButtons(funcKey)
            Dim lbl As Label = _funcLabels(funcKey)     'A-Ueda-20091001
            'btn.Text = ""  'D-Ueda-20091001
            lbl.Text = ""   'A-Ueda-20091001
            If _currentFunctionMap.ContainsKey(funcKey) Then
                RemoveHandler btn.Click, _currentFunctionMap(funcKey)
            End If
            _currentFunctionMap.Remove(funcKey)

            AddHandler btn.Click, handler
            'btn.Text = btnName 'D-Ueda-20091001
            lbl.Text = btnName  'A-Ueda-20091001
            _currentFunctionMap(funcKey) = handler
            btn.Enabled = True

            'A-Ueda-20091022 ↓----------------------------------
            lbl.Visible = True
            btn.Visible = True
            'Dim bolFstFlg As Boolean = False
            'Dim intleft As Integer = 0
            'For Each btn2 As KeyValuePair(Of Keys, Button) In _funcButtons
            '    '表示されているﾎﾞﾀﾝを詰める
            '    If bolFstFlg = False Then
            '        intleft = Me._escLabel.Left + Me._escLabel.Width + 8
            '        bolFstFlg = True
            '    End If
            '    If Convert.ToBoolean(btn2.Value.Visible) = True Then
            '        _funcButtons(btn2.Key).Left = intleft
            '        _funcLabels(btn2.Key).Left = intleft + 30
            '        intleft = _funcLabels(btn2.Key).Left + _funcLabels(btn2.Key).Width + 8
            '    End If
            'Next
            'A-Ueda-20091022 ↑----------------------------------

        End Sub

        ''' <summary>
        ''' 現在画面のファンクションボタンにセットされているTextと処理を
        ''' 保持する（クリアするために必要）
        ''' </summary>
        ''' <remarks></remarks>
        Private _currentFunctionMap As New Dictionary(Of Keys, EventHandler)


        ''' <summary>
        ''' コントロール名に応じてファンクションボタンのTextと処理を書き換える
        ''' </summary>
        ''' <param name="ctrlName">コントロール名</param>
        ''' <remarks>
        ''' RemoveHandlerは取り外す処理(delegate)が必要である。もし、プログラマが
        ''' 直接ボタンのclickイベントに登録すると処理が外せなくなってしまう。
        ''' それを防ぐため、ファンクションボタンはPrivateアクセスにして
        ''' 直接触れないようにしている。
        ''' （ファンクションボタンに関する設定変更は必ずFunctionKeyManagerクラスを
        ''' 　経由するようにしている）
        ''' </remarks>
        Public Sub ChangeState(ByVal ctrlName As String)

            ' 現在セットされているTextと処理をクリアする
            For Each ite As KeyValuePair(Of Keys, Button) In _funcButtons
                'ite.Value.Text = ""            'D-Ueda-20091001
                '_funcLabels(ite.Key).Text = ""  'A-Ueda-20091001  'D-FSystem-20101125
                If _currentFunctionMap.ContainsKey(ite.Key) Then
                    RemoveHandler ite.Value.Click, _currentFunctionMap(ite.Key)
                End If
            Next


            ' 現在の設定をクリア
            _currentFunctionMap.Clear()

            ''表示するボタンを全てEnable＝Falseに変更する。
            ''処理を割り振ったボタンのみ有効化する
            For Each btn As KeyValuePair(Of Keys, Button) In _funcButtons
                ' 先に全Falseすると、クリックされたボタンがフォーカスを持てない→次に有効なコントロールへ
                ' フォーカスが移動してしまう。そのため、一旦Tagにセットしてから
                ' 最後に一括してEnabledの制御を行う
                btn.Value.Tag = False
            Next

            'A-20110530↓ 
            ' F6<->F7 の設定を入れ替える(F6:前 F7:次)
            ' 最初から正しい設定になっている場合は、入れ替えを行わない
            If CtrlFunctionMap.ContainsKey(ctrlName) Then
                Dim fMap As FunctionMap = CtrlFunctionMap(ctrlName)
                If Not fMap Is Nothing Then
                    If fMap.ContainsKey(Keys.F6) AndAlso fMap.ContainsKey(Keys.F7) Then
                        If (fMap(Keys.F6).Name = "次データ" AndAlso fMap(Keys.F7).Name = "前データ") OrElse _
                            (fMap(Keys.F6).Name = "次一覧" AndAlso fMap(Keys.F7).Name = "前一覧") OrElse _
                            (fMap(Keys.F6).Name = "次へ" AndAlso fMap(Keys.F7).Name = "前へ") OrElse _
                            (fMap(Keys.F6).Name = "次ﾍﾟｰｼﾞ" AndAlso fMap(Keys.F7).Name = "前ﾍﾟｰｼﾞ") OrElse _
                            (fMap(Keys.F6).Name = "次SEQ№" AndAlso fMap(Keys.F7).Name = "前SEQ№") OrElse _
                            (fMap(Keys.F6).Name = "次伝票" AndAlso fMap(Keys.F7).Name = "前伝票") OrElse _
                            (fMap(Keys.F6).Name = "次履歴" AndAlso fMap(Keys.F7).Name = "前履歴") Then
                            ' 処理の入れ替え
                            Dim tmp As ButtonData = fMap(Keys.F6)
                            fMap(Keys.F6) = fMap(Keys.F7)
                            fMap(Keys.F7) = tmp
                        End If
                    End If
                End If
            End If
            'A-20110530↑

            ' コントロール名に基づき、ファンクションボタンのTextと処理を再セットする
            If CtrlFunctionMap.ContainsKey(ctrlName) Then
                Dim fMap As FunctionMap = CtrlFunctionMap(ctrlName)
                If Not fMap Is Nothing Then
                    For Each btnData As KeyValuePair(Of Keys, ButtonData) In fMap
                        ' 追加条件のチェック
                        If btnData.Value.Condition()() Then

                            If _funcButtons.ContainsKey(btnData.Key) Then
                                '処理を割り振ったボタンのみ有効化する
                                '_funcButtons(btnData.Key).Enabled = True

                                _funcButtons(btnData.Key).Tag = True
                                '_funcButtons(btnData.Key).Text = btnData.Value.Name    'D-Ueda-20091001
                                _funcLabels(btnData.Key).Text = btnData.Value.Name      'A-Ueda-20091001
                                AddHandler _funcButtons(btnData.Key).Click, btnData.Value.Handler
                                _currentFunctionMap(btnData.Key) = btnData.Value.Handler

                            End If
                        End If
                    Next
                End If
            End If

            'Dim bolFstFlg As Boolean = False    'A-Ueda-20091001
            'Dim intleft As Integer = 0          'A-Ueda-20091001
            For Each btn As KeyValuePair(Of Keys, Button) In _funcButtons
                If Convert.ToBoolean(btn.Value.Tag) = True Then
                    ShowButton(btn.Key)
                Else
                    HideButton(btn.Key)
                End If
            Next
            'For Each btn As KeyValuePair(Of Keys, Button) In _funcButtons
            '    'btn.Value.Enabled = Convert.ToBoolean(btn.Value.Tag) 'D-Ueda-20091001
            '    'A-Ueda-20091001 ↓----------------------------------
            '    '使用しないﾌｧﾝｸｼｮﾝﾎﾞﾀﾝを隠して表示されているﾎﾞﾀﾝを詰める
            '    If bolFstFlg = False Then
            '        intleft = Me._escLabel.Left + Me._escLabel.Width + 8
            '        bolFstFlg = True
            '    End If
            '    If Convert.ToBoolean(btn.Value.Tag) = True Then
            '        ShowButton(btn.Key)
            '        _funcButtons(btn.Key).Left = intleft
            '        _funcLabels(btn.Key).Left = intleft + 30
            '        intleft = _funcLabels(btn.Key).Left + _funcLabels(btn.Key).Width + 8
            '    Else
            '        HideButton(btn.Key)
            '    End If
            '    'A-Ueda-20091001 ↑----------------------------------
            'Next

            If _OutputMsg = False Then
                ' 入力ガイドのクリア
                'todo
                '_prnt.SetStatusBar("")

                '入力ガイドの再設定
                If _CtrlGuideMap.ContainsKey(ctrlName) Then
                    ' オーバーライドされていない場合は何も行わない
                    ' ステータスバーに表示する必要がある場合はオーバーライドすること
                    'todo
                    '_prnt.SetStatusBar(_CtrlGuideMap(ctrlName))
                End If
            End If
            _OutputMsg = False

        End Sub

        ''' <summary>
        ''' 峰澤鋼機用
        ''' </summary>
        ''' <remarks></remarks>
        Private _OutputMsg As Boolean = False
        Public Property OutputMsg() As Boolean
            Get
                Return _OutputMsg
            End Get
            Set(ByVal value As Boolean)
                _OutputMsg = value
            End Set
        End Property

    End Class

End Class
