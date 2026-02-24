Namespace KDialog

    <Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
    Partial Class MultiThreadForm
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
            Me.ProgressBar1 = New System.Windows.Forms.ProgressBar
            Me.BackgroundWorker1 = New System.ComponentModel.BackgroundWorker
            Me.btnCancel = New System.Windows.Forms.Button
            Me.BackgroundWorker2 = New System.ComponentModel.BackgroundWorker
            Me.SuspendLayout()
            '
            'ProgressBar1
            '
            Me.ProgressBar1.BackColor = System.Drawing.SystemColors.Control
            Me.ProgressBar1.Location = New System.Drawing.Point(-2, -1)
            Me.ProgressBar1.Name = "ProgressBar1"
            Me.ProgressBar1.Size = New System.Drawing.Size(279, 29)
            Me.ProgressBar1.Step = 0
            Me.ProgressBar1.TabIndex = 2
            '
            'BackgroundWorker1
            '
            Me.BackgroundWorker1.WorkerReportsProgress = True
            Me.BackgroundWorker1.WorkerSupportsCancellation = True
            '
            'btnCancel
            '
            Me.btnCancel.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.btnCancel.Location = New System.Drawing.Point(276, -2)
            Me.btnCancel.Name = "btnCancel"
            Me.btnCancel.Size = New System.Drawing.Size(70, 32)
            Me.btnCancel.TabIndex = 3
            Me.btnCancel.Text = "キャンセル"
            Me.btnCancel.UseVisualStyleBackColor = True
            '
            'BackgroundWorker2
            '
            Me.BackgroundWorker2.WorkerReportsProgress = True
            Me.BackgroundWorker2.WorkerSupportsCancellation = True
            '
            'MultiThreadForm
            '
            Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
            Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
            Me.BackColor = System.Drawing.SystemColors.Control
            Me.ClientSize = New System.Drawing.Size(345, 28)
            Me.Controls.Add(Me.btnCancel)
            Me.Controls.Add(Me.ProgressBar1)
            Me.FormBorderStyle = System.Windows.Forms.FormBorderStyle.FixedSingle
            Me.Location = New System.Drawing.Point(900, 900)
            Me.MaximizeBox = False
            Me.Name = "MultiThreadForm"
            Me.Text = "進行状況"
            Me.TopMost = True
            Me.ResumeLayout(False)

        End Sub
        Friend WithEvents ProgressBar1 As System.Windows.Forms.ProgressBar
        Friend WithEvents BackgroundWorker1 As System.ComponentModel.BackgroundWorker
        Friend WithEvents btnCancel As System.Windows.Forms.Button
        Friend WithEvents BackgroundWorker2 As System.ComponentModel.BackgroundWorker
    End Class

End Namespace
