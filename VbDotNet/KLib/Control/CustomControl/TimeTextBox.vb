''' <summary>
''' 時間入力用テキストボックス(カスタムコントロール)
''' </summary>
''' <remarks></remarks>
Public Class TimeTextBox

#Region "コンストラクタ"

    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。

        Me.MaxLength = 4

    End Sub

#End Region

#Region "数値のみ入力できるようにする"

    Private Sub NumTextBox_KeyPress(ByVal sender As Object, ByVal e As System.Windows.Forms.KeyPressEventArgs) _
    Handles Me.KeyPress
        '数値以外の入力をチェック
        If GetNumberEntered(e.KeyChar) = False Then
            e.Handled = True
        End If
    End Sub

    Private Function GetNumberEntered(ByVal strKeyChar As Char) As Boolean
        If (Asc(strKeyChar) >= 48 And Asc(strKeyChar) <= 57) Or Asc(strKeyChar) = 8 Then
            GetNumberEntered = True
        Else
            GetNumberEntered = False
        End If
    End Function

#End Region

#Region "変数・プロパティ"

    Private _supportsInput As Boolean = True
    ''' <summary>
    ''' 入力支援を利用するかどうか。
    ''' 右ゼロ埋めをする。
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
    Private _kbErrorRun As エラー対処 = エラー対処.エラーメッセージを表示してフォーカスセット
    ''' <summary>
    ''' 入力エラー発生時の対処。
    ''' 規定はエラーメッセージを表示してフォーカスセット。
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

#Region "イベント"

    Private Sub TimeTextBox_Enter(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Me.Enter

        Me.Text = Me.Text.Replace(":", "")

    End Sub

    Private Sub TimeTextBox_Leave(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles MyBase.Leave

        Me.Text = Me.Text.Replace(":", "")
        Dim text As String = Me.Text

        '任意入力で未入力ならそのまま
        If Not _isNecessaryInput Then
            If text.Equals("") Then
                Exit Sub
            End If
        End If

        '入力支援ありなら
        If _supportsInput Then
            text = text.PadRight(4, "0"c)
        End If

        '桁数チェック
        If text.Length <> 4 Then
            RunForError("４桁の数字を入力してください。")
            Exit Sub
        End If

        '書式を整える
        text = text.Substring(0, 2) & ":" & text.Substring(2, 2)

        '時刻として正しいか
        If Not DateTime.TryParse(text, New Date) Then
            RunForError("時刻を正しく入力してください。")
            Exit Sub
        End If

        Me.Text = text

    End Sub

#End Region

    'エラー対処
    Private Sub RunForError(ByVal msg As String)

        Select Case _kbErrorRun
            Case エラー対処.エラーメッセージを表示してフォーカスセット
                MessageBox.Show(msg)
                Me.Focus()
                Me.SelectAll()
            Case エラー対処.クリアするのみ
                Me.Text = ""
        End Select

    End Sub

End Class
