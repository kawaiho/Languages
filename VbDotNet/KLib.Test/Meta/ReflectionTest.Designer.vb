<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class ReflectionTest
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
        Me.btnAssSelect = New System.Windows.Forms.Button
        Me.lblAssembly = New System.Windows.Forms.Label
        Me.Label1 = New System.Windows.Forms.Label
        Me.lstAll = New System.Windows.Forms.ListBox
        Me.lstSelect = New System.Windows.Forms.ListBox
        Me.Label2 = New System.Windows.Forms.Label
        Me.Label3 = New System.Windows.Forms.Label
        Me.Label4 = New System.Windows.Forms.Label
        Me.Label5 = New System.Windows.Forms.Label
        Me.Label6 = New System.Windows.Forms.Label
        Me.lblOutDir = New System.Windows.Forms.Label
        Me.btnOutDirSelect = New System.Windows.Forms.Button
        Me.SuspendLayout()
        '
        'btnRun
        '
        Me.btnRun.Enabled = False
        Me.btnRun.Location = New System.Drawing.Point(148, 380)
        Me.btnRun.Name = "btnRun"
        Me.btnRun.Size = New System.Drawing.Size(75, 23)
        Me.btnRun.TabIndex = 0
        Me.btnRun.Text = "出力"
        Me.btnRun.UseVisualStyleBackColor = True
        '
        'btnAssSelect
        '
        Me.btnAssSelect.Location = New System.Drawing.Point(224, 18)
        Me.btnAssSelect.Name = "btnAssSelect"
        Me.btnAssSelect.Size = New System.Drawing.Size(75, 23)
        Me.btnAssSelect.TabIndex = 1
        Me.btnAssSelect.Text = "選択"
        Me.btnAssSelect.UseVisualStyleBackColor = True
        '
        'lblAssembly
        '
        Me.lblAssembly.ForeColor = System.Drawing.SystemColors.ActiveCaption
        Me.lblAssembly.Location = New System.Drawing.Point(32, 44)
        Me.lblAssembly.Name = "lblAssembly"
        Me.lblAssembly.Size = New System.Drawing.Size(277, 17)
        Me.lblAssembly.TabIndex = 2
        Me.lblAssembly.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'Label1
        '
        Me.Label1.AutoSize = True
        Me.Label1.Location = New System.Drawing.Point(22, 23)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(191, 12)
        Me.Label1.TabIndex = 3
        Me.Label1.Text = "処理対象のアセンブリを選択してください"
        '
        'lstAll
        '
        Me.lstAll.FormattingEnabled = True
        Me.lstAll.ItemHeight = 12
        Me.lstAll.Location = New System.Drawing.Point(24, 109)
        Me.lstAll.Name = "lstAll"
        Me.lstAll.Size = New System.Drawing.Size(137, 172)
        Me.lstAll.TabIndex = 4
        '
        'lstSelect
        '
        Me.lstSelect.FormattingEnabled = True
        Me.lstSelect.ItemHeight = 12
        Me.lstSelect.Location = New System.Drawing.Point(206, 109)
        Me.lstSelect.Name = "lstSelect"
        Me.lstSelect.Size = New System.Drawing.Size(137, 172)
        Me.lstSelect.TabIndex = 5
        '
        'Label2
        '
        Me.Label2.AutoSize = True
        Me.Label2.Location = New System.Drawing.Point(22, 94)
        Me.Label2.Name = "Label2"
        Me.Label2.Size = New System.Drawing.Size(229, 12)
        Me.Label2.TabIndex = 6
        Me.Label2.Text = "処理対象の名前空間をダブルクリックしてください"
        '
        'Label3
        '
        Me.Label3.AutoSize = True
        Me.Label3.Location = New System.Drawing.Point(49, 284)
        Me.Label3.Name = "Label3"
        Me.Label3.Size = New System.Drawing.Size(84, 12)
        Me.Label3.TabIndex = 7
        Me.Label3.Text = "全ての名前空間"
        '
        'Label4
        '
        Me.Label4.AutoSize = True
        Me.Label4.Location = New System.Drawing.Point(218, 284)
        Me.Label4.Name = "Label4"
        Me.Label4.Size = New System.Drawing.Size(111, 12)
        Me.Label4.TabIndex = 8
        Me.Label4.Text = "処理対象の名前空間"
        '
        'Label5
        '
        Me.Label5.AutoSize = True
        Me.Label5.Font = New System.Drawing.Font("MS UI Gothic", 12.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label5.Location = New System.Drawing.Point(171, 183)
        Me.Label5.Name = "Label5"
        Me.Label5.Size = New System.Drawing.Size(25, 16)
        Me.Label5.TabIndex = 9
        Me.Label5.Text = "⇒"
        '
        'Label6
        '
        Me.Label6.AutoSize = True
        Me.Label6.Location = New System.Drawing.Point(22, 322)
        Me.Label6.Name = "Label6"
        Me.Label6.Size = New System.Drawing.Size(125, 12)
        Me.Label6.TabIndex = 10
        Me.Label6.Text = "出力先を指定してください"
        '
        'lblOutDir
        '
        Me.lblOutDir.ForeColor = System.Drawing.SystemColors.ActiveCaption
        Me.lblOutDir.Location = New System.Drawing.Point(34, 343)
        Me.lblOutDir.Name = "lblOutDir"
        Me.lblOutDir.Size = New System.Drawing.Size(275, 17)
        Me.lblOutDir.TabIndex = 11
        '
        'btnOutDirSelect
        '
        Me.btnOutDirSelect.Location = New System.Drawing.Point(224, 317)
        Me.btnOutDirSelect.Name = "btnOutDirSelect"
        Me.btnOutDirSelect.Size = New System.Drawing.Size(75, 23)
        Me.btnOutDirSelect.TabIndex = 12
        Me.btnOutDirSelect.Text = "選択"
        Me.btnOutDirSelect.UseVisualStyleBackColor = True
        '
        'frmMain
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(373, 422)
        Me.Controls.Add(Me.btnOutDirSelect)
        Me.Controls.Add(Me.lblOutDir)
        Me.Controls.Add(Me.Label6)
        Me.Controls.Add(Me.Label5)
        Me.Controls.Add(Me.Label4)
        Me.Controls.Add(Me.Label3)
        Me.Controls.Add(Me.Label2)
        Me.Controls.Add(Me.lstSelect)
        Me.Controls.Add(Me.lstAll)
        Me.Controls.Add(Me.Label1)
        Me.Controls.Add(Me.lblAssembly)
        Me.Controls.Add(Me.btnAssSelect)
        Me.Controls.Add(Me.btnRun)
        Me.Name = "frmMain"
        Me.Text = "Form1"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents btnRun As System.Windows.Forms.Button
    Friend WithEvents btnAssSelect As System.Windows.Forms.Button
    Friend WithEvents lblAssembly As System.Windows.Forms.Label
    Friend WithEvents Label1 As System.Windows.Forms.Label
    Friend WithEvents lstAll As System.Windows.Forms.ListBox
    Friend WithEvents lstSelect As System.Windows.Forms.ListBox
    Friend WithEvents Label2 As System.Windows.Forms.Label
    Friend WithEvents Label3 As System.Windows.Forms.Label
    Friend WithEvents Label4 As System.Windows.Forms.Label
    Friend WithEvents Label5 As System.Windows.Forms.Label
    Friend WithEvents Label6 As System.Windows.Forms.Label
    Friend WithEvents lblOutDir As System.Windows.Forms.Label
    Friend WithEvents btnOutDirSelect As System.Windows.Forms.Button

End Class
