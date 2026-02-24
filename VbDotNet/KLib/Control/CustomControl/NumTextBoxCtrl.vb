Public Class NumTextBoxCtrl
    Inherits TextBox

    '////////////////////////////////////////
    '
    ' 数値のみ入力できるTextBox
    '
    '////////////////////////////////////////
    Private Sub NumTextBox_KeyPress(ByVal sender As Object, ByVal e As System.Windows.Forms.KeyPressEventArgs) Handles Me.KeyPress
        '/*---------------------------------------------*/
        '/* 数値以外の入力をチェック
        '/*---------------------------------------------*/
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
End Class
