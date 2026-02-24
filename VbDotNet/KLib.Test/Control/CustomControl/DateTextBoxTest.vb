Public Class DateTextBoxTest

    Private Sub frmDateTextBox_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        Me.DateTextBox1.IsNecessaryInput = False
        Me.DateTextBox1.SupportsInput = True
        Me.DateTextBox1.KbErrorRun = DateTextBox.エラー対処.クリアするのみ

        Me.DateTextBox2.IsNecessaryInput = True
        Me.DateTextBox2.SupportsInput = True
        Me.DateTextBox2.KbErrorRun = DateTextBox.エラー対処.エラーメッセージを表示してフォーカスセット

        Me.DateTextBox3.IsNecessaryInput = True
        Me.DateTextBox3.SupportsInput = False
        Me.DateTextBox3.KbErrorRun = DateTextBox.エラー対処.エラーメッセージを表示してフォーカスセット

        Me.DateTextBox4.IsNecessaryInput = False
        Me.DateTextBox4.SupportsInput = False
        Me.DateTextBox4.KbErrorRun = DateTextBox.エラー対処.エラーメッセージを表示してフォーカスセット

    End Sub

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Button1.Click

        Me.lblDateType.Text = Me.DateTextBox1.GetDateValue.ToString
        Me.lblIntType.Text = Me.DateTextBox1.GetNumberOnlyValue
        Me.lblErrMsg.Text = Me.DateTextBox1.ErrorMessage

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Button2.Click

        Me.lblDateType.Text = Me.DateTextBox2.GetDateValue.ToString
        Me.lblIntType.Text = Me.DateTextBox2.GetNumberOnlyValue
        Me.lblErrMsg.Text = Me.DateTextBox2.ErrorMessage

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Button3.Click

        Me.lblDateType.Text = Me.DateTextBox3.GetDateValue.ToString
        Me.lblIntType.Text = Me.DateTextBox3.GetNumberOnlyValue
        Me.lblErrMsg.Text = Me.DateTextBox3.ErrorMessage

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles Button4.Click

        Me.lblDateType.Text = Me.DateTextBox4.GetDateValue.ToString
        Me.lblIntType.Text = Me.DateTextBox4.GetNumberOnlyValue
        Me.lblErrMsg.Text = Me.DateTextBox4.ErrorMessage

    End Sub

    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click

        Me.DateTextBox1.Text = Me.TextBox1.Text

    End Sub

End Class