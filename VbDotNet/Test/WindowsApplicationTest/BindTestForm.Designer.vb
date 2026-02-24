<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class BindTestForm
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
        Me.clearButton = New System.Windows.Forms.Button()
        Me.connectIDTextBox = New System.Windows.Forms.TextBox()
        Me.Label1 = New System.Windows.Forms.Label()
        Me.messageLabel = New System.Windows.Forms.Label()
        Me.checkButton = New System.Windows.Forms.Button()
        Me.RegisterButton = New System.Windows.Forms.Button()
        Me.SuspendLayout()
        '
        'clearButton
        '
        Me.clearButton.CausesValidation = False
        Me.clearButton.Location = New System.Drawing.Point(55, 105)
        Me.clearButton.Name = "clearButton"
        Me.clearButton.Size = New System.Drawing.Size(75, 23)
        Me.clearButton.TabIndex = 50
        Me.clearButton.Text = "クリア"
        Me.clearButton.UseVisualStyleBackColor = True
        '
        'connectIDTextBox
        '
        Me.connectIDTextBox.Location = New System.Drawing.Point(51, 38)
        Me.connectIDTextBox.Name = "connectIDTextBox"
        Me.connectIDTextBox.Size = New System.Drawing.Size(100, 19)
        Me.connectIDTextBox.TabIndex = 1
        '
        'Label1
        '
        Me.Label1.AutoSize = True
        Me.Label1.Location = New System.Drawing.Point(53, 178)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(50, 12)
        Me.Label1.TabIndex = 4
        Me.Label1.Text = "メッセージ"
        '
        'messageLabel
        '
        Me.messageLabel.Location = New System.Drawing.Point(120, 173)
        Me.messageLabel.Name = "messageLabel"
        Me.messageLabel.Size = New System.Drawing.Size(264, 23)
        Me.messageLabel.TabIndex = 5
        Me.messageLabel.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'checkButton
        '
        Me.checkButton.CausesValidation = False
        Me.checkButton.Location = New System.Drawing.Point(55, 222)
        Me.checkButton.Name = "checkButton"
        Me.checkButton.Size = New System.Drawing.Size(75, 23)
        Me.checkButton.TabIndex = 60
        Me.checkButton.Text = "確認"
        Me.checkButton.UseVisualStyleBackColor = True
        '
        'RegisterButton
        '
        Me.RegisterButton.CausesValidation = False
        Me.RegisterButton.Location = New System.Drawing.Point(145, 105)
        Me.RegisterButton.Name = "RegisterButton"
        Me.RegisterButton.Size = New System.Drawing.Size(75, 23)
        Me.RegisterButton.TabIndex = 55
        Me.RegisterButton.Text = "登録"
        Me.RegisterButton.UseVisualStyleBackColor = True
        '
        'BindTestForm
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.CausesValidation = False
        Me.ClientSize = New System.Drawing.Size(436, 294)
        Me.Controls.Add(Me.RegisterButton)
        Me.Controls.Add(Me.checkButton)
        Me.Controls.Add(Me.messageLabel)
        Me.Controls.Add(Me.Label1)
        Me.Controls.Add(Me.connectIDTextBox)
        Me.Controls.Add(Me.clearButton)
        Me.Name = "BindTestForm"
        Me.Text = "Form1"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents clearButton As System.Windows.Forms.Button
    Friend WithEvents connectIDTextBox As System.Windows.Forms.TextBox
    Friend WithEvents Label1 As System.Windows.Forms.Label
    Friend WithEvents messageLabel As System.Windows.Forms.Label
    Friend WithEvents checkButton As System.Windows.Forms.Button
    Friend WithEvents RegisterButton As System.Windows.Forms.Button

End Class
