Namespace KDialog

    Public Class OkOnlyDialog
        Inherits System.Windows.Forms.Form

#Region "ƒCƒxƒ“ƒg"

        Private Sub frmConfirm_KeyUp(ByVal sender As Object, ByVal e As System.Windows.Forms.KeyEventArgs) _
        Handles MyBase.KeyDown

            Select Case e.KeyCode
                Case Keys.Enter
                    Button_Click(btnOK, e)
                    e.Handled = True
            End Select

        End Sub

        Private Sub Button_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
        Handles btnOK.Click

            Select Case True
                Case sender Is btnOK
                    Me.Close()
            End Select

        End Sub

#End Region

    End Class

End Namespace
