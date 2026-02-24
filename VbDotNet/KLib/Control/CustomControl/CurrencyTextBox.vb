''' <summary>
''' 通貨用テキストボックス（カスタムコントロール）
''' </summary>
''' <remarks>
''' </remarks>
Public Class CurrencyTextBox
    Inherits TextBox

    Private _PermitChars As Char()

#Region "プロパティ"

    Public _DefaultZero As Boolean = False
    ''' <summary>
    ''' 未入力の場合はゼロが入力された状態にする
    ''' </summary>
    ''' <value></value>
    Public Property DefaultZero() As Boolean
        Get
            Return _DefaultZero
        End Get
        Set(ByVal value As Boolean)
            _DefaultZero = value
        End Set
    End Property

    Private _IsMinus As Boolean = False
    ''' <summary>
    ''' マイナス有無
    ''' </summary>
    Property IsMinus() As Boolean
        Get
            Return _IsMinus
        End Get
        Set(ByVal value As Boolean)
            _IsMinus = value
            If _IsMinus Then
                ReDim Preserve _PermitChars(_PermitChars.Length)
                _PermitChars(_PermitChars.Length - 1) = "-"c
            End If
        End Set
    End Property

    Private _IsDecimalPoint As Boolean = False
    ''' <summary>
    ''' 少数有無
    ''' </summary>
    Property IsDecimalPoint() As Boolean
        Get
            Return _IsDecimalPoint
        End Get
        Set(ByVal value As Boolean)
            _IsDecimalPoint = value
            If _IsDecimalPoint Then
                ReDim Preserve _PermitChars(_PermitChars.Length)
                _PermitChars(_PermitChars.Length - 1) = "."c
            End If
        End Set
    End Property

    Private _ShowsMessage As Boolean = True
    ''' <summary>
    ''' 数字と判定できない場合メッセージを出すかどうか
    ''' </summary>
    Property ShowsMessage() As Boolean
        Get
            Return _ShowsMessage
        End Get
        Set(ByVal value As Boolean)
            _ShowsMessage = value
        End Set
    End Property

    Private _ClearsText As Boolean = False
    ''' <summary>
    ''' 数字と判定できない場合クリアするかどうか
    ''' </summary>
    Property ClearsText() As Boolean
        Get
            Return _ClearsText
        End Get
        Set(ByVal value As Boolean)
            _ClearsText = value
        End Set
    End Property

    Private _UsesDivideStyle As Boolean = True
    ''' <summary>
    ''' 3桁区切り
    ''' </summary>
    Property UsesDivideStyle() As Boolean
        Get
            Return _UsesDivideStyle
        End Get
        Set(ByVal value As Boolean)
            _UsesDivideStyle = value
        End Set
    End Property

#End Region

    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。

        '数字は入力可能
        _PermitChars = New Char() {"0"c, "1"c, "2"c, "3"c, "4"c, "5"c, "6"c, "7"c, "8"c, "9"c}

        'テキストの位置は、右詰をデフォルトにする
        Me.TextAlign = HorizontalAlignment.Right

    End Sub

    Private Sub CurrencyTextBox_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs) _
    Handles Me.Validating

        Try
            Dim text As String = Me.Text

            '■整形
            '桁区切りはひとまず削除
            text = text.Replace(",", "")

            '先頭の0は削除
            If Not text.Equals("0") Then
                text = text.TrimStart("0"c)
            End If

            'マイナス、小数点
            text = GetMinusString(text)
            text = GetDecimalPointString(text)

            '■判定
            If text.Equals("") Then
                If _DefaultZero Then
                    text = "0"
                End If
            Else
                If Not IsNumeric(text) Then
                    'この関数は ".X","-.X" は数字と判定される

                    If _ShowsMessage Then
                        MessageBox.Show("数字ではありません。")
                        Me.Focus()
                    End If

                    If _ClearsText Then
                        text = ""
                    End If

                Else
                    '桁区切り
                    If UsesDivideStyle Then
                        Dim strNew As String

                        If _IsDecimalPoint Then
                            strNew = String.Format("{0:#,##0.######}", CDbl(text))
                        Else
                            strNew = String.Format("{0:#,##0}", CLng(text))
                        End If

                        text = strNew
                    End If
                End If
            End If

            Me.Text = text

        Catch ex As Exception
            Throw ex
        End Try

    End Sub

    Public Sub CurrencyTextBox_Enter(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Me.Enter

        Try
            '桁区切りを取り除く
            If UsesDivideStyle Then
                Me.Text = Me.Text.Replace(",", "")
            End If

        Catch ex As Exception
            Throw New Exception("金額TextBox_Enterでエラーが発生しました。", ex)
        End Try

    End Sub

    Private Function GetMinusString(ByVal text As String) As String

        Dim ans As String = text

        ' - の件数を数える
        Dim c As New Util.String.Count
        Dim cnt As Integer = c.GetStringCount(text, "-")

        If cnt = 1 Then
            '最後尾に着いたマイナスは先頭に持ってくる
            If text.Substring(text.Length - 1, 1).Equals("-") Then
                ans = "-" & text.Replace("-", "")
            End If

            If ans.Equals("-") Then
                ans = ""
            End If
        End If

        ' - の数が2件以上あったら数字ではない為そのまま返す

        Return ans

    End Function

    Private Function GetDecimalPointString(ByVal text As String) As String

        Dim ans As String = text

        '. の件数を数える
        Dim c As New Util.String.Count
        Dim cnt As Integer = c.GetStringCount(text, ".")

        If cnt = 1 Then

            If text.Length > 1 Then

                If text.Substring(0, 1).Equals(".") AndAlso IsNumeric(text.Substring(1)) Then
                    '".X" ⇒ "0.X"
                    ans = "0" & ans

                ElseIf text.Substring(text.Length - 1, 1).Equals(".") AndAlso IsNumeric(text.Substring(0, text.Length - 1)) Then
                    '"X." ⇒ "X"
                    ans = text.Substring(0, text.Length - 1)

                ElseIf text.Length > 2 Then
                    '"-.X" ⇒ "-0.X"
                    If text.Substring(0, 2).Equals("-.") AndAlso IsNumeric(text.Substring(2)) Then
                        ans = "-0." & text.Substring(2)
                    End If
                End If

            End If

            If ans.Equals(".") Then
                ans = ""
            End If

        End If

        Return ans

    End Function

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
                If (Not _PermitChars Is Nothing) AndAlso (_PermitChars.Length > 0) Then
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

        If Not HasPermitChars(e.KeyChar, _PermitChars) Then
            e.Handled = True
        End If
    End Sub

#End Region

#Region "　OnPaste メソッド (Overridable)　"

    ' [貼り付け] した時に呼び出されるメソッド
    Protected Overridable Sub OnPaste(ByVal e As System.EventArgs)
        Dim stString As String = Clipboard.GetDataObject().GetData(System.Windows.Forms.DataFormats.Text).ToString()

        If stString IsNot Nothing Then
            Me.SelectedText = GetPermitedString(stString, _PermitChars)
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
