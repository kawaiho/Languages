Namespace KDialog
    <Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
    Partial Public Class ProgressForm
        Inherits System.Windows.Forms.Form


        ' Form は、コンポーネント一覧に後処理を実行するために dispose をオーバーライドします。
        Protected Overloads Overrides Sub Dispose(ByVal disposing As Boolean)
            If disposing Then
                If Not (components Is Nothing) Then
                    components.Dispose()
                End If
            End If
            MyBase.Dispose(disposing)
        End Sub

        ' Windows フォーム デザイナで必要です。
        Private components As System.ComponentModel.IContainer

        ' メモ : 以下のプロシージャは、Windows フォーム デザイナで必要です。
        'Windows フォーム デザイナを使って変更してください。  
        ' コード エディタを使って変更しないでください。
        Friend WithEvents messageLabel As System.Windows.Forms.Label
        Friend WithEvents ProgressBar1 As System.Windows.Forms.ProgressBar
        Friend WithEvents Button1 As System.Windows.Forms.Button
        <System.Diagnostics.DebuggerStepThrough()> Private Sub InitializeComponent()
            Me.messageLabel = New System.Windows.Forms.Label
            Me.ProgressBar1 = New System.Windows.Forms.ProgressBar
            Me.Button1 = New System.Windows.Forms.Button
            Me.tlpMain = New System.Windows.Forms.TableLayoutPanel
            Me.pnlMain = New System.Windows.Forms.Panel
            Me.pnlBottom = New System.Windows.Forms.Panel
            Me.tlpMain.SuspendLayout()
            Me.pnlMain.SuspendLayout()
            Me.pnlBottom.SuspendLayout()
            Me.SuspendLayout()
            '
            'messageLabel
            '
            Me.messageLabel.Dock = System.Windows.Forms.DockStyle.Fill
            Me.messageLabel.Location = New System.Drawing.Point(0, 0)
            Me.messageLabel.Margin = New System.Windows.Forms.Padding(0)
            Me.messageLabel.Name = "messageLabel"
            Me.messageLabel.Size = New System.Drawing.Size(314, 52)
            Me.messageLabel.TabIndex = 0
            Me.messageLabel.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
            '
            'ProgressBar1
            '
            Me.ProgressBar1.Location = New System.Drawing.Point(6, 6)
            Me.ProgressBar1.Name = "ProgressBar1"
            Me.ProgressBar1.Size = New System.Drawing.Size(220, 23)
            Me.ProgressBar1.TabIndex = 1
            '
            'Button1
            '
            Me.Button1.Location = New System.Drawing.Point(232, 6)
            Me.Button1.Name = "Button1"
            Me.Button1.Size = New System.Drawing.Size(75, 23)
            Me.Button1.TabIndex = 2
            Me.Button1.Text = "キャンセル"
            '
            'tlpMain
            '
            Me.tlpMain.ColumnCount = 1
            Me.tlpMain.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 100.0!))
            Me.tlpMain.Controls.Add(Me.pnlMain, 0, 0)
            Me.tlpMain.Controls.Add(Me.pnlBottom, 0, 1)
            Me.tlpMain.Dock = System.Windows.Forms.DockStyle.Fill
            Me.tlpMain.Location = New System.Drawing.Point(0, 0)
            Me.tlpMain.Margin = New System.Windows.Forms.Padding(0)
            Me.tlpMain.Name = "tlpMain"
            Me.tlpMain.RowCount = 2
            Me.tlpMain.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 60.0!))
            Me.tlpMain.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 40.0!))
            Me.tlpMain.Size = New System.Drawing.Size(314, 87)
            Me.tlpMain.TabIndex = 3
            '
            'pnlMain
            '
            Me.pnlMain.Controls.Add(Me.messageLabel)
            Me.pnlMain.Dock = System.Windows.Forms.DockStyle.Fill
            Me.pnlMain.Location = New System.Drawing.Point(0, 0)
            Me.pnlMain.Margin = New System.Windows.Forms.Padding(0)
            Me.pnlMain.Name = "pnlMain"
            Me.pnlMain.Size = New System.Drawing.Size(314, 52)
            Me.pnlMain.TabIndex = 0
            '
            'pnlBottom
            '
            Me.pnlBottom.Controls.Add(Me.ProgressBar1)
            Me.pnlBottom.Controls.Add(Me.Button1)
            Me.pnlBottom.Dock = System.Windows.Forms.DockStyle.Fill
            Me.pnlBottom.Location = New System.Drawing.Point(0, 52)
            Me.pnlBottom.Margin = New System.Windows.Forms.Padding(0)
            Me.pnlBottom.Name = "pnlBottom"
            Me.pnlBottom.Size = New System.Drawing.Size(314, 35)
            Me.pnlBottom.TabIndex = 1
            '
            'ProgressForm
            '
            Me.AutoScaleBaseSize = New System.Drawing.Size(5, 12)
            Me.ClientSize = New System.Drawing.Size(314, 87)
            Me.Controls.Add(Me.tlpMain)
            Me.FormBorderStyle = System.Windows.Forms.FormBorderStyle.FixedDialog
            Me.MaximizeBox = False
            Me.MinimizeBox = False
            Me.Name = "ProgressForm"
            Me.Text = "ProgressForm"
            Me.TopMost = True
            Me.tlpMain.ResumeLayout(False)
            Me.pnlMain.ResumeLayout(False)
            Me.pnlBottom.ResumeLayout(False)
            Me.ResumeLayout(False)

        End Sub
        Friend WithEvents tlpMain As System.Windows.Forms.TableLayoutPanel
        Friend WithEvents pnlMain As System.Windows.Forms.Panel
        Friend WithEvents pnlBottom As System.Windows.Forms.Panel

    End Class
End Namespace
