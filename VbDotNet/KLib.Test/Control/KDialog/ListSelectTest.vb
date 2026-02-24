Public Class ListSelectTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Using f As New KLib.KDialog.ListSelect(KLib.DebugUtil.MakeData.DataTable)

            f.ShowDialog()
            If f.DialogResult = Windows.Forms.DialogResult.Cancel Then
                Me.Label1.Text = "ÉLÉÉÉìÉZÉãÇ≥ÇÍÇ‹ÇµÇΩÅB"
            ElseIf f.DialogResult = Windows.Forms.DialogResult.OK Then
                Me.Label1.Text = f.SelectedRowNo.ToString
            End If

        End Using

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Try
            Dim dtSearch As DataTable = KLib.DebugUtil.MakeData.DataTable
            Dim dtDel As DataTable = dtSearch.Clone

            Dim c As New KLib.Util.DataUtil
            dtDel = c.GetSpecifiedRangeDataTable(dtSearch, 1, 1)

            'Dim row As DataRow = dtDel.NewRow()

            'row.Item(0) = "0"
            'row.Item(1) = "1"
            'dtDel.Rows.Add(row)


            'Dim row As DataRow
            'row = dtSearch.Rows(0)
            'dtDel.Rows.Add(row)

            'DebugUtil.Dw.Out(dtSearch)
            KLib.DebugUtil.Dw.Out(dtDel)

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

End Class