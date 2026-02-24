Public Class dlgPasswordTest

#Region "パスワード確認ダイアログ"

    Private Sub btnPw_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnPw.Click

        Using f As New KLib.KDialog.dlgPassword_PT1("pw")
            If f.ShowDialog = Windows.Forms.DialogResult.Cancel Then
                Exit Sub
            End If
        End Using

        MessageBox.Show("ok")

    End Sub

    Private Sub btnPw2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnPw2.Click

        '▼パスワード確認
        Using frmP As New KLib.KDialog.dlgPassword_PT2("pw")
            If frmP.ShowDialog = Windows.Forms.DialogResult.Cancel Then
                Exit Sub
            End If
        End Using

        MessageBox.Show("ok")

    End Sub

#End Region

End Class
