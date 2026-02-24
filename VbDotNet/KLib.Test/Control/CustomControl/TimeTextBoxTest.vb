Public Class TimeTextBoxTest

    Private Sub frmTimeTextBox_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        Me.TimeTextBox2.KbErrorRun = TimeTextBox.エラー対処.エラーメッセージを表示してフォーカスセット
        Me.TimeTextBox2.SupportsInput = True
        Me.TimeTextBox2.IsNecessaryInput = True

        Me.TimeTextBox3.KbErrorRun = TimeTextBox.エラー対処.エラーメッセージを表示してフォーカスセット
        Me.TimeTextBox3.SupportsInput = False
        Me.TimeTextBox3.IsNecessaryInput = True

        Me.TimeTextBox4.KbErrorRun = TimeTextBox.エラー対処.クリアするのみ
        Me.TimeTextBox4.SupportsInput = False
        Me.TimeTextBox4.IsNecessaryInput = False

    End Sub

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click
        MessageBox.Show(Me.TimeTextBox1.Text)
    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click
        MessageBox.Show(Me.TimeTextBox1.Text.Replace(":", ""))
    End Sub

End Class