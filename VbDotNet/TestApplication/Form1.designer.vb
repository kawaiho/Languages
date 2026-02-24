<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class Form1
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
        Me.components = New System.ComponentModel.Container()
        Me.StatusStrip1 = New System.Windows.Forms.StatusStrip()
        Me.ToolStripMsg = New System.Windows.Forms.ToolStripStatusLabel()
        Me.ToolStripUser = New System.Windows.Forms.ToolStripStatusLabel()
        Me.ToolStripPcName = New System.Windows.Forms.ToolStripStatusLabel()
        Me.ToolStripDate = New System.Windows.Forms.ToolStripStatusLabel()
        Me.TimerUpdateTime = New System.Windows.Forms.Timer(Me.components)
        Me.waitDialogWorker = New System.ComponentModel.BackgroundWorker()
        Me.StatusStrip1.SuspendLayout()
        Me.SuspendLayout()
        '
        'StatusStrip1
        '
        Me.StatusStrip1.AutoSize = False
        Me.StatusStrip1.Items.AddRange(New System.Windows.Forms.ToolStripItem() {Me.ToolStripMsg, Me.ToolStripUser, Me.ToolStripPcName, Me.ToolStripDate})
        Me.StatusStrip1.Location = New System.Drawing.Point(0, 698)
        Me.StatusStrip1.Name = "StatusStrip1"
        Me.StatusStrip1.RenderMode = System.Windows.Forms.ToolStripRenderMode.Professional
        Me.StatusStrip1.Size = New System.Drawing.Size(1016, 19)
        Me.StatusStrip1.SizingGrip = False
        Me.StatusStrip1.TabIndex = 1
        Me.StatusStrip1.Text = "StatusStrip1"
        '
        'ToolStripMsg
        '
        Me.ToolStripMsg.AutoSize = False
        Me.ToolStripMsg.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripMsg.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripMsg.DisplayStyle = System.Windows.Forms.ToolStripItemDisplayStyle.Text
        Me.ToolStripMsg.Name = "ToolStripMsg"
        Me.ToolStripMsg.Size = New System.Drawing.Size(500, 14)
        Me.ToolStripMsg.Text = "ToolStripStatusLabel1"
        Me.ToolStripMsg.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'ToolStripUser
        '
        Me.ToolStripUser.AutoSize = False
        Me.ToolStripUser.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripUser.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripUser.DisplayStyle = System.Windows.Forms.ToolStripItemDisplayStyle.Text
        Me.ToolStripUser.Name = "ToolStripUser"
        Me.ToolStripUser.Size = New System.Drawing.Size(180, 14)
        Me.ToolStripUser.Text = "ToolStripStatusLabel2"
        Me.ToolStripUser.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'ToolStripPcName
        '
        Me.ToolStripPcName.AutoSize = False
        Me.ToolStripPcName.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripPcName.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripPcName.DisplayStyle = System.Windows.Forms.ToolStripItemDisplayStyle.Text
        Me.ToolStripPcName.Name = "ToolStripPcName"
        Me.ToolStripPcName.Size = New System.Drawing.Size(180, 14)
        Me.ToolStripPcName.Text = "ToolStripStatusLabel2"
        Me.ToolStripPcName.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'ToolStripDate
        '
        Me.ToolStripDate.AutoSize = False
        Me.ToolStripDate.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripDate.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripDate.DisplayStyle = System.Windows.Forms.ToolStripItemDisplayStyle.Text
        Me.ToolStripDate.Name = "ToolStripDate"
        Me.ToolStripDate.Size = New System.Drawing.Size(141, 14)
        Me.ToolStripDate.Spring = True
        Me.ToolStripDate.Text = "ToolStripStatusLabel2"
        Me.ToolStripDate.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'TimerUpdateTime
        '
        '
        'waitDialogWorker
        '
        Me.waitDialogWorker.WorkerSupportsCancellation = True
        '
        'Form1
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(1016, 717)
        Me.Controls.Add(Me.StatusStrip1)
        Me.Name = "Form1"
        Me.Text = "Form1"
        Me.StatusStrip1.ResumeLayout(False)
        Me.StatusStrip1.PerformLayout()
        Me.ResumeLayout(False)

    End Sub
    Protected WithEvents StatusStrip1 As System.Windows.Forms.StatusStrip
    Protected WithEvents ToolStripMsg As System.Windows.Forms.ToolStripStatusLabel
    Protected WithEvents ToolStripUser As System.Windows.Forms.ToolStripStatusLabel
    Protected WithEvents ToolStripPcName As System.Windows.Forms.ToolStripStatusLabel
    Protected WithEvents ToolStripDate As System.Windows.Forms.ToolStripStatusLabel
    Friend WithEvents TimerUpdateTime As System.Windows.Forms.Timer
    Private WithEvents waitDialogWorker As System.ComponentModel.BackgroundWorker

End Class
