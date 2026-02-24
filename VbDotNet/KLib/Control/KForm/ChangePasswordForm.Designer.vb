Namespace KForm
    <Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
    Partial Class ChangePasswordForm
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
            Me.txtAccount = New System.Windows.Forms.TextBox
            Me.txtNowPW = New System.Windows.Forms.TextBox
            Me.txtNewPW2 = New System.Windows.Forms.TextBox
            Me.txtNewPW = New System.Windows.Forms.TextBox
            Me.TableLayoutPanel1 = New System.Windows.Forms.TableLayoutPanel
            Me.OKButton = New System.Windows.Forms.Button
            Me.CancelButton2 = New System.Windows.Forms.Button
            Me.TableLayoutPanel1.SuspendLayout()
            Me.SuspendLayout()
            '
            'Label1
            '
            Me.Label1.AutoSize = True
            Me.Label1.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.Label1.Location = New System.Drawing.Point(25, 18)
            Me.Label1.Name = "Label1"
            Me.Label1.Size = New System.Drawing.Size(99, 12)
            Me.Label1.TabIndex = 0
            Me.Label1.Text = "利用者アカウント"
            '
            'Label2
            '
            Me.Label2.AutoSize = True
            Me.Label2.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.Label2.Location = New System.Drawing.Point(25, 47)
            Me.Label2.Name = "Label2"
            Me.Label2.Size = New System.Drawing.Size(103, 12)
            Me.Label2.TabIndex = 1
            Me.Label2.Text = "現在のパスワード"
            '
            'Label3
            '
            Me.Label3.AutoSize = True
            Me.Label3.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.Label3.Location = New System.Drawing.Point(25, 76)
            Me.Label3.Name = "Label3"
            Me.Label3.Size = New System.Drawing.Size(99, 12)
            Me.Label3.TabIndex = 2
            Me.Label3.Text = "新しいパスワード"
            '
            'Label4
            '
            Me.Label4.AutoSize = True
            Me.Label4.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.Label4.Location = New System.Drawing.Point(25, 105)
            Me.Label4.Name = "Label4"
            Me.Label4.Size = New System.Drawing.Size(164, 12)
            Me.Label4.TabIndex = 3
            Me.Label4.Text = "新しいパスワードの確認入力"
            '
            'txtAccount
            '
            Me.txtAccount.Location = New System.Drawing.Point(202, 15)
            Me.txtAccount.Name = "txtAccount"
            Me.txtAccount.Size = New System.Drawing.Size(208, 19)
            Me.txtAccount.TabIndex = 0
            '
            'txtNowPW
            '
            Me.txtNowPW.Location = New System.Drawing.Point(202, 43)
            Me.txtNowPW.Name = "txtNowPW"
            Me.txtNowPW.Size = New System.Drawing.Size(208, 19)
            Me.txtNowPW.TabIndex = 1
            '
            'txtNewPW2
            '
            Me.txtNewPW2.Location = New System.Drawing.Point(202, 99)
            Me.txtNewPW2.Name = "txtNewPW2"
            Me.txtNewPW2.Size = New System.Drawing.Size(208, 19)
            Me.txtNewPW2.TabIndex = 3
            '
            'txtNewPW
            '
            Me.txtNewPW.Location = New System.Drawing.Point(202, 71)
            Me.txtNewPW.Name = "txtNewPW"
            Me.txtNewPW.Size = New System.Drawing.Size(208, 19)
            Me.txtNewPW.TabIndex = 2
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
            Me.TableLayoutPanel1.Location = New System.Drawing.Point(0, 133)
            Me.TableLayoutPanel1.Name = "TableLayoutPanel1"
            Me.TableLayoutPanel1.RowCount = 1
            Me.TableLayoutPanel1.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 100.0!))
            Me.TableLayoutPanel1.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Absolute, 20.0!))
            Me.TableLayoutPanel1.Size = New System.Drawing.Size(445, 50)
            Me.TableLayoutPanel1.TabIndex = 6
            '
            'OKButton
            '
            Me.OKButton.Anchor = System.Windows.Forms.AnchorStyles.None
            Me.OKButton.Location = New System.Drawing.Point(118, 13)
            Me.OKButton.Name = "OKButton"
            Me.OKButton.Size = New System.Drawing.Size(75, 23)
            Me.OKButton.TabIndex = 3
            Me.OKButton.Text = "OK"
            Me.OKButton.UseVisualStyleBackColor = True
            '
            'CancelButton2
            '
            Me.CancelButton2.Anchor = System.Windows.Forms.AnchorStyles.None
            Me.CancelButton2.Location = New System.Drawing.Point(251, 13)
            Me.CancelButton2.Name = "CancelButton2"
            Me.CancelButton2.Size = New System.Drawing.Size(75, 23)
            Me.CancelButton2.TabIndex = 4
            Me.CancelButton2.Text = "キャンセル"
            Me.CancelButton2.UseVisualStyleBackColor = True
            '
            'ChangePassword
            '
            Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
            Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
            Me.BackColor = System.Drawing.SystemColors.Control
            Me.ClientSize = New System.Drawing.Size(445, 183)
            Me.Controls.Add(Me.TableLayoutPanel1)
            Me.Controls.Add(Me.txtNewPW2)
            Me.Controls.Add(Me.txtNewPW)
            Me.Controls.Add(Me.txtNowPW)
            Me.Controls.Add(Me.txtAccount)
            Me.Controls.Add(Me.Label4)
            Me.Controls.Add(Me.Label3)
            Me.Controls.Add(Me.Label2)
            Me.Controls.Add(Me.Label1)
            Me.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.KeyPreview = True
            Me.Name = "ChangePassword"
            Me.StartPosition = System.Windows.Forms.FormStartPosition.CenterScreen
            Me.Text = "パスワードの変更"
            Me.TableLayoutPanel1.ResumeLayout(False)
            Me.ResumeLayout(False)
            Me.PerformLayout()

        End Sub
        Friend WithEvents Label1 As System.Windows.Forms.Label
        Friend WithEvents Label2 As System.Windows.Forms.Label
        Friend WithEvents Label3 As System.Windows.Forms.Label
        Friend WithEvents Label4 As System.Windows.Forms.Label
        Friend WithEvents txtAccount As System.Windows.Forms.TextBox
        Friend WithEvents txtNowPW As System.Windows.Forms.TextBox
        Friend WithEvents txtNewPW2 As System.Windows.Forms.TextBox
        Friend WithEvents txtNewPW As System.Windows.Forms.TextBox
        Friend WithEvents TableLayoutPanel1 As System.Windows.Forms.TableLayoutPanel
        Friend WithEvents OKButton As System.Windows.Forms.Button
        Friend WithEvents CancelButton2 As System.Windows.Forms.Button
    End Class
End Namespace
