<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class frmTrimming
    Inherits System.Windows.Forms.Form

    'フォームがコンポーネントの一覧をクリーンアップするために dispose をオーバーライドします。
    <System.Diagnostics.DebuggerNonUserCode()> _
    Protected Overrides Sub Dispose(ByVal disposing As Boolean)
        If disposing AndAlso components IsNot Nothing Then
            components.Dispose()
        End If
        MyBase.Dispose(disposing)
    End Sub

    'Windows フォーム デザイナで必要です。
    Private components As System.ComponentModel.IContainer

    'メモ: 以下のプロシージャは Windows フォーム デザイナで必要です。
    'Windows フォーム デザイナを使用して変更できます。  
    'コード エディタを使って変更しないでください。
    <System.Diagnostics.DebuggerStepThrough()> _
    Private Sub InitializeComponent()
        Me.PictureBoxTrimming1 = New PictureBoxTrimming
        CType(Me.PictureBoxTrimming1, System.ComponentModel.ISupportInitialize).BeginInit()
        Me.SuspendLayout()
        '
        'PictureBoxTrimming1
        '
        Me.PictureBoxTrimming1.AllowDrop = True
        Me.PictureBoxTrimming1.Location = New System.Drawing.Point(86, 88)
        Me.PictureBoxTrimming1.Name = "PictureBoxTrimming1"
        Me.PictureBoxTrimming1.seido = 2
        Me.PictureBoxTrimming1.Size = New System.Drawing.Size(497, 405)
        Me.PictureBoxTrimming1.TabIndex = 0
        Me.PictureBoxTrimming1.TabStop = False
        '
        'frmTrimming
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(800, 622)
        Me.Controls.Add(Me.PictureBoxTrimming1)
        Me.Name = "frmTrimming"
        Me.Text = "frmTrimming"
        CType(Me.PictureBoxTrimming1, System.ComponentModel.ISupportInitialize).EndInit()
        Me.ResumeLayout(False)

    End Sub
    Friend WithEvents PictureBoxTrimming1 As PictureBoxTrimming
End Class
