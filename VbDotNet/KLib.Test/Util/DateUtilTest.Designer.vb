<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class DateUtilTest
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
        Me.Button1 = New System.Windows.Forms.Button
        Me.lbl月末日 = New System.Windows.Forms.Label
        Me.Label2 = New System.Windows.Forms.Label
        Me.Button2 = New System.Windows.Forms.Button
        Me.Label3 = New System.Windows.Forms.Label
        Me.lbl有効 = New System.Windows.Forms.Label
        Me.年月TextBox = New System.Windows.Forms.TextBox
        Me.月末日TextBox = New DateTextBox
        Me.時刻TextBox = New System.Windows.Forms.TextBox
        Me.lbl有効時刻 = New System.Windows.Forms.Label
        Me.Label4 = New System.Windows.Forms.Label
        Me.Button3 = New System.Windows.Forms.Button
        Me.Button4 = New System.Windows.Forms.Button
        Me.Label1 = New System.Windows.Forms.Label
        Me.SuspendLayout()
        '
        'Button1
        '
        Me.Button1.Location = New System.Drawing.Point(226, 52)
        Me.Button1.Name = "Button1"
        Me.Button1.Size = New System.Drawing.Size(75, 23)
        Me.Button1.TabIndex = 1
        Me.Button1.Text = "Button1"
        Me.Button1.UseVisualStyleBackColor = True
        '
        'lbl月末日
        '
        Me.lbl月末日.Location = New System.Drawing.Point(120, 76)
        Me.lbl月末日.Name = "lbl月末日"
        Me.lbl月末日.Size = New System.Drawing.Size(100, 19)
        Me.lbl月末日.TabIndex = 5
        Me.lbl月末日.Text = "Label1"
        '
        'Label2
        '
        Me.Label2.Location = New System.Drawing.Point(86, 32)
        Me.Label2.Name = "Label2"
        Me.Label2.Size = New System.Drawing.Size(100, 19)
        Me.Label2.TabIndex = 6
        Me.Label2.Text = "月末日を取得"
        '
        'Button2
        '
        Me.Button2.Location = New System.Drawing.Point(226, 140)
        Me.Button2.Name = "Button2"
        Me.Button2.Size = New System.Drawing.Size(75, 23)
        Me.Button2.TabIndex = 3
        Me.Button2.Text = "Button2"
        Me.Button2.UseVisualStyleBackColor = True
        '
        'Label3
        '
        Me.Label3.Location = New System.Drawing.Point(86, 120)
        Me.Label3.Name = "Label3"
        Me.Label3.Size = New System.Drawing.Size(149, 19)
        Me.Label3.TabIndex = 8
        Me.Label3.Text = "YYMMが有効な年月かどうか"
        '
        'lbl有効
        '
        Me.lbl有効.Location = New System.Drawing.Point(120, 164)
        Me.lbl有効.Name = "lbl有効"
        Me.lbl有効.Size = New System.Drawing.Size(100, 19)
        Me.lbl有効.TabIndex = 10
        Me.lbl有効.Text = "Label4"
        '
        '年月TextBox
        '
        Me.年月TextBox.Location = New System.Drawing.Point(122, 141)
        Me.年月TextBox.Name = "年月TextBox"
        Me.年月TextBox.Size = New System.Drawing.Size(100, 19)
        Me.年月TextBox.TabIndex = 2
        '
        '月末日TextBox
        '
        Me.月末日TextBox.IsNecessaryInput = False
        Me.月末日TextBox.KbErrorRun = DateTextBox.エラー対処.クリアするのみ
        Me.月末日TextBox.Location = New System.Drawing.Point(120, 54)
        Me.月末日TextBox.MaxLength = 8
        Me.月末日TextBox.Name = "月末日TextBox"
        Me.月末日TextBox.Size = New System.Drawing.Size(100, 19)
        Me.月末日TextBox.SupportsInput = True
        Me.月末日TextBox.TabIndex = 0
        '
        '時刻TextBox
        '
        Me.時刻TextBox.Location = New System.Drawing.Point(122, 225)
        Me.時刻TextBox.Name = "時刻TextBox"
        Me.時刻TextBox.Size = New System.Drawing.Size(100, 19)
        Me.時刻TextBox.TabIndex = 11
        '
        'lbl有効時刻
        '
        Me.lbl有効時刻.Location = New System.Drawing.Point(120, 248)
        Me.lbl有効時刻.Name = "lbl有効時刻"
        Me.lbl有効時刻.Size = New System.Drawing.Size(100, 19)
        Me.lbl有効時刻.TabIndex = 14
        Me.lbl有効時刻.Text = "Label4"
        '
        'Label4
        '
        Me.Label4.Location = New System.Drawing.Point(86, 204)
        Me.Label4.Name = "Label4"
        Me.Label4.Size = New System.Drawing.Size(149, 19)
        Me.Label4.TabIndex = 13
        Me.Label4.Text = "HHMMが有効な時刻かどうか"
        '
        'Button3
        '
        Me.Button3.Location = New System.Drawing.Point(226, 224)
        Me.Button3.Name = "Button3"
        Me.Button3.Size = New System.Drawing.Size(75, 23)
        Me.Button3.TabIndex = 12
        Me.Button3.Text = "Button3"
        Me.Button3.UseVisualStyleBackColor = True
        '
        'Button4
        '
        Me.Button4.Location = New System.Drawing.Point(226, 308)
        Me.Button4.Name = "Button4"
        Me.Button4.Size = New System.Drawing.Size(75, 23)
        Me.Button4.TabIndex = 15
        Me.Button4.Text = "Button4"
        Me.Button4.UseVisualStyleBackColor = True
        '
        'Label1
        '
        Me.Label1.Location = New System.Drawing.Point(86, 308)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(136, 19)
        Me.Label1.TabIndex = 16
        Me.Label1.Text = "和暦を西暦に"
        '
        'frmMyDate
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(405, 387)
        Me.Controls.Add(Me.Label1)
        Me.Controls.Add(Me.Button4)
        Me.Controls.Add(Me.時刻TextBox)
        Me.Controls.Add(Me.lbl有効時刻)
        Me.Controls.Add(Me.Label4)
        Me.Controls.Add(Me.Button3)
        Me.Controls.Add(Me.年月TextBox)
        Me.Controls.Add(Me.lbl有効)
        Me.Controls.Add(Me.Label3)
        Me.Controls.Add(Me.Button2)
        Me.Controls.Add(Me.Label2)
        Me.Controls.Add(Me.lbl月末日)
        Me.Controls.Add(Me.月末日TextBox)
        Me.Controls.Add(Me.Button1)
        Me.Name = "frmMyDate"
        Me.Text = "frmMyDate"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents Button1 As System.Windows.Forms.Button
    Friend WithEvents 月末日TextBox As DateTextBox
    Friend WithEvents lbl月末日 As System.Windows.Forms.Label
    Friend WithEvents Label2 As System.Windows.Forms.Label
    Friend WithEvents Button2 As System.Windows.Forms.Button
    Friend WithEvents Label3 As System.Windows.Forms.Label
    Friend WithEvents lbl有効 As System.Windows.Forms.Label
    Friend WithEvents 年月TextBox As System.Windows.Forms.TextBox
    Friend WithEvents 時刻TextBox As System.Windows.Forms.TextBox
    Friend WithEvents lbl有効時刻 As System.Windows.Forms.Label
    Friend WithEvents Label4 As System.Windows.Forms.Label
    Friend WithEvents Button3 As System.Windows.Forms.Button
    Friend WithEvents Button4 As System.Windows.Forms.Button
    Friend WithEvents Label1 As System.Windows.Forms.Label
End Class
