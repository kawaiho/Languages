Imports System.Windows.Forms

Namespace KDialog

    ''' <summary>
    ''' パスワード確認ダイアログ
    ''' </summary>
    ''' <remarks>
    ''' フォームのプロパティのAcceptButton,CancelButtonは使用していない
    ''' </remarks>
    Public Class dlgPassword_PT2

        Private _passWord As String = String.Empty

#Region "コンストラクタ"

        Public Sub New(ByVal pw As String)
            MyBase.New()

            InitializeComponent()

            _passWord = pw

        End Sub

#End Region

#Region "イベント　OKボタンクリック処理"

        Private Sub OK_Button_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles OK_Button.Click

            CheckPassword()

        End Sub

#End Region

#Region "イベント　キャンセルボタンクリック処理"

        Private Sub Cancel_Button_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Cancel_Button.Click

            Cancel()

        End Sub

#End Region

#Region "イベント　キーダウン"

        Private Sub dlgPassword_KeyDown(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyEventArgs) Handles MyBase.KeyDown

            Select Case e.KeyCode
                Case Keys.Escape
                    Cancel()

                Case Keys.Enter
                    Select Case Me.ActiveControl.Name
                        Case Me.Cancel_Button.Name
                            Cancel()

                        Case Me.OK_Button.Name
                        Case Else
                            CheckPassword()

                    End Select

            End Select

        End Sub

#End Region

#Region "イベント　テキストボックスのキープレス"

        Private Sub txtPw_KeyPress(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyPressEventArgs) Handles txtPw.KeyPress

            'EnterやEscapeキーでビープ音が鳴らないようにする
            If e.KeyChar = Microsoft.VisualBasic.ChrW(Keys.Enter) OrElse _
                e.KeyChar = Microsoft.VisualBasic.ChrW(Keys.Escape) Then
                e.Handled = True
            Else
                Me.lblMsg.Text = ""
            End If

        End Sub

#End Region

#Region "パスワードチェック"

        Private Sub CheckPassword()

            If txtPw.Text = _passWord Then
                Me.DialogResult = System.Windows.Forms.DialogResult.OK
                Me.Close()
            Else
                System.Media.SystemSounds.Beep.Play()
                Me.lblMsg.Text = "パスワードが違います"
                Me.txtPw.SelectAll()
            End If

        End Sub

#End Region

#Region "キャンセル"

        Private Sub Cancel()

            Me.DialogResult = System.Windows.Forms.DialogResult.Cancel
            Me.Close()

        End Sub

#End Region

    End Class

End Namespace
