Namespace KForm

    <Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
    Partial Class LoginForm
        Inherits System.Windows.Forms.Form

        ' Windows フォーム デザイナで必要です。
        Private components As System.ComponentModel.IContainer

        ' メモ : 以下のプロシージャは、Windows フォーム デザイナで必要です。
        'Windows フォーム デザイナを使って変更してください。  
        ' コード エディタを使って変更しないでください。
        Friend WithEvents lblFormTitle As System.Windows.Forms.Label
        Friend WithEvents Label1 As System.Windows.Forms.Label
        Friend WithEvents Label2 As System.Windows.Forms.Label
        Friend WithEvents txtAccount As System.Windows.Forms.TextBox
        Friend WithEvents txtPassword As System.Windows.Forms.TextBox
        <System.Diagnostics.DebuggerStepThrough()> Private Sub InitializeComponent()
            Me.lblFormTitle = New System.Windows.Forms.Label
            Me.Label1 = New System.Windows.Forms.Label
            Me.Label2 = New System.Windows.Forms.Label
            Me.txtAccount = New System.Windows.Forms.TextBox
            Me.txtPassword = New System.Windows.Forms.TextBox
            Me.Panel2 = New System.Windows.Forms.Panel
            Me.TableLayoutPanel1 = New System.Windows.Forms.TableLayoutPanel
            Me.OKButton = New System.Windows.Forms.Button
            Me.CancelButton2 = New System.Windows.Forms.Button
            Me.CheckBox1 = New System.Windows.Forms.CheckBox
            Me.LinkLabel1 = New System.Windows.Forms.LinkLabel
            Me.Panel2.SuspendLayout()
            Me.TableLayoutPanel1.SuspendLayout()
            Me.SuspendLayout()
            '
            'lblFormTitle
            '
            Me.lblFormTitle.BackColor = System.Drawing.SystemColors.ControlLight
            Me.lblFormTitle.Dock = System.Windows.Forms.DockStyle.Fill
            Me.lblFormTitle.Font = New System.Drawing.Font("MS UI Gothic", 20.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.lblFormTitle.ForeColor = System.Drawing.Color.Black
            Me.lblFormTitle.Location = New System.Drawing.Point(0, 0)
            Me.lblFormTitle.Name = "lblFormTitle"
            Me.lblFormTitle.Size = New System.Drawing.Size(400, 53)
            Me.lblFormTitle.TabIndex = 0
            Me.lblFormTitle.Text = "ログイン認証"
            Me.lblFormTitle.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
            '
            'Label1
            '
            Me.Label1.AutoSize = True
            Me.Label1.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.Label1.Location = New System.Drawing.Point(33, 77)
            Me.Label1.Name = "Label1"
            Me.Label1.Size = New System.Drawing.Size(99, 12)
            Me.Label1.TabIndex = 2
            Me.Label1.Text = "利用者アカウント"
            '
            'Label2
            '
            Me.Label2.AutoSize = True
            Me.Label2.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.Label2.Location = New System.Drawing.Point(33, 106)
            Me.Label2.Name = "Label2"
            Me.Label2.Size = New System.Drawing.Size(64, 12)
            Me.Label2.TabIndex = 3
            Me.Label2.Text = "パスワード"
            '
            'txtAccount
            '
            Me.txtAccount.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.txtAccount.Location = New System.Drawing.Point(145, 73)
            Me.txtAccount.MaxLength = 25
            Me.txtAccount.Name = "txtAccount"
            Me.txtAccount.Size = New System.Drawing.Size(196, 19)
            Me.txtAccount.TabIndex = 1
            '
            'txtPassword
            '
            Me.txtPassword.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.txtPassword.Location = New System.Drawing.Point(145, 103)
            Me.txtPassword.MaxLength = 25
            Me.txtPassword.Name = "txtPassword"
            Me.txtPassword.Size = New System.Drawing.Size(196, 19)
            Me.txtPassword.TabIndex = 2
            '
            'Panel2
            '
            Me.Panel2.Controls.Add(Me.lblFormTitle)
            Me.Panel2.Dock = System.Windows.Forms.DockStyle.Top
            Me.Panel2.Location = New System.Drawing.Point(0, 0)
            Me.Panel2.Name = "Panel2"
            Me.Panel2.Size = New System.Drawing.Size(400, 53)
            Me.Panel2.TabIndex = 9
            '
            'TableLayoutPanel1
            '
            Me.TableLayoutPanel1.ColumnCount = 4
            Me.TableLayoutPanel1.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 20.0!))
            Me.TableLayoutPanel1.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 30.0!))
            Me.TableLayoutPanel1.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 30.0!))
            Me.TableLayoutPanel1.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 20.0!))
            Me.TableLayoutPanel1.Controls.Add(Me.OKButton, 1, 0)
            Me.TableLayoutPanel1.Controls.Add(Me.CancelButton2, 2, 0)
            Me.TableLayoutPanel1.Dock = System.Windows.Forms.DockStyle.Bottom
            Me.TableLayoutPanel1.Location = New System.Drawing.Point(0, 167)
            Me.TableLayoutPanel1.Name = "TableLayoutPanel1"
            Me.TableLayoutPanel1.RowCount = 1
            Me.TableLayoutPanel1.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 100.0!))
            Me.TableLayoutPanel1.Size = New System.Drawing.Size(400, 51)
            Me.TableLayoutPanel1.TabIndex = 3
            '
            'OKButton
            '
            Me.OKButton.Anchor = System.Windows.Forms.AnchorStyles.None
            Me.OKButton.Location = New System.Drawing.Point(102, 14)
            Me.OKButton.Name = "OKButton"
            Me.OKButton.Size = New System.Drawing.Size(75, 23)
            Me.OKButton.TabIndex = 2
            Me.OKButton.Text = "OK"
            Me.OKButton.UseVisualStyleBackColor = True
            '
            'CancelButton2
            '
            Me.CancelButton2.Anchor = System.Windows.Forms.AnchorStyles.None
            Me.CancelButton2.Location = New System.Drawing.Point(222, 14)
            Me.CancelButton2.Name = "CancelButton2"
            Me.CancelButton2.Size = New System.Drawing.Size(75, 23)
            Me.CancelButton2.TabIndex = 3
            Me.CancelButton2.Text = "キャンセル"
            Me.CancelButton2.UseVisualStyleBackColor = True
            '
            'CheckBox1
            '
            Me.CheckBox1.AutoSize = True
            Me.CheckBox1.BackColor = System.Drawing.SystemColors.Control
            Me.CheckBox1.Checked = True
            Me.CheckBox1.CheckState = System.Windows.Forms.CheckState.Checked
            Me.CheckBox1.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.CheckBox1.Location = New System.Drawing.Point(162, 138)
            Me.CheckBox1.Name = "CheckBox1"
            Me.CheckBox1.Size = New System.Drawing.Size(179, 16)
            Me.CheckBox1.TabIndex = 12
            Me.CheckBox1.TabStop = False
            Me.CheckBox1.Text = "利用者アカウントを保存する"
            Me.CheckBox1.UseVisualStyleBackColor = False
            '
            'LinkLabel1
            '
            Me.LinkLabel1.AutoSize = True
            Me.LinkLabel1.Location = New System.Drawing.Point(45, 141)
            Me.LinkLabel1.Name = "LinkLabel1"
            Me.LinkLabel1.Size = New System.Drawing.Size(86, 12)
            Me.LinkLabel1.TabIndex = 13
            Me.LinkLabel1.TabStop = True
            Me.LinkLabel1.Text = "パスワードの変更"
            '
            'Login
            '
            Me.AutoScaleBaseSize = New System.Drawing.Size(5, 12)
            Me.BackColor = System.Drawing.SystemColors.Control
            Me.ClientSize = New System.Drawing.Size(400, 218)
            Me.Controls.Add(Me.LinkLabel1)
            Me.Controls.Add(Me.CheckBox1)
            Me.Controls.Add(Me.TableLayoutPanel1)
            Me.Controls.Add(Me.Panel2)
            Me.Controls.Add(Me.txtPassword)
            Me.Controls.Add(Me.txtAccount)
            Me.Controls.Add(Me.Label2)
            Me.Controls.Add(Me.Label1)
            Me.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.FormBorderStyle = System.Windows.Forms.FormBorderStyle.FixedSingle
            Me.KeyPreview = True
            Me.MaximizeBox = False
            Me.Name = "Login"
            Me.StartPosition = System.Windows.Forms.FormStartPosition.CenterScreen
            Me.Panel2.ResumeLayout(False)
            Me.TableLayoutPanel1.ResumeLayout(False)
            Me.ResumeLayout(False)
            Me.PerformLayout()

        End Sub
        Friend WithEvents Panel2 As System.Windows.Forms.Panel
        Friend WithEvents TableLayoutPanel1 As System.Windows.Forms.TableLayoutPanel
        Friend WithEvents CheckBox1 As System.Windows.Forms.CheckBox
        Friend WithEvents LinkLabel1 As System.Windows.Forms.LinkLabel
        Friend WithEvents OKButton As System.Windows.Forms.Button
        Friend WithEvents CancelButton2 As System.Windows.Forms.Button

    End Class
End Namespace
