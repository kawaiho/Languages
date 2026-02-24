Imports System.Windows.Forms

'*******************************************************************
' 概要　　：特定の文字のみ入力可能なテキストボックスです
' 種類　　：カスタムコントロール
' 必要事項：使用する際は以下のようにセットして使用します
'           Me.MyTextBox1.PermitChars = New Char() {"0"c, "1"c, "2"c, "3"c, "4"c, "5"c, "6"c, "7"c, "8"c, "9"c}
' 補足事項：じゃんぬねっと氏のサイトよりコピペ
'*******************************************************************

Public Class MyTextBox : Inherits System.Windows.Forms.TextBox

#Region "　コンストラクタ　"

    Public Sub New()
        MyBase.New()

        InitializeComponent()

        Me.PermitChars = New Char() {}

    End Sub

#End Region

#Region "　PermitChars プロパティ　"

    Private _PermitChars As Char()

    Public Property PermitChars() As Char()
        Get
            Return Me._PermitChars
        End Get

        Set(ByVal value As Char())
            Me._PermitChars = value
        End Set
    End Property

#End Region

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
