Public Class ControlUtilTest2

    Private Const CONTROL_COUNT As Short = 5

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            Dim c As New KLib.Util.String.Conversion
            Dim ctrName As String = c.GetNameRemoveSeqNo(Me.TextBox1.Name)

            For i As Integer = 1 To CONTROL_COUNT
                KLib.Util.ControlUtil.GetChildControl(Me.Panel4, ctrName & i).Text = i.ToString
            Next

            'ë∂ç›ÇµÇ»Ç¢Ç©Ç‡ÇµÇÍÇ»Ç¢ÉRÉìÉgÉçÅ[ÉãÇÃèÍçá
            Dim ctr As System.Windows.Forms.Control = KLib.Util.ControlUtil.GetChildControl(Me.Panel4, ctrName & "6")
            If ctr Is Nothing Then
                MessageBox.Show("nothing")
            Else
                MessageBox.Show("not nothing")
            End If

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

End Class