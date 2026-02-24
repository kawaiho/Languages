<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class ComboClassTest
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
        Me.btnOutput = New System.Windows.Forms.Button
        Me.Label3 = New System.Windows.Forms.Label
        Me.cboCd_ku = New System.Windows.Forms.ComboBox
        Me.Label1 = New System.Windows.Forms.Label
        Me.cboCd_ku2 = New System.Windows.Forms.ComboBox
        Me.Button1 = New System.Windows.Forms.Button
        Me.Label7 = New System.Windows.Forms.Label
        Me.Button2 = New System.Windows.Forms.Button
        Me.Label8 = New System.Windows.Forms.Label
        Me.lblIndex = New System.Windows.Forms.Label
        Me.lblValue = New System.Windows.Forms.Label
        Me.lblDisplay = New System.Windows.Forms.Label
        Me.cboCd_ku3 = New System.Windows.Forms.ComboBox
        Me.SuspendLayout()
        '
        'btnOutput
        '
        Me.btnOutput.Location = New System.Drawing.Point(67, 241)
        Me.btnOutput.Margin = New System.Windows.Forms.Padding(2)
        Me.btnOutput.Name = "btnOutput"
        Me.btnOutput.Size = New System.Drawing.Size(75, 23)
        Me.btnOutput.TabIndex = 2
        Me.btnOutput.UseVisualStyleBackColor = True
        '
        'Label3
        '
        Me.Label3.Location = New System.Drawing.Point(162, 241)
        Me.Label3.Margin = New System.Windows.Forms.Padding(4, 0, 4, 0)
        Me.Label3.Name = "Label3"
        Me.Label3.Size = New System.Drawing.Size(160, 23)
        Me.Label3.TabIndex = 6
        Me.Label3.Text = "デバッグ用　保持データの出力"
        Me.Label3.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'cboCd_ku
        '
        Me.cboCd_ku.FormattingEnabled = True
        Me.cboCd_ku.Location = New System.Drawing.Point(16, 42)
        Me.cboCd_ku.Margin = New System.Windows.Forms.Padding(2)
        Me.cboCd_ku.Name = "cboCd_ku"
        Me.cboCd_ku.Size = New System.Drawing.Size(96, 20)
        Me.cboCd_ku.TabIndex = 7
        '
        'Label1
        '
        Me.Label1.Location = New System.Drawing.Point(14, 16)
        Me.Label1.Margin = New System.Windows.Forms.Padding(4, 0, 4, 0)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(160, 23)
        Me.Label1.TabIndex = 16
        Me.Label1.Text = "データテーブルタイプ"
        Me.Label1.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'cboCd_ku2
        '
        Me.cboCd_ku2.FormattingEnabled = True
        Me.cboCd_ku2.Location = New System.Drawing.Point(116, 41)
        Me.cboCd_ku2.Margin = New System.Windows.Forms.Padding(2)
        Me.cboCd_ku2.Name = "cboCd_ku2"
        Me.cboCd_ku2.Size = New System.Drawing.Size(96, 20)
        Me.cboCd_ku2.TabIndex = 17
        '
        'Button1
        '
        Me.Button1.Location = New System.Drawing.Point(67, 105)
        Me.Button1.Name = "Button1"
        Me.Button1.Size = New System.Drawing.Size(75, 23)
        Me.Button1.TabIndex = 21
        Me.Button1.Text = "Button1"
        Me.Button1.UseVisualStyleBackColor = True
        '
        'Label7
        '
        Me.Label7.AutoSize = True
        Me.Label7.Location = New System.Drawing.Point(162, 110)
        Me.Label7.Margin = New System.Windows.Forms.Padding(4, 0, 4, 0)
        Me.Label7.Name = "Label7"
        Me.Label7.Size = New System.Drawing.Size(63, 12)
        Me.Label7.TabIndex = 22
        Me.Label7.Text = "選択の変更"
        Me.Label7.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'Button2
        '
        Me.Button2.Location = New System.Drawing.Point(67, 142)
        Me.Button2.Name = "Button2"
        Me.Button2.Size = New System.Drawing.Size(75, 23)
        Me.Button2.TabIndex = 23
        Me.Button2.Text = "Button2"
        Me.Button2.UseVisualStyleBackColor = True
        '
        'Label8
        '
        Me.Label8.AutoSize = True
        Me.Label8.Location = New System.Drawing.Point(162, 147)
        Me.Label8.Margin = New System.Windows.Forms.Padding(4, 0, 4, 0)
        Me.Label8.Name = "Label8"
        Me.Label8.Size = New System.Drawing.Size(67, 12)
        Me.Label8.TabIndex = 24
        Me.Label8.Text = "データの取得"
        Me.Label8.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'lblIndex
        '
        Me.lblIndex.Location = New System.Drawing.Point(280, 147)
        Me.lblIndex.Margin = New System.Windows.Forms.Padding(4, 0, 4, 0)
        Me.lblIndex.Name = "lblIndex"
        Me.lblIndex.Size = New System.Drawing.Size(127, 12)
        Me.lblIndex.TabIndex = 25
        Me.lblIndex.Text = "lblIndex"
        Me.lblIndex.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'lblValue
        '
        Me.lblValue.Location = New System.Drawing.Point(280, 170)
        Me.lblValue.Margin = New System.Windows.Forms.Padding(4, 0, 4, 0)
        Me.lblValue.Name = "lblValue"
        Me.lblValue.Size = New System.Drawing.Size(127, 12)
        Me.lblValue.TabIndex = 26
        Me.lblValue.Text = "lblValue"
        Me.lblValue.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'lblDisplay
        '
        Me.lblDisplay.Location = New System.Drawing.Point(280, 195)
        Me.lblDisplay.Margin = New System.Windows.Forms.Padding(4, 0, 4, 0)
        Me.lblDisplay.Name = "lblDisplay"
        Me.lblDisplay.Size = New System.Drawing.Size(127, 12)
        Me.lblDisplay.TabIndex = 27
        Me.lblDisplay.Text = "lblDisplay"
        Me.lblDisplay.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'cboCd_ku3
        '
        Me.cboCd_ku3.FormattingEnabled = True
        Me.cboCd_ku3.Location = New System.Drawing.Point(216, 41)
        Me.cboCd_ku3.Margin = New System.Windows.Forms.Padding(2)
        Me.cboCd_ku3.Name = "cboCd_ku3"
        Me.cboCd_ku3.Size = New System.Drawing.Size(96, 20)
        Me.cboCd_ku3.TabIndex = 28
        '
        'frmCombo
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(704, 416)
        Me.Controls.Add(Me.cboCd_ku3)
        Me.Controls.Add(Me.lblDisplay)
        Me.Controls.Add(Me.lblValue)
        Me.Controls.Add(Me.lblIndex)
        Me.Controls.Add(Me.Label8)
        Me.Controls.Add(Me.Button2)
        Me.Controls.Add(Me.Label7)
        Me.Controls.Add(Me.Button1)
        Me.Controls.Add(Me.cboCd_ku2)
        Me.Controls.Add(Me.Label1)
        Me.Controls.Add(Me.cboCd_ku)
        Me.Controls.Add(Me.Label3)
        Me.Controls.Add(Me.btnOutput)
        Me.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Margin = New System.Windows.Forms.Padding(2, 3, 2, 3)
        Me.Name = "frmCombo"
        Me.Text = "frmCombo"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents btnOutput As System.Windows.Forms.Button
    Friend WithEvents Label3 As System.Windows.Forms.Label
    Friend WithEvents cboCd_ku As System.Windows.Forms.ComboBox
    Friend WithEvents Label1 As System.Windows.Forms.Label
    Friend WithEvents cboCd_ku2 As System.Windows.Forms.ComboBox
    Friend WithEvents Button1 As System.Windows.Forms.Button
    Friend WithEvents Label7 As System.Windows.Forms.Label
    Friend WithEvents Button2 As System.Windows.Forms.Button
    Friend WithEvents Label8 As System.Windows.Forms.Label
    Friend WithEvents lblIndex As System.Windows.Forms.Label
    Friend WithEvents lblValue As System.Windows.Forms.Label
    Friend WithEvents lblDisplay As System.Windows.Forms.Label
    Friend WithEvents cboCd_ku3 As System.Windows.Forms.ComboBox

End Class
