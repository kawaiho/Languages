Imports System.Windows.Forms
Imports System.Text

''' <summary>
''' 日付入力用テキストボックス(カスタムコントロール)
''' </summary>
''' <remarks>
''' ・数字のみ入力可能
''' ・年の入力は西暦
''' ・MaxLengthプロパティは使用する方で8にセットする
''' 
''' ・変換方法は以下
''' 　①1～2桁入力時  ⇒ 日とみなし、当年当月が付加される
''' 　②3～4桁入力時  ⇒ 月日とみなし、当年が付加される
''' 　③5～7桁入力時  ⇒ 年(2000年代)月日とみなす。年は2XXX年となる。
''' 　④8桁入力時     ⇒ 変換無し
''' 　⑤9桁以上入力時 ⇒ 変換不可の為、空文字にする
''' ・有効でない日付が入力された場合、isErrプロパティがtrueがセットされ、
''' 　エラーメッセージはErrMsgプロパティにセットされる。変換不可の為、空文字にする
''' 
''' ・変換例  ：今日が「20010101」の場合
'''     ①"01"     ⇒ "20010101"
'''     ②"0201"   ⇒ "20010201"
'''     ③"050301" ⇒ "20050301"
''' </remarks>

Public Class DateTextBox

#Region "コンストラクタ"

    Public Sub New()
        MyBase.New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。

        Me.MaxLength = 8

    End Sub

#End Region

#Region "変数"

    Private PermitChars As Char() = New Char() {"0"c, "1"c, "2"c, "3"c, "4"c, "5"c, "6"c, "7"c, "8"c, "9"c}

#End Region

