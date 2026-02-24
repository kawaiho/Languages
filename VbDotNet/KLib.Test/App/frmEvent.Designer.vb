<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class frmEvent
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
        Me.TextBox1 = New System.Windows.Forms.TextBox
        Me.TextBox2 = New System.Windows.Forms.TextBox
        Me.Label1 = New System.Windows.Forms.Label
        Me.Label2 = New System.Windows.Forms.Label
        Me.会社TextBox = New System.Windows.Forms.TextBox
        Me.会社ComboBox = New System.Windows.Forms.ComboBox
        Me.会社ComboBox2 = New System.Windows.Forms.ComboBox
        Me.会社TextBox2 = New System.Windows.Forms.TextBox
        Me.会社ComboBox3 = New System.Windows.Forms.ComboBox
        Me.会社TextBox3 = New System.Windows.Forms.TextBox
        Me.SuspendLayout()
        '
        'TextBox1
        '
        Me.TextBox1.Location = New System.Drawing.Point(59, 37)
        Me.TextBox1.Name = "TextBox1"
        Me.TextBox1.Size = New System.Drawing.Size(100, 19)
        Me.TextBox1.TabIndex = 0
        '
        'TextBox2
        '
        Me.TextBox2.Location = New System.Drawing.Point(59, 73)
        Me.TextBox2.Name = "TextBox2"
        Me.TextBox2.Size = New System.Drawing.Size(100, 19)
        Me.TextBox2.TabIndex = 1
        '
        'Label1
        '
        Me.Label1.AutoSize = True
        Me.Label1.Location = New System.Drawing.Point(188, 40)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(72, 12)
        Me.Label1.TabIndex = 2
        Me.Label1.Text = "金額TextBox"
        '
        'Label2
        '
        Me.Label2.AutoSize = True
        Me.Label2.Location = New System.Drawing.Point(188, 76)
        Me.Label2.Name = "Label2"
        Me.Label2.Size = New System.Drawing.Size(67, 12)
        Me.Label2.TabIndex = 3
        Me.Label2.Text = "ゼロTextBox"
        '
        '会社TextBox
        '
        Me.会社TextBox.Location = New System.Drawing.Point(59, 131)
        Me.会社TextBox.Name = "会社TextBox"
        Me.会社TextBox.Size = New System.Drawing.Size(100, 19)
        Me.会社TextBox.TabIndex = 4
        '
        '会社ComboBox
        '
        Me.会社ComboBox.FormattingEnabled = True
        Me.会社ComboBox.Location = New System.Drawing.Point(165, 131)
        Me.会社ComboBox.Name = "会社ComboBox"
        Me.会社ComboBox.Size = New System.Drawing.Size(121, 20)
        Me.会社ComboBox.TabIndex = 5
        Me.会社ComboBox.TabStop = False
        '
        '会社ComboBox2
        '
        Me.会社ComboBox2.FormattingEnabled = True
        Me.会社ComboBox2.Location = New System.Drawing.Point(165, 168)
        Me.会社ComboBox2.Name = "会社ComboBox2"
        Me.会社ComboBox2.Size = New System.Drawing.Size(121, 20)
        Me.会社ComboBox2.TabIndex = 7
        Me.会社ComboBox2.TabStop = False
        '
        '会社TextBox2
        '
        Me.会社TextBox2.Location = New System.Drawing.Point(59, 168)
        Me.会社TextBox2.Name = "会社TextBox2"
        Me.会社TextBox2.Size = New System.Drawing.Size(100, 19)
        Me.会社TextBox2.TabIndex = 6
        '
        '会社ComboBox3
        '
        Me.会社ComboBox3.FormattingEnabled = True
        Me.会社ComboBox3.Location = New System.Drawing.Point(165, 205)
        Me.会社ComboBox3.Name = "会社ComboBox3"
        Me.会社ComboBox3.Size = New System.Drawing.Size(121, 20)
        Me.会社ComboBox3.TabIndex = 9
        Me.会社ComboBox3.TabStop = False
        '
        '会社TextBox3
        '
        Me.会社TextBox3.Location = New System.Drawing.Point(59, 205)
        Me.会社TextBox3.Name = "会社TextBox3"
        Me.会社TextBox3.Size = New System.Drawing.Size(100, 19)
        Me.会社TextBox3.TabIndex = 8
        '
        'frmEvent
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(516, 458)
        Me.Controls.Add(Me.会社ComboBox3)
        Me.Controls.Add(Me.会社TextBox3)
        Me.Controls.Add(Me.会社ComboBox2)
        Me.Controls.Add(Me.会社TextBox2)
        Me.Controls.Add(Me.会社ComboBox)
        Me.Controls.Add(Me.会社TextBox)
        Me.Controls.Add(Me.Label2)
        Me.Controls.Add(Me.Label1)
        Me.Controls.Add(Me.TextBox2)
        Me.Controls.Add(Me.TextBox1)
        Me.Name = "frmEvent"
        Me.Text = "frmEvent"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents TextBox1 As System.Windows.Forms.TextBox
    Friend WithEvents TextBox2 As System.Windows.Forms.TextBox
    Friend WithEvents Label1 As System.Windows.Forms.Label
    Friend WithEvents Label2 As System.Windows.Forms.Label
    Friend WithEvents 会社TextBox As System.Windows.Forms.TextBox
    Friend WithEvents 会社ComboBox As System.Windows.Forms.ComboBox
    Friend WithEvents 会社ComboBox2 As System.Windows.Forms.ComboBox
    Friend WithEvents 会社TextBox2 As System.Windows.Forms.TextBox
    Friend WithEvents 会社ComboBox3 As System.Windows.Forms.ComboBox
    Friend WithEvents 会社TextBox3 As System.Windows.Forms.TextBox
End Class
