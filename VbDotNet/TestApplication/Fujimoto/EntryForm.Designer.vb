<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class EntryForm
    Inherits System.Windows.Forms.Form

    'フォームがコンポーネントの一覧をクリーンアップするために dispose をオーバーライドします。
    <System.Diagnostics.DebuggerNonUserCode()> _
    Protected Overrides Sub Dispose(ByVal disposing As Boolean)
        Try
            If disposing AndAlso components IsNot Nothing Then
                components.Dispose()
            End If
        Finally
            MyBase.Dispose(disposing)
        End Try
    End Sub

    'Windows フォーム デザイナーで必要です。
    Private components As System.ComponentModel.IContainer

    'メモ: 以下のプロシージャは Windows フォーム デザイナーで必要です。
    'Windows フォーム デザイナーを使用して変更できます。  
    'コード エディターを使って変更しないでください。
    <System.Diagnostics.DebuggerStepThrough()> _
    Private Sub InitializeComponent()
        Me.components = New System.ComponentModel.Container()
        Me.StatusStrip1 = New System.Windows.Forms.StatusStrip()
        Me.ToolStripMsg = New System.Windows.Forms.ToolStripStatusLabel()
        Me.ToolStripUser = New System.Windows.Forms.ToolStripStatusLabel()
        Me.ToolStripPC = New System.Windows.Forms.ToolStripStatusLabel()
        Me.ToolStripDate = New System.Windows.Forms.ToolStripStatusLabel()
        Me.TimerUpdateTime = New System.Windows.Forms.Timer(Me.components)
        Me.StatusStrip1.SuspendLayout()
        Me.SuspendLayout()
        '
        'StatusStrip1
        '
        Me.StatusStrip1.Items.AddRange(New System.Windows.Forms.ToolStripItem() {Me.ToolStripMsg, Me.ToolStripUser, Me.ToolStripPC, Me.ToolStripDate})
        Me.StatusStrip1.Location = New System.Drawing.Point(0, 539)
        Me.StatusStrip1.Name = "StatusStrip1"
        Me.StatusStrip1.Size = New System.Drawing.Size(965, 23)
        Me.StatusStrip1.TabIndex = 51
        Me.StatusStrip1.Text = "StatusStrip1"
        '
        'ToolStripMsg
        '
        Me.ToolStripMsg.AutoSize = False
        Me.ToolStripMsg.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripMsg.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripMsg.Margin = New System.Windows.Forms.Padding(0)
        Me.ToolStripMsg.Name = "ToolStripMsg"
        Me.ToolStripMsg.Size = New System.Drawing.Size(520, 23)
        Me.ToolStripMsg.Spring = True
        Me.ToolStripMsg.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'ToolStripUser
        '
        Me.ToolStripUser.AutoSize = False
        Me.ToolStripUser.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripUser.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripUser.Margin = New System.Windows.Forms.Padding(0)
        Me.ToolStripUser.Name = "ToolStripUser"
        Me.ToolStripUser.Size = New System.Drawing.Size(150, 23)
        Me.ToolStripUser.Text = "User"
        '
        'ToolStripPC
        '
        Me.ToolStripPC.AutoSize = False
        Me.ToolStripPC.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripPC.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripPC.Margin = New System.Windows.Forms.Padding(0)
        Me.ToolStripPC.Name = "ToolStripPC"
        Me.ToolStripPC.Size = New System.Drawing.Size(150, 23)
        Me.ToolStripPC.Text = "PC"
        '
        'ToolStripDate
        '
        Me.ToolStripDate.AutoSize = False
        Me.ToolStripDate.BorderSides = CType((((System.Windows.Forms.ToolStripStatusLabelBorderSides.Left Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Top) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Right) _
                    Or System.Windows.Forms.ToolStripStatusLabelBorderSides.Bottom), System.Windows.Forms.ToolStripStatusLabelBorderSides)
        Me.ToolStripDate.BorderStyle = System.Windows.Forms.Border3DStyle.SunkenOuter
        Me.ToolStripDate.Margin = New System.Windows.Forms.Padding(0)
        Me.ToolStripDate.Name = "ToolStripDate"
        Me.ToolStripDate.Size = New System.Drawing.Size(130, 23)
        Me.ToolStripDate.Text = "Date"
        '
        'TimerUpdateTime
        '
        '
        'BaseForm
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(965, 562)
        Me.Controls.Add(Me.StatusStrip1)
        Me.FormBorderStyle = System.Windows.Forms.FormBorderStyle.FixedSingle
        Me.KeyPreview = True
        Me.MaximizeBox = False
        Me.Name = "BaseForm"
        Me.StatusStrip1.ResumeLayout(False)
        Me.StatusStrip1.PerformLayout()
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents StatusStrip1 As System.Windows.Forms.StatusStrip
    Friend WithEvents ToolStripUser As System.Windows.Forms.ToolStripStatusLabel
    Friend WithEvents ToolStripPC As System.Windows.Forms.ToolStripStatusLabel
    Friend WithEvents ToolStripDate As System.Windows.Forms.ToolStripStatusLabel
    Protected WithEvents ToolStripMsg As System.Windows.Forms.ToolStripStatusLabel
    Friend WithEvents TimerUpdateTime As System.Windows.Forms.Timer

End Class
