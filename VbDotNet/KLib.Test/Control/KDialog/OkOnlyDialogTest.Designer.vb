<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class OkOnlyDialogTest
    Inherits KLib.KDialog.OkOnlyDialog

    'Form overrides dispose to clean up the component list.
    <System.Diagnostics.DebuggerNonUserCode()> _
    Protected Overrides Sub Dispose(ByVal disposing As Boolean)
        If disposing AndAlso components IsNot Nothing Then
            components.Dispose()
        End If
        MyBase.Dispose(disposing)
    End Sub

    'Required by the Windows Form Designer
    Private components As System.ComponentModel.IContainer

    'NOTE: The following procedure is required by the Windows Form Designer
    'It can be modified using the Windows Form Designer.  
    'Do not modify it using the code editor.
    <System.Diagnostics.DebuggerStepThrough()> _
    Private Sub InitializeComponent()
        Me.lblMSG = New System.Windows.Forms.Label
        Me.SuspendLayout()
        '
        'lblMSG
        '
        Me.lblMSG.BackColor = System.Drawing.Color.Transparent
        Me.lblMSG.Dock = System.Windows.Forms.DockStyle.Top
        Me.lblMSG.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 12.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.lblMSG.ForeColor = System.Drawing.Color.Navy
        Me.lblMSG.Location = New System.Drawing.Point(0, 0)
        Me.lblMSG.Name = "lblMSG"
        Me.lblMSG.Size = New System.Drawing.Size(325, 40)
        Me.lblMSG.TabIndex = 2
        Me.lblMSG.Text = "チケットデータメンテナンスが完了しました"
        Me.lblMSG.TextAlign = System.Drawing.ContentAlignment.BottomCenter
        '
        'OkOnlyDialogTest
        '
        Me.ClientSize = New System.Drawing.Size(325, 199)
        Me.Controls.Add(Me.lblMSG)
        Me.Name = "OkOnlyDialogTest"
        Me.Controls.SetChildIndex(Me.lblMSG, 0)
        Me.ResumeLayout(False)

    End Sub
    Friend WithEvents lblMSG As System.Windows.Forms.Label

End Class
