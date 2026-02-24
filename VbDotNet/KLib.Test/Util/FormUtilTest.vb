Public Class FormUtilTest

    Private Sub Form1_KeyDown(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyEventArgs) Handles MyBase.KeyDown

        Try
            If KLib.Util.FormUtil.Form_KeyDown(Me, e) Then
                Exit Sub
            End If

            Select Case e.KeyCode
                Case Keys.F12
                    '•Â‚¶‚éƒ{ƒ^ƒ“
                    btnF12_Click(sender, e)

            End Select

        Catch ex As Exception
            MessageBox.Show(ex.Message)
            Exit Sub
        End Try

    End Sub

    Private Sub btnF12_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnF12.Click

        Me.Close()

    End Sub

End Class
