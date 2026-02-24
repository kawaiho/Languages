Public Class validateTestForm

    Private Sub TextBox1_Validating(sender As System.Object, e As System.ComponentModel.CancelEventArgs) Handles TextBox1.Validating
        If Me.ActiveControl Is Me.TextBox1 Then
            Return
        End If
        Debug.WriteLine(ActiveControl.Name + ":" + "TextBox1_Validating")
    End Sub

    Private Sub TextBox2_Validating(sender As System.Object, e As System.ComponentModel.CancelEventArgs) Handles TextBox2.Validating
        If Me.ActiveControl Is Me.TextBox2 Then
            Return
        End If
        Debug.WriteLine(ActiveControl.Name + ":" + "TextBox2_Validating")
    End Sub

    Private Sub TextBox3_Validating(sender As System.Object, e As System.ComponentModel.CancelEventArgs) Handles TextBox3.Validating
        If Me.ActiveControl Is Me.TextBox3 Then
            Return
        End If
        Debug.WriteLine(ActiveControl.Name + ":" + "TextBox3_Validating")
    End Sub

    Private Sub TextBox4_Validating(sender As System.Object, e As System.ComponentModel.CancelEventArgs) Handles TextBox4.Validating
        If Me.ActiveControl Is Me.TextBox4 Then
            Return
        End If
        Debug.WriteLine(ActiveControl.Name + ":" + "TextBox4_Validating")
    End Sub

    Private Sub Form2_FormClosing(sender As System.Object, e As System.Windows.Forms.FormClosingEventArgs) Handles MyBase.FormClosing
        Debug.WriteLine(ActiveControl.Name + ":" + "Form2_FormClosing")
    End Sub

End Class