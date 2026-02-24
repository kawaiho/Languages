Public Class DateUtilTest

    Dim _c As New KLib.Util.DateUtil

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Me.lbl月末日.Text = _c.GetEndDate(Me.月末日TextBox.GetDateValue).ToString("yyyy/MM/dd")

    End Sub

    Private Sub TextBox1_Enter(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles 年月TextBox.Enter
        Me.lbl有効.Text = ""
    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        If _c.CheckYYMM(Me.年月TextBox.Text) Then
            Me.lbl有効.Text = "有効"
        Else
            Me.lbl有効.Text = "無効"
        End If

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        If _c.CheckHHMM(Me.時刻TextBox.Text) Then
            Me.lbl有効時刻.Text = "有効"
        Else
            Me.lbl有効時刻.Text = "無効"
        End If

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        Console.WriteLine(_c.GetDateAD(KLib.Util.DateUtil.年号.平成, "01/04/01"))
        Console.WriteLine(_c.GetDateAD(KLib.Util.DateUtil.年号.昭和, "01/04/01"))
        Console.WriteLine(_c.GetDateAD(KLib.Util.DateUtil.年号.大正, "01/04/01"))
        Console.WriteLine(_c.GetDateAD(KLib.Util.DateUtil.年号.明治, "02/04/01"))

    End Sub

End Class