Imports System.Windows.Forms

Namespace KDialog

    ''' <summary>
    ''' パスワード確認ダイアログ
    ''' </summary>
    ''' <remarks>
    ''' フォームのプロパティにあるAcceptButton,CancelButtonを使用している
    ''' </remarks>
    Public Class dlgPassword_PT1

        Private _passWord As String = String.Empty

#Region "コンストラクタ"

        Public Sub New(ByVal pw As String)
            MyBase.New()

            InitializeComponent()

            _passWord = pw

        End Sub

#End Region

#Region "OKボタンクリック処理"

        Private Sub OK_Button_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles OK_Button.Click
            If txtPw.Text = _passWord Then
                Me.DialogResult = System.Windows.Forms.DialogResult.OK
                Me.Close()
            Else
                'MessageBox.Show("パスワードが違います", "メッセージ", MessageBoxButtons.OK, MessageBoxIcon.Warning)

                System.Media.SystemSounds.Beep.Play()
                Me.lblMsg.Text = "パスワードが違います"
                Me.txtPw.SelectAll()
            End If
        End Sub

#End Region

#Region "キャンセルボタンクリック処理"

        Private Sub Cancel_Button_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Cancel_Button.Click
            Me.DialogResult = System.Windows.Forms.DialogResult.Cancel
            Me.Close()
        End Sub

#End Region

    End Class

End Namespace
