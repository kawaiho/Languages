<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class CurrencyTextBoxTest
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
        Me.Label1 = New System.Windows.Forms.Label
        Me.Label2 = New System.Windows.Forms.Label
        Me.Label3 = New System.Windows.Forms.Label
        Me.Label4 = New System.Windows.Forms.Label
        Me.Label5 = New System.Windows.Forms.Label
        Me.Label6 = New System.Windows.Forms.Label
        Me.CurrencyTextBox6 = New CurrencyTextBox
        Me.CurrencyTextBox5 = New CurrencyTextBox
        Me.CurrencyTextBox4 = New CurrencyTextBox
        Me.CurrencyTextBox3 = New CurrencyTextBox
        Me.CurrencyTextBox2 = New CurrencyTextBox
        Me.CurrencyTextBox1 = New CurrencyTextBox
        Me.SuspendLayout()
        '
        'Label1
        '
        Me.Label1.AutoSize = True
        Me.Label1.Location = New System.Drawing.Point(174, 91)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(66, 12)
        Me.Label1.TabIndex = 4
        Me.Label1.Text = "マイナス可能"
        '
        'Label2
        '
        Me.Label2.AutoSize = True
        Me.Label2.Location = New System.Drawing.Point(174, 66)
        Me.Label2.Name = "Label2"
        Me.Label2.Size = New System.Drawing.Size(118, 12)
        Me.Label2.TabIndex = 5
        Me.Label2.Text = "設定なしでデフォルトが0"
        '
        'Label3
        '
        Me.Label3.AutoSize = True
        Me.Label3.Location = New System.Drawing.Point(174, 41)
        Me.Label3.Name = "Label3"
        Me.Label3.Size = New System.Drawing.Size(103, 12)
        Me.Label3.TabIndex = 6
        Me.Label3.Text = "設定なし(数字のみ）"
        '
        'Label4
        '
        Me.Label4.AutoSize = True
        Me.Label4.Location = New System.Drawing.Point(174, 116)
        Me.Label4.Name = "Label4"
        Me.Label4.Size = New System.Drawing.Size(53, 12)
        Me.Label4.TabIndex = 7
        Me.Label4.Text = "少数可能"
        '
        'Label5
        '
        Me.Label5.AutoSize = True
        Me.Label5.Location = New System.Drawing.Point(174, 141)
        Me.Label5.Name = "Label5"
        Me.Label5.Size = New System.Drawing.Size(98, 12)
        Me.Label5.TabIndex = 10
        Me.Label5.Text = "マイナス、少数可能"
        '
        'Label6
        '
        Me.Label6.AutoSize = True
        Me.Label6.Location = New System.Drawing.Point(174, 166)
        Me.Label6.Name = "Label6"
        Me.Label6.Size = New System.Drawing.Size(238, 12)
        Me.Label6.TabIndex = 12
        Me.Label6.Text = "マイナス、少数可能、メッセージなし、テキストクリア"
        '
        'CurrencyTextBox6
        '
        Me.CurrencyTextBox6.DefaultZero = False
        Me.CurrencyTextBox6.IsDecimalPoint = False
        Me.CurrencyTextBox6.IsMinus = False
        Me.CurrencyTextBox6.Location = New System.Drawing.Point(43, 163)
        Me.CurrencyTextBox6.Name = "CurrencyTextBox6"
        Me.CurrencyTextBox6.ShowsMessage = True
        Me.CurrencyTextBox6.Size = New System.Drawing.Size(100, 19)
        Me.CurrencyTextBox6.TabIndex = 11
        Me.CurrencyTextBox6.TextAlign = System.Windows.Forms.HorizontalAlignment.Right
        '
        'CurrencyTextBox5
        '
        Me.CurrencyTextBox5.DefaultZero = False
        Me.CurrencyTextBox5.IsDecimalPoint = False
        Me.CurrencyTextBox5.IsMinus = False
        Me.CurrencyTextBox5.Location = New System.Drawing.Point(43, 138)
        Me.CurrencyTextBox5.Name = "CurrencyTextBox5"
        Me.CurrencyTextBox5.ShowsMessage = True
        Me.CurrencyTextBox5.Size = New System.Drawing.Size(100, 19)
        Me.CurrencyTextBox5.TabIndex = 4
        Me.CurrencyTextBox5.TextAlign = System.Windows.Forms.HorizontalAlignment.Right
        '
        'CurrencyTextBox4
        '
        Me.CurrencyTextBox4.DefaultZero = False
        Me.CurrencyTextBox4.IsDecimalPoint = False
        Me.CurrencyTextBox4.IsMinus = False
        Me.CurrencyTextBox4.Location = New System.Drawing.Point(43, 113)
        Me.CurrencyTextBox4.Name = "CurrencyTextBox4"
        Me.CurrencyTextBox4.ShowsMessage = True
        Me.CurrencyTextBox4.Size = New System.Drawing.Size(100, 19)
        Me.CurrencyTextBox4.TabIndex = 3
        Me.CurrencyTextBox4.TextAlign = System.Windows.Forms.HorizontalAlignment.Right
        '
        'CurrencyTextBox3
        '
        Me.CurrencyTextBox3.DefaultZero = False
        Me.CurrencyTextBox3.IsDecimalPoint = False
        Me.CurrencyTextBox3.IsMinus = False
        Me.CurrencyTextBox3.Location = New System.Drawing.Point(43, 88)
        Me.CurrencyTextBox3.Name = "CurrencyTextBox3"
        Me.CurrencyTextBox3.ShowsMessage = True
        Me.CurrencyTextBox3.Size = New System.Drawing.Size(100, 19)
        Me.CurrencyTextBox3.TabIndex = 2
        Me.CurrencyTextBox3.TextAlign = System.Windows.Forms.HorizontalAlignment.Right
        '
        'CurrencyTextBox2
        '
        Me.CurrencyTextBox2.DefaultZero = False
        Me.CurrencyTextBox2.IsDecimalPoint = False
        Me.CurrencyTextBox2.IsMinus = False
        Me.CurrencyTextBox2.Location = New System.Drawing.Point(43, 63)
        Me.CurrencyTextBox2.Name = "CurrencyTextBox2"
        Me.CurrencyTextBox2.ShowsMessage = True
        Me.CurrencyTextBox2.Size = New System.Drawing.Size(100, 19)
        Me.CurrencyTextBox2.TabIndex = 1
        Me.CurrencyTextBox2.TextAlign = System.Windows.Forms.HorizontalAlignment.Right
        '
        'CurrencyTextBox1
        '
        Me.CurrencyTextBox1.DefaultZero = False
        Me.CurrencyTextBox1.IsDecimalPoint = False
        Me.CurrencyTextBox1.IsMinus = False
        Me.CurrencyTextBox1.Location = New System.Drawing.Point(43, 38)
        Me.CurrencyTextBox1.Name = "CurrencyTextBox1"
        Me.CurrencyTextBox1.ShowsMessage = True
        Me.CurrencyTextBox1.Size = New System.Drawing.Size(100, 19)
        Me.CurrencyTextBox1.TabIndex = 0
        Me.CurrencyTextBox1.TextAlign = System.Windows.Forms.HorizontalAlignment.Right
        '
        'frmCurrencyTextBox
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(495, 266)
        Me.Controls.Add(Me.Label6)
        Me.Controls.Add(Me.CurrencyTextBox6)
        Me.Controls.Add(Me.Label5)
        Me.Controls.Add(Me.CurrencyTextBox5)
        Me.Controls.Add(Me.Label4)
        Me.Controls.Add(Me.Label3)
        Me.Controls.Add(Me.Label2)
        Me.Controls.Add(Me.Label1)
        Me.Controls.Add(Me.CurrencyTextBox4)
        Me.Controls.Add(Me.CurrencyTextBox3)
        Me.Controls.Add(Me.CurrencyTextBox2)
        Me.Controls.Add(Me.CurrencyTextBox1)
        Me.Name = "frmCurrencyTextBox"
        Me.Text = "frmCurrencyTextBox"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents CurrencyTextBox1 As CurrencyTextBox
    Friend WithEvents CurrencyTextBox2 As CurrencyTextBox
    Friend WithEvents CurrencyTextBox3 As CurrencyTextBox
    Friend WithEvents CurrencyTextBox4 As CurrencyTextBox
    Friend WithEvents Label1 As System.Windows.Forms.Label
    Friend WithEvents Label2 As System.Windows.Forms.Label
    Friend WithEvents Label3 As System.Windows.Forms.Label
    Friend WithEvents Label4 As System.Windows.Forms.Label
    Friend WithEvents Label5 As System.Windows.Forms.Label
    Friend WithEvents CurrencyTextBox5 As CurrencyTextBox
    Friend WithEvents Label6 As System.Windows.Forms.Label
    Friend WithEvents CurrencyTextBox6 As CurrencyTextBox
End Class
