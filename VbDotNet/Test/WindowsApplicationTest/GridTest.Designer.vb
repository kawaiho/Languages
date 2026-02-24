<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class GridTestForm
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
        Me.DataGridView1 = New System.Windows.Forms.DataGridView()
        Me.clearButton = New System.Windows.Forms.Button()
        Me.registerButton = New System.Windows.Forms.Button()
        Me.closeButton = New System.Windows.Forms.Button()
        Me.idTextBox = New System.Windows.Forms.TextBox()
        Me.codeTextBox = New System.Windows.Forms.TextBox()
        Me.searchButton = New System.Windows.Forms.Button()
        Me.gridSettingButton = New System.Windows.Forms.Button()
        Me.nameTextBox = New System.Windows.Forms.TextBox()
        Me.checkButton = New System.Windows.Forms.Button()
        Me.headerGroupBox = New System.Windows.Forms.GroupBox()
        Me.bodyGroupBox = New System.Windows.Forms.GroupBox()
        Me.tailGroupBox = New System.Windows.Forms.GroupBox()
        Me.reflectButton = New System.Windows.Forms.Button()
        Me.deleteButton = New System.Windows.Forms.Button()
        Me.undoRowButton = New System.Windows.Forms.Button()
        CType(Me.DataGridView1, System.ComponentModel.ISupportInitialize).BeginInit()
        Me.headerGroupBox.SuspendLayout()
        Me.bodyGroupBox.SuspendLayout()
        Me.tailGroupBox.SuspendLayout()
        Me.SuspendLayout()
        '
        'DataGridView1
        '
        Me.DataGridView1.AllowUserToAddRows = False
        Me.DataGridView1.AllowUserToDeleteRows = False
        Me.DataGridView1.ColumnHeadersHeightSizeMode = System.Windows.Forms.DataGridViewColumnHeadersHeightSizeMode.AutoSize
        Me.DataGridView1.Location = New System.Drawing.Point(15, 43)
        Me.DataGridView1.Name = "DataGridView1"
        Me.DataGridView1.ReadOnly = True
        Me.DataGridView1.RowTemplate.Height = 21
        Me.DataGridView1.Size = New System.Drawing.Size(730, 387)
        Me.DataGridView1.TabIndex = 3
        '
        'clearButton
        '
        Me.clearButton.Location = New System.Drawing.Point(296, 18)
        Me.clearButton.Name = "clearButton"
        Me.clearButton.Size = New System.Drawing.Size(75, 23)
        Me.clearButton.TabIndex = 4
        Me.clearButton.Text = "クリア"
        Me.clearButton.UseVisualStyleBackColor = True
        '
        'registerButton
        '
        Me.registerButton.Location = New System.Drawing.Point(377, 18)
        Me.registerButton.Name = "registerButton"
        Me.registerButton.Size = New System.Drawing.Size(75, 23)
        Me.registerButton.TabIndex = 5
        Me.registerButton.Text = "登録"
        Me.registerButton.UseVisualStyleBackColor = True
        '
        'closeButton
        '
        Me.closeButton.Location = New System.Drawing.Point(458, 18)
        Me.closeButton.Name = "closeButton"
        Me.closeButton.Size = New System.Drawing.Size(75, 23)
        Me.closeButton.TabIndex = 6
        Me.closeButton.Text = "閉じる"
        Me.closeButton.UseVisualStyleBackColor = True
        '
        'idTextBox
        '
        Me.idTextBox.Location = New System.Drawing.Point(15, 18)
        Me.idTextBox.Name = "idTextBox"
        Me.idTextBox.ReadOnly = True
        Me.idTextBox.Size = New System.Drawing.Size(104, 19)
        Me.idTextBox.TabIndex = 1
        Me.idTextBox.TabStop = False
        '
        'codeTextBox
        '
        Me.codeTextBox.Location = New System.Drawing.Point(125, 18)
        Me.codeTextBox.Name = "codeTextBox"
        Me.codeTextBox.Size = New System.Drawing.Size(160, 19)
        Me.codeTextBox.TabIndex = 2
        '
        'searchButton
        '
        Me.searchButton.Location = New System.Drawing.Point(15, 18)
        Me.searchButton.Name = "searchButton"
        Me.searchButton.Size = New System.Drawing.Size(75, 23)
        Me.searchButton.TabIndex = 7
        Me.searchButton.Text = "検索"
        Me.searchButton.UseVisualStyleBackColor = True
        '
        'gridSettingButton
        '
        Me.gridSettingButton.Location = New System.Drawing.Point(769, 91)
        Me.gridSettingButton.Name = "gridSettingButton"
        Me.gridSettingButton.Size = New System.Drawing.Size(100, 23)
        Me.gridSettingButton.TabIndex = 8
        Me.gridSettingButton.Text = "グリッドの設定"
        Me.gridSettingButton.UseVisualStyleBackColor = True
        '
        'nameTextBox
        '
        Me.nameTextBox.Location = New System.Drawing.Point(291, 18)
        Me.nameTextBox.Name = "nameTextBox"
        Me.nameTextBox.Size = New System.Drawing.Size(160, 19)
        Me.nameTextBox.TabIndex = 9
        '
        'checkButton
        '
        Me.checkButton.Location = New System.Drawing.Point(769, 120)
        Me.checkButton.Name = "checkButton"
        Me.checkButton.Size = New System.Drawing.Size(100, 23)
        Me.checkButton.TabIndex = 10
        Me.checkButton.Text = "値の確認"
        Me.checkButton.UseVisualStyleBackColor = True
        '
        'headerGroupBox
        '
        Me.headerGroupBox.Controls.Add(Me.searchButton)
        Me.headerGroupBox.Location = New System.Drawing.Point(12, 3)
        Me.headerGroupBox.Name = "headerGroupBox"
        Me.headerGroupBox.Size = New System.Drawing.Size(856, 68)
        Me.headerGroupBox.TabIndex = 12
        Me.headerGroupBox.TabStop = False
        '
        'bodyGroupBox
        '
        Me.bodyGroupBox.Controls.Add(Me.undoRowButton)
        Me.bodyGroupBox.Controls.Add(Me.deleteButton)
        Me.bodyGroupBox.Controls.Add(Me.reflectButton)
        Me.bodyGroupBox.Controls.Add(Me.DataGridView1)
        Me.bodyGroupBox.Controls.Add(Me.idTextBox)
        Me.bodyGroupBox.Controls.Add(Me.codeTextBox)
        Me.bodyGroupBox.Controls.Add(Me.nameTextBox)
        Me.bodyGroupBox.Location = New System.Drawing.Point(12, 77)
        Me.bodyGroupBox.Name = "bodyGroupBox"
        Me.bodyGroupBox.Size = New System.Drawing.Size(751, 436)
        Me.bodyGroupBox.TabIndex = 13
        Me.bodyGroupBox.TabStop = False
        '
        'tailGroupBox
        '
        Me.tailGroupBox.Controls.Add(Me.closeButton)
        Me.tailGroupBox.Controls.Add(Me.clearButton)
        Me.tailGroupBox.Controls.Add(Me.registerButton)
        Me.tailGroupBox.Location = New System.Drawing.Point(12, 519)
        Me.tailGroupBox.Name = "tailGroupBox"
        Me.tailGroupBox.Size = New System.Drawing.Size(856, 56)
        Me.tailGroupBox.TabIndex = 14
        Me.tailGroupBox.TabStop = False
        '
        'reflectButton
        '
        Me.reflectButton.Location = New System.Drawing.Point(458, 16)
        Me.reflectButton.Name = "reflectButton"
        Me.reflectButton.Size = New System.Drawing.Size(75, 23)
        Me.reflectButton.TabIndex = 7
        Me.reflectButton.Text = "反映"
        Me.reflectButton.UseVisualStyleBackColor = True
        '
        'deleteButton
        '
        Me.deleteButton.Location = New System.Drawing.Point(539, 16)
        Me.deleteButton.Name = "deleteButton"
        Me.deleteButton.Size = New System.Drawing.Size(75, 23)
        Me.deleteButton.TabIndex = 10
        Me.deleteButton.Text = "削除"
        Me.deleteButton.UseVisualStyleBackColor = True
        '
        'undoRowButton
        '
        Me.undoRowButton.Location = New System.Drawing.Point(620, 16)
        Me.undoRowButton.Name = "undoRowButton"
        Me.undoRowButton.Size = New System.Drawing.Size(75, 23)
        Me.undoRowButton.TabIndex = 11
        Me.undoRowButton.Text = "戻す"
        Me.undoRowButton.UseVisualStyleBackColor = True
        '
        'GridTestForm
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(880, 587)
        Me.Controls.Add(Me.tailGroupBox)
        Me.Controls.Add(Me.bodyGroupBox)
        Me.Controls.Add(Me.headerGroupBox)
        Me.Controls.Add(Me.checkButton)
        Me.Controls.Add(Me.gridSettingButton)
        Me.Name = "GridTestForm"
        Me.Text = "GridTest"
        CType(Me.DataGridView1, System.ComponentModel.ISupportInitialize).EndInit()
        Me.headerGroupBox.ResumeLayout(False)
        Me.bodyGroupBox.ResumeLayout(False)
        Me.bodyGroupBox.PerformLayout()
        Me.tailGroupBox.ResumeLayout(False)
        Me.ResumeLayout(False)

    End Sub
    Friend WithEvents DataGridView1 As System.Windows.Forms.DataGridView
    Friend WithEvents clearButton As System.Windows.Forms.Button
    Friend WithEvents registerButton As System.Windows.Forms.Button
    Friend WithEvents closeButton As System.Windows.Forms.Button
    Friend WithEvents idTextBox As System.Windows.Forms.TextBox
    Friend WithEvents codeTextBox As System.Windows.Forms.TextBox
    Friend WithEvents searchButton As System.Windows.Forms.Button
    Friend WithEvents gridSettingButton As System.Windows.Forms.Button
    Friend WithEvents nameTextBox As System.Windows.Forms.TextBox
    Friend WithEvents checkButton As System.Windows.Forms.Button
    Friend WithEvents headerGroupBox As System.Windows.Forms.GroupBox
    Friend WithEvents bodyGroupBox As System.Windows.Forms.GroupBox
    Friend WithEvents tailGroupBox As System.Windows.Forms.GroupBox
    Friend WithEvents reflectButton As System.Windows.Forms.Button
    Friend WithEvents deleteButton As System.Windows.Forms.Button
    Friend WithEvents undoRowButton As System.Windows.Forms.Button
End Class