#Region "プロパティ　設定"

    Private _supportsInput As Boolean = True
    ''' <summary>
    ''' 入力支援を利用するかどうか。
    ''' 規定値はTrue。
    ''' </summary>
    ''' <value></value>
    ''' <returns></returns>
    ''' <remarks></remarks>
    Property SupportsInput() As Boolean
        Get
            Return _supportsInput
        End Get
        Set(ByVal value As Boolean)
            _supportsInput = value
        End Set
    End Property

    Private _isNecessaryInput As Boolean = False
    ''' <summary>
    ''' 必須入力かどうか。
    ''' 規定値はFalse。
    ''' </summary>
    ''' <value></value>
    ''' <returns></returns>
    ''' <remarks></remarks>
    Property IsNecessaryInput() As Boolean
        Get
            Return _isNecessaryInput
        End Get
        Set(ByVal value As Boolean)
            _isNecessaryInput = value
        End Set
    End Property


    Enum エラー対処
        エラーメッセージを表示してフォーカスセット
        クリアするのみ
    End Enum
    Private _kbErrorRun As エラー対処 = エラー対処.クリアするのみ
    ''' <summary>
    ''' 入力エラー発生時の対処。
    ''' 規定はクリアするのみ。
    ''' </summary>
    ''' <value></value>
    ''' <returns></returns>
    ''' <remarks></remarks>
    Property KbErrorRun() As エラー対処
        Get
            Return _kbErrorRun
        End Get
        Set(ByVal value As エラー対処)
            _kbErrorRun = value
        End Set
    End Property

#End Region

#Region "プロパティ　ReadOnly"

    'メッセージ
    Private _errorMessage As String = String.Empty

    Public ReadOnly Property ErrorMessage() As String
        Get
            Return _errorMessage
        End Get
    End Property

    'DateTime型の日付
    Private _DateValue As Date = Nothing

    Public ReadOnly Property GetDateValue() As Date
        Get
            ClearValue()
            SetValue()
            Return _DateValue
        End Get
    End Property

    '数値で構成された文字列型の日付（例、"20091015"）
    Private _NumberOnlyValue As String = String.Empty

    Public ReadOnly Property GetNumberOnlyValue() As String
        Get
            ClearValue()
            SetValue()
            Return _NumberOnlyValue
        End Get
    End Property

#End Region

#Region "イベント"

    Private Sub DateTextBox_Enter(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Me.Enter

        Me.Text = Me.Text.Replace("/", "")
        Me.Text = Me.Text.Replace("-", "")

    End Sub

    Private Sub DateTextBox_Leave(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Me.Leave

        '初期化
        ClearValue()

        Me.Text = Me.Text.Replace("/", "")
        Me.Text = Me.Text.Replace("-", "")
        Dim text As String = Me.Text

        '未入力
        If text.Equals("") Then
            If _isNecessaryInput Then
                '必須
                RunForError("必須入力です。")
                Exit Sub
            Else
                '任意
                Exit Sub
            End If

        End If

        '全て数字かどうか
        If Not IsNumeric(text) Then
            '数字以外は通常ありえない
            RunForError("数字以外の文字があります。")
            Exit Sub
        End If

        Dim strNew As New StringBuilder(String.Empty)
        Dim dtNew As Date

        If _supportsInput Then
            '入力支援ありなら
            Select Case text.Length
                Case 1
                    strNew.Append(Today.ToString("yyyy/MM/"))
                    strNew.Append("0")
                    strNew.Append(text)
                Case 2
                    strNew.Append(Today.ToString("yyyy/MM/"))
                    strNew.Append(text)
                Case 3
                    strNew.Append(Today.ToString("yyyy/"))
                    strNew.Append("0")
                    strNew.Append(text.Substring(0, 1))
                    strNew.Append("/")
                    strNew.Append(text.Substring(1, 2))
                Case 4
                    strNew.Append(Today.ToString("yyyy/"))
                    strNew.Append(text.Substring(0, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(2, 2))
                Case 5
                    strNew.Append(Today.ToString("yyyy").Substring(0, 3))
                    strNew.Append(text.Substring(0, 1))
                    strNew.Append("/")
                    strNew.Append(text.Substring(1, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(3, 2))
                Case 6
                    strNew.Append(Today.ToString("yyyy").Substring(0, 2))
                    strNew.Append(text.Substring(0, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(2, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(4, 2))
                Case 7
                    strNew.Append(Today.ToString("yyyy").Substring(0, 1))
                    strNew.Append(text.Substring(0, 3))
                    strNew.Append("/")
                    strNew.Append(text.Substring(3, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(5, 2))
                Case 8
                    strNew.Append(text.Substring(0, 4))
                    strNew.Append("/")
                    strNew.Append(text.Substring(4, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(6, 2))
                Case Else
                    'MaxLength = 8 の為、通常ありえない
                    '0桁は通らない
                    RunForError("桁数が不正です。")
                    Exit Sub

            End Select

        Else
            '入力支援なしなら
            Select Case text.Length
                Case 6
                    strNew.Append(Today.ToString("yyyy").Substring(0, 2))
                    strNew.Append(text.Substring(0, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(2, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(4, 2))
                Case 8
                    strNew.Append(text.Substring(0, 4))
                    strNew.Append("/")
                    strNew.Append(text.Substring(4, 2))
                    strNew.Append("/")
                    strNew.Append(text.Substring(6, 2))
                Case Else
                    RunForError("8桁 または 6桁 の日付を入力して下さい。")
                    Exit Sub
            End Select

        End If

        '日付として有効かどうか
        If Date.TryParse(strNew.ToString(), dtNew) Then
            Me.Text = dtNew.ToString("yyyy/MM/dd")
            _DateValue = dtNew
            _NumberOnlyValue = dtNew.ToString("yyyyMMdd")
        Else
            RunForError("有効な日付ではありません。")
            Exit Sub
        End If

    End Sub

#End Region

    '初期化
    Private Sub ClearValue()

        _errorMessage = ""
        _DateValue = Nothing
        _NumberOnlyValue = ""

    End Sub

    '有効な日付のセット
    Private Sub SetValue()

        Dim text As String = Me.Text
        Dim dtNew As Date

        If text.Equals("") Then
            _errorMessage = "入力されていません。"
        End If

        '日付として有効かどうか
        If Date.TryParse(text, dtNew) Then
            Me.Text = dtNew.ToString("yyyy/MM/dd")
            _DateValue = dtNew
            _NumberOnlyValue = dtNew.ToString("yyyyMMdd")
        Else
            _errorMessage = "有効な日付ではありません。"
        End If

    End Sub

    'エラー処理
    Private Sub RunForError(ByVal msg As String)

        _errorMessage = msg

        Select Case _kbErrorRun
            Case エラー対処.エラーメッセージを表示してフォーカスセット
                MessageBox.Show(msg)
                Me.Focus()
                Me.SelectAll()
            Case エラー対処.クリアするのみ
                Me.Text = ""
        End Select

    End Sub


#Region "　WndProc メソッド (Overrides)　"

    Protected Overrides Sub WndProc(ByRef m As System.Windows.Forms.Message)
        Const WM_CHAR As Integer = &H102
        Const WM_PASTE As Integer = &H302

        Select Case m.Msg
            Case WM_CHAR
                Dim eKeyPress As New KeyPressEventArgs(Microsoft.VisualBasic.ChrW(m.WParam.ToInt32()))
                Me.OnChar(eKeyPress)

                If eKeyPress.Handled Then
                    Return
                End If
            Case WM_PASTE
                If (Not Me.PermitChars Is Nothing) AndAlso (Me.PermitChars.Length > 0) Then
                    Me.OnPaste(New System.EventArgs())
                    Return
                End If
        End Select

        MyBase.WndProc(m)
    End Sub

#End Region

#Region "　OnChar メソッド (Overridable)　"

    ' 文字列がクライアント領域に送信された時に呼び出されるメソッド
    Protected Overridable Sub OnChar(ByVal e As KeyPressEventArgs)
        If Char.IsControl(e.KeyChar) Then
            Return
        End If

        If Not HasPermitChars(e.KeyChar, Me.PermitChars) Then
            e.Handled = True
        End If
    End Sub

#End Region

#Region "　OnPaste メソッド (Overridable)　"

    ' [貼り付け] した時に呼び出されるメソッド
    Protected Overridable Sub OnPaste(ByVal e As System.EventArgs)
        Dim stString As String = Clipboard.GetDataObject().GetData(System.Windows.Forms.DataFormats.Text).ToString()

        If stString IsNot Nothing Then
            Me.SelectedText = GetPermitedString(stString, Me.PermitChars)
        End If
    End Sub

#End Region

#Region "　[S] HasPermitChars メソッド　"

    ' 許可された文字かどうかを示す値を返す
    Private Shared Function HasPermitChars(ByVal chTarget As Char, ByVal chPermits As Char()) As Boolean
        For Each ch As Char In chPermits
            If chTarget = ch Then
                Return True
            End If
        Next ch
    End Function

#End Region

#Region "　[S] GetPermitedString メソッド　"

    ' 許可された文字だけを連結して返す
    Private Shared Function GetPermitedString(ByVal stTarget As String, ByVal chPermits As Char()) As String
        Dim stReturn As String = String.Empty

        For Each chTarget As Char In stTarget
            If HasPermitChars(chTarget, chPermits) Then
                stReturn &= chTarget
            End If
        Next chTarget

        Return stReturn
    End Function

#End Region

End Class
