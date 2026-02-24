<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class LogTest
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
        Me.btnAccess = New System.Windows.Forms.Button
        Me.btnInfo = New System.Windows.Forms.Button
        Me.Label8 = New System.Windows.Forms.Label
        Me.Label7 = New System.Windows.Forms.Label
        Me.Label1 = New System.Windows.Forms.Label
        Me.btnEx1 = New System.Windows.Forms.Button
        Me.Label5 = New System.Windows.Forms.Label
        Me.btnEx3 = New System.Windows.Forms.Button
        Me.Button3 = New System.Windows.Forms.Button
        Me.Label3 = New System.Windows.Forms.Label
        Me.Button4 = New System.Windows.Forms.Button
        Me.Label4 = New System.Windows.Forms.Label
        Me.Label2 = New System.Windows.Forms.Label
        Me.btnEx2 = New System.Windows.Forms.Button
        Me.Label6 = New System.Windows.Forms.Label
        Me.btnEx4 = New System.Windows.Forms.Button
        Me.SuspendLayout()
        '
        'btnAccess
        '
        Me.btnAccess.Location = New System.Drawing.Point(29, 217)
        Me.btnAccess.Name = "btnAccess"
        Me.btnAccess.Size = New System.Drawing.Size(46, 28)
        Me.btnAccess.TabIndex = 2
        Me.btnAccess.UseVisualStyleBackColor = True
        '
        'btnInfo
        '
        Me.btnInfo.Location = New System.Drawing.Point(28, 183)
        Me.btnInfo.Name = "btnInfo"
        Me.btnInfo.Size = New System.Drawing.Size(46, 28)
        Me.btnInfo.TabIndex = 4
        Me.btnInfo.UseVisualStyleBackColor = True
        '
        'Label8
        '
        Me.Label8.AutoSize = True
        Me.Label8.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label8.Location = New System.Drawing.Point(105, 225)
        Me.Label8.Name = "Label8"
        Me.Label8.Size = New System.Drawing.Size(65, 12)
        Me.Label8.TabIndex = 12
        Me.Label8.Text = "アクセスログ"
        '
        'Label7
        '
        Me.Label7.AutoSize = True
        Me.Label7.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label7.Location = New System.Drawing.Point(105, 191)
        Me.Label7.Name = "Label7"
        Me.Label7.Size = New System.Drawing.Size(97, 12)
        Me.Label7.TabIndex = 11
        Me.Label7.Text = "デバッグ情報出力"
        '
        'Label1
        '
        Me.Label1.AutoSize = True
        Me.Label1.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label1.Location = New System.Drawing.Point(104, 38)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(136, 12)
        Me.Label1.TabIndex = 9
        Me.Label1.Text = "イベント内での例外エラー"
        '
        'btnEx1
        '
        Me.btnEx1.Location = New System.Drawing.Point(28, 30)
        Me.btnEx1.Name = "btnEx1"
        Me.btnEx1.Size = New System.Drawing.Size(46, 28)
        Me.btnEx1.TabIndex = 8
        Me.btnEx1.UseVisualStyleBackColor = True
        '
        'Label5
        '
        Me.Label5.AutoSize = True
        Me.Label5.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label5.Location = New System.Drawing.Point(106, 106)
        Me.Label5.Name = "Label5"
        Me.Label5.Size = New System.Drawing.Size(207, 12)
        Me.Label5.TabIndex = 6
        Me.Label5.Text = "別のクラスの例外情報ありの例外エラー"
        '
        'btnEx3
        '
        Me.btnEx3.Location = New System.Drawing.Point(28, 98)
        Me.btnEx3.Name = "btnEx3"
        Me.btnEx3.Size = New System.Drawing.Size(46, 28)
        Me.btnEx3.TabIndex = 5
        Me.btnEx3.UseVisualStyleBackColor = True
        '
        'Button3
        '
        Me.Button3.Location = New System.Drawing.Point(29, 276)
        Me.Button3.Name = "Button3"
        Me.Button3.Size = New System.Drawing.Size(46, 28)
        Me.Button3.TabIndex = 9
        Me.Button3.UseVisualStyleBackColor = True
        '
        'Label3
        '
        Me.Label3.AutoSize = True
        Me.Label3.Location = New System.Drawing.Point(105, 284)
        Me.Label3.Name = "Label3"
        Me.Label3.Size = New System.Drawing.Size(275, 12)
        Me.Label3.TabIndex = 10
        Me.Label3.Text = "ファイル名と出力メッセージを指定するだけのシンプルなログ"
        Me.Label3.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'Button4
        '
        Me.Button4.Location = New System.Drawing.Point(29, 313)
        Me.Button4.Name = "Button4"
        Me.Button4.Size = New System.Drawing.Size(46, 28)
        Me.Button4.TabIndex = 11
        Me.Button4.UseVisualStyleBackColor = True
        '
        'Label4
        '
        Me.Label4.AutoSize = True
        Me.Label4.Location = New System.Drawing.Point(106, 321)
        Me.Label4.Name = "Label4"
        Me.Label4.Size = New System.Drawing.Size(59, 12)
        Me.Label4.TabIndex = 12
        Me.Label4.Text = "イベントログ"
        Me.Label4.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'Label2
        '
        Me.Label2.AutoSize = True
        Me.Label2.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label2.Location = New System.Drawing.Point(104, 72)
        Me.Label2.Name = "Label2"
        Me.Label2.Size = New System.Drawing.Size(195, 12)
        Me.Label2.TabIndex = 14
        Me.Label2.Text = "同じクラスの別メソッドでの例外エラー"
        '
        'btnEx2
        '
        Me.btnEx2.Location = New System.Drawing.Point(28, 64)
        Me.btnEx2.Name = "btnEx2"
        Me.btnEx2.Size = New System.Drawing.Size(46, 28)
        Me.btnEx2.TabIndex = 13
        Me.btnEx2.UseVisualStyleBackColor = True
        '
        'Label6
        '
        Me.Label6.AutoSize = True
        Me.Label6.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label6.Location = New System.Drawing.Point(106, 140)
        Me.Label6.Name = "Label6"
        Me.Label6.Size = New System.Drawing.Size(227, 12)
        Me.Label6.TabIndex = 16
        Me.Label6.Text = "メソッド途中で自作例外エラーを発生させる"
        '
        'btnEx4
        '
        Me.btnEx4.Location = New System.Drawing.Point(28, 132)
        Me.btnEx4.Name = "btnEx4"
        Me.btnEx4.Size = New System.Drawing.Size(46, 28)
        Me.btnEx4.TabIndex = 15
        Me.btnEx4.UseVisualStyleBackColor = True
        '
        'frmLog
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(494, 374)
        Me.Controls.Add(Me.Label6)
        Me.Controls.Add(Me.btnEx4)
        Me.Controls.Add(Me.Label2)
        Me.Controls.Add(Me.btnEx2)
        Me.Controls.Add(Me.Label8)
        Me.Controls.Add(Me.Button4)
        Me.Controls.Add(Me.Label7)
        Me.Controls.Add(Me.Label4)
        Me.Controls.Add(Me.Button3)
        Me.Controls.Add(Me.Label1)
        Me.Controls.Add(Me.Label3)
        Me.Controls.Add(Me.btnInfo)
        Me.Controls.Add(Me.Label5)
        Me.Controls.Add(Me.btnEx1)
        Me.Controls.Add(Me.btnAccess)
        Me.Controls.Add(Me.btnEx3)
        Me.Name = "frmLog"
        Me.Text = "Form1"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents btnAccess As System.Windows.Forms.Button
    Friend WithEvents btnInfo As System.Windows.Forms.Button
    Friend WithEvents Button3 As System.Windows.Forms.Button
    Friend WithEvents Label3 As System.Windows.Forms.Label
    Friend WithEvents Button4 As System.Windows.Forms.Button
    Friend WithEvents Label4 As System.Windows.Forms.Label
    Friend WithEvents btnEx3 As System.Windows.Forms.Button
    Friend WithEvents Label5 As System.Windows.Forms.Label
    Friend WithEvents btnEx1 As System.Windows.Forms.Button
    Friend WithEvents Label1 As System.Windows.Forms.Label
    Friend WithEvents Label8 As System.Windows.Forms.Label
    Friend WithEvents Label7 As System.Windows.Forms.Label
    Friend WithEvents Label2 As System.Windows.Forms.Label
    Friend WithEvents btnEx2 As System.Windows.Forms.Button
    Friend WithEvents Label6 As System.Windows.Forms.Label
    Friend WithEvents btnEx4 As System.Windows.Forms.Button

End Class
