Namespace KDialog
    <Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
    Partial Class procWaitMsg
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
            Me.components = New System.ComponentModel.Container
            Me.lblWait = New System.Windows.Forms.Label
            Me.BackgroundWorker1 = New System.ComponentModel.BackgroundWorker
            Me.Timer1 = New System.Windows.Forms.Timer(Me.components)
            Me.SuspendLayout()
            '
            'lblWait
            '
            Me.lblWait.BackColor = System.Drawing.Color.WhiteSmoke
            Me.lblWait.Dock = System.Windows.Forms.DockStyle.Fill
            Me.lblWait.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 12.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.lblWait.Location = New System.Drawing.Point(0, 0)
            Me.lblWait.Name = "lblWait"
            Me.lblWait.Size = New System.Drawing.Size(371, 44)
            Me.lblWait.TabIndex = 0
            Me.lblWait.Text = "ただいま処理中です。しばらくお待ちください。"
            Me.lblWait.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
            '
            'BackgroundWorker1
            '
            '
            'Timer1
            '
            '
            'procWaitMsg
            '
            Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
            Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
            Me.BackColor = System.Drawing.Color.Turquoise
            Me.ClientSize = New System.Drawing.Size(371, 44)
            Me.ControlBox = False
            Me.Controls.Add(Me.lblWait)
            Me.FormBorderStyle = System.Windows.Forms.FormBorderStyle.FixedSingle
            Me.Name = "procWaitMsg"
            Me.StartPosition = System.Windows.Forms.FormStartPosition.CenterScreen
            Me.TopMost = True
            Me.ResumeLayout(False)

        End Sub
        Friend WithEvents lblWait As System.Windows.Forms.Label
        Friend WithEvents BackgroundWorker1 As System.ComponentModel.BackgroundWorker
        Friend WithEvents Timer1 As System.Windows.Forms.Timer

    End Class
End Namespace
