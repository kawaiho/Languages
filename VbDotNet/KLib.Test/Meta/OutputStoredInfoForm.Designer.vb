<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class OutputStoredInfoForm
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
        Me.btnRun = New System.Windows.Forms.Button
        Me.btnClose = New System.Windows.Forms.Button
        Me.btnOutDirSelect = New System.Windows.Forms.Button
        Me.lblOutDir = New System.Windows.Forms.Label
        Me.Label6 = New System.Windows.Forms.Label
        Me.SuspendLayout()
        '
        'btnRun
        '
        Me.btnRun.Location = New System.Drawing.Point(84, 134)
        Me.btnRun.Name = "btnRun"
        Me.btnRun.Size = New System.Drawing.Size(75, 23)
        Me.btnRun.TabIndex = 25
        Me.btnRun.Text = "出力"
        Me.btnRun.UseVisualStyleBackColor = True
        '
        'btnClose
        '
        Me.btnClose.Location = New System.Drawing.Point(220, 134)
        Me.btnClose.Name = "btnClose"
        Me.btnClose.Size = New System.Drawing.Size(75, 23)
        Me.btnClose.TabIndex = 26
        Me.btnClose.Text = "閉じる"
        Me.btnClose.UseVisualStyleBackColor = True
        '
        'btnOutDirSelect
        '
        Me.btnOutDirSelect.Location = New System.Drawing.Point(236, 48)
        Me.btnOutDirSelect.Name = "btnOutDirSelect"
        Me.btnOutDirSelect.Size = New System.Drawing.Size(75, 23)
        Me.btnOutDirSelect.TabIndex = 29
        Me.btnOutDirSelect.Text = "選択"
        Me.btnOutDirSelect.UseVisualStyleBackColor = True
        '
        'lblOutDir
        '
        Me.lblOutDir.ForeColor = System.Drawing.SystemColors.ActiveCaption
        Me.lblOutDir.Location = New System.Drawing.Point(46, 74)
        Me.lblOutDir.Name = "lblOutDir"
        Me.lblOutDir.Size = New System.Drawing.Size(275, 17)
        Me.lblOutDir.TabIndex = 28
        '
        'Label6
        '
        Me.Label6.AutoSize = True
        Me.Label6.Location = New System.Drawing.Point(34, 53)
        Me.Label6.Name = "Label6"
        Me.Label6.Size = New System.Drawing.Size(125, 12)
        Me.Label6.TabIndex = 27
        Me.Label6.Text = "出力先を指定してください"
        '
        'OutputStoredInfoForm
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(370, 203)
        Me.Controls.Add(Me.btnOutDirSelect)
        Me.Controls.Add(Me.lblOutDir)
        Me.Controls.Add(Me.Label6)
        Me.Controls.Add(Me.btnClose)
        Me.Controls.Add(Me.btnRun)
        Me.Name = "OutputStoredInfoForm"
        Me.Text = "ストアドプロシージャのソース出力"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents btnRun As System.Windows.Forms.Button
    Friend WithEvents btnClose As System.Windows.Forms.Button
    Friend WithEvents btnOutDirSelect As System.Windows.Forms.Button
    Friend WithEvents lblOutDir As System.Windows.Forms.Label
    Friend WithEvents Label6 As System.Windows.Forms.Label
End Class
