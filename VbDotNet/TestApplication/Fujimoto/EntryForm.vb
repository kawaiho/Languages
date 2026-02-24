
Public Class EntryForm

    Private Sub TimerUpdateTime_Tick(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles TimerUpdateTime.Tick
        Me.ToolStripDate.Text = Now.ToString
    End Sub

    Private Sub BaseForm_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        Me.ToolStripPC.Text = My.Computer.Name
        Me.ToolStripMsg.Text = ""
        Me.ToolStripUser.Text = ""
        Me.ToolStripDate.Text = Now.ToString
        Me.TimerUpdateTime.Enabled = True

    End Sub

End Class
