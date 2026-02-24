Namespace KDialog
    <Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
    Partial Class dlgPassword_PT2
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
            Me.txtPw = New System.Windows.Forms.TextBox
            Me.TableLayoutPanel1 = New System.Windows.Forms.TableLayoutPanel
            Me.OK_Button = New GraphicalButtonCtrl
            Me.Cancel_Button = New GraphicalButtonCtrl
            Me.lblMsg = New System.Windows.Forms.Label
            Me.TableLayoutPanel1.SuspendLayout()
            Me.SuspendLayout()
            '
            'txtPw
            '
            Me.txtPw.Font = New System.Drawing.Font("MS UI Gothic", 10.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.txtPw.Location = New System.Drawing.Point(41, 24)
            Me.txtPw.Name = "txtPw"
            Me.txtPw.Size = New System.Drawing.Size(146, 21)
            Me.txtPw.TabIndex = 0
            '
            'TableLayoutPanel1
            '
            Me.TableLayoutPanel1.Anchor = CType((System.Windows.Forms.AnchorStyles.Bottom Or System.Windows.Forms.AnchorStyles.Right), System.Windows.Forms.AnchorStyles)
            Me.TableLayoutPanel1.ColumnCount = 2
            Me.TableLayoutPanel1.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 50.0!))
            Me.TableLayoutPanel1.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 50.0!))
            Me.TableLayoutPanel1.Controls.Add(Me.OK_Button, 0, 0)
            Me.TableLayoutPanel1.Controls.Add(Me.Cancel_Button, 1, 0)
            Me.TableLayoutPanel1.Location = New System.Drawing.Point(41, 78)
            Me.TableLayoutPanel1.Name = "TableLayoutPanel1"
            Me.TableLayoutPanel1.RowCount = 1
            Me.TableLayoutPanel1.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 50.0!))
            Me.TableLayoutPanel1.Size = New System.Drawing.Size(146, 33)
            Me.TableLayoutPanel1.TabIndex = 1
            '
            'OK_Button
            '
            Me.OK_Button.AlphaValue = 100
            Me.OK_Button.BackColor = System.Drawing.Color.Transparent
            Me.OK_Button.BorderColor = System.Drawing.Color.Black
            Me.OK_Button.BottomColor = System.Drawing.Color.Gray
            Me.OK_Button.ColorFillMode = GraphicalButtonCtrl.ButtonFillMode.Gradation
            Me.OK_Button.DialogResult = System.Windows.Forms.DialogResult.None
            Me.OK_Button.DrawBorder = True
            Me.OK_Button.DrawLabel = True
            Me.OK_Button.FocusBottomColor = System.Drawing.Color.Gold
            Me.OK_Button.FocusTopColor = System.Drawing.Color.WhiteSmoke
            Me.OK_Button.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.OK_Button.Location = New System.Drawing.Point(4, 3)
            Me.OK_Button.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
            Me.OK_Button.Name = "OK_Button"
            Me.OK_Button.Size = New System.Drawing.Size(65, 26)
            Me.OK_Button.TabIndex = 0
            Me.OK_Button.Text = "OK"
            Me.OK_Button.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
            Me.OK_Button.TopColor = System.Drawing.Color.LightGray
            '
            'Cancel_Button
            '
            Me.Cancel_Button.AlphaValue = 100
            Me.Cancel_Button.BackColor = System.Drawing.Color.Transparent
            Me.Cancel_Button.BorderColor = System.Drawing.Color.Black
            Me.Cancel_Button.BottomColor = System.Drawing.Color.Gray
            Me.Cancel_Button.ColorFillMode = GraphicalButtonCtrl.ButtonFillMode.Gradation
            Me.Cancel_Button.DialogResult = System.Windows.Forms.DialogResult.Cancel
            Me.Cancel_Button.DrawBorder = True
            Me.Cancel_Button.DrawLabel = True
            Me.Cancel_Button.FocusBottomColor = System.Drawing.Color.Gold
            Me.Cancel_Button.FocusTopColor = System.Drawing.Color.WhiteSmoke
            Me.Cancel_Button.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.Cancel_Button.Location = New System.Drawing.Point(77, 3)
            Me.Cancel_Button.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
            Me.Cancel_Button.Name = "Cancel_Button"
            Me.Cancel_Button.Size = New System.Drawing.Size(65, 26)
            Me.Cancel_Button.TabIndex = 1
            Me.Cancel_Button.Text = "キャンセル"
            Me.Cancel_Button.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
            Me.Cancel_Button.TopColor = System.Drawing.Color.LightGray
            '
            'lblMsg
            '
            Me.lblMsg.Font = New System.Drawing.Font("MS UI Gothic", 10.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
            Me.lblMsg.ForeColor = System.Drawing.Color.Red
            Me.lblMsg.Location = New System.Drawing.Point(41, 52)
            Me.lblMsg.Name = "lblMsg"
            Me.lblMsg.Size = New System.Drawing.Size(146, 20)
            Me.lblMsg.TabIndex = 2
            Me.lblMsg.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
            '
            'dlgPassword_PT2
            '
            Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
            Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
            Me.ClientSize = New System.Drawing.Size(229, 123)
            Me.Controls.Add(Me.lblMsg)
            Me.Controls.Add(Me.TableLayoutPanel1)
            Me.Controls.Add(Me.txtPw)
            Me.FormBorderStyle = System.Windows.Forms.FormBorderStyle.FixedDialog
            Me.KeyPreview = True
            Me.MaximizeBox = False
            Me.MinimizeBox = False
            Me.Name = "dlgPassword_PT2"
            Me.ShowInTaskbar = False
            Me.StartPosition = System.Windows.Forms.FormStartPosition.CenterParent
            Me.Text = "パスワードを入力してください"
            Me.TopMost = True
            Me.TableLayoutPanel1.ResumeLayout(False)
            Me.ResumeLayout(False)
            Me.PerformLayout()

        End Sub
        Friend WithEvents txtPw As System.Windows.Forms.TextBox
        Friend WithEvents TableLayoutPanel1 As System.Windows.Forms.TableLayoutPanel
        Friend WithEvents OK_Button As GraphicalButtonCtrl
        Friend WithEvents Cancel_Button As GraphicalButtonCtrl
        Friend WithEvents lblMsg As System.Windows.Forms.Label

    End Class
End Namespace
