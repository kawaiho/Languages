Public Class FunctionKeySetting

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



    'Public Sub SetFuncKeyHandler(ByVal ctrlName As String, ByVal funcKey As Keys, _
    'ByVal btnName As String, ByVal handler As EventHandler)

    '    If Not CtrlFunctionMap.ContainsKey(ctrlName) Then
    '        CtrlFunctionMap.Add(ctrlName, New FunctionMap())
    '    End If
    '    Dim fMap As FunctionMap = CtrlFunctionMap(ctrlName)
    '    fMap(funcKey) = New FunctionKeyManager.ButtonData(btnName, handler, condition, focusCheck)

    'End Sub

    'Public Sub SetFuncKeyHandler(ByVal ctrlName As String, ByVal funcKey As Keys, _
    'ByVal btnName As String, ByVal handler As EventHandler, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)

    'End Sub

    'Public Sub SetFuncKeyHandler(ByVal ctrlNames As String(), ByVal funcKey As Keys, _
    'ByVal btnName As String, ByVal handler As EventHandler, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)

    '    Public Sub SetFuncKeyHandler(ByVal ctrlName As String, ByVal funcKey As Keys, _
    '    ByVal btnName As String, ByVal handler As EventHandler, ByVal condition As ExCondition, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)

    '    End Sub

    '    Public Sub SetFuncKeyHandler(ByVal ctrlName As String, ByVal funcKey As Keys, _
    '    ByVal btnName As String, ByVal handler As EventHandler, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)

    '    End Sub

    '    Public Sub SetFuncKeyHandler(ByVal ctrlNames As String(), ByVal funcKey As Keys, _
    '    ByVal btnName As String, ByVal handler As EventHandler, Optional ByVal focusCheck As CheckOnFocusChangeEnum = CheckOnFocusChangeEnum.ReturnPreviousValAndMove)

    'End Sub



    Private _EscHandler As EventHandler = AddressOf DefaultCloseFunction
    ''' <summary>
    ''' 終了確認を行うESC用イベントハンドラ
    ''' </summary>
    Public ReadOnly Property EscHandler() As EventHandler
        Get
            Return _EscHandler
        End Get
    End Property

    ' デフォルト終了メソッド
    Private Sub DefaultCloseFunction(ByVal sender As Object, ByVal e As EventArgs)
        'todo
        If Windows.Forms.MessageBox.Show("G001", String.Empty) = Windows.Forms.DialogResult.Yes Then
            _prnt.Close()
        Else
            _prnt.SelectNextControl(_prnt.ActiveControl, False, True, True, True)
        End If
    End Sub

End Class
