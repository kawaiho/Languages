<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class TextBoxInputCheckTest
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
        Me.txtAlphaH = New System.Windows.Forms.TextBox()
        Me.btnRun1 = New System.Windows.Forms.Button()
        Me.lblErrorMessage = New System.Windows.Forms.Label()
        Me.txtAlphaNum = New System.Windows.Forms.TextBox()
        Me.txtDate = New System.Windows.Forms.TextBox()
        Me.txtDateTime = New System.Windows.Forms.TextBox()
        Me.txtFree = New System.Windows.Forms.TextBox()
        Me.txtNumH = New System.Windows.Forms.TextBox()
        Me.txtNum = New System.Windows.Forms.TextBox()
        Me.txtPost = New System.Windows.Forms.TextBox()
        Me.txtAppoint = New System.Windows.Forms.TextBox()
        Me.btnRun2 = New System.Windows.Forms.Button()
        Me.lblFormatComment = New System.Windows.Forms.Label()
        Me.SuspendLayout()
        '
        'txtAlphaH
        '
        Me.txtAlphaH.Location = New System.Drawing.Point(55, 31)
        Me.txtAlphaH.Name = "txtAlphaH"
        Me.txtAlphaH.Size = New System.Drawing.Size(100, 19)
        Me.txtAlphaH.TabIndex = 0
        '
        'btnRun1
        '
        Me.btnRun1.Location = New System.Drawing.Point(195, 101)
        Me.btnRun1.Name = "btnRun1"
        Me.btnRun1.Size = New System.Drawing.Size(77, 24)
        Me.btnRun1.TabIndex = 4
        Me.btnRun1.Text = "実行"
        Me.btnRun1.UseVisualStyleBackColor = True
        '
        'lblErrorMessage
        '
        Me.lblErrorMessage.Location = New System.Drawing.Point(53, 368)
        Me.lblErrorMessage.Name = "lblErrorMessage"
        Me.lblErrorMessage.Size = New System.Drawing.Size(459, 41)
        Me.lblErrorMessage.TabIndex = 2
        Me.lblErrorMessage.Text = "エラーメッセージ"
        Me.lblErrorMessage.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'txtAlphaNum
        '
        Me.txtAlphaNum.Location = New System.Drawing.Point(55, 56)
        Me.txtAlphaNum.Name = "txtAlphaNum"
        Me.txtAlphaNum.Size = New System.Drawing.Size(100, 19)
        Me.txtAlphaNum.TabIndex = 1
        '
        'txtDate
        '
        Me.txtDate.Location = New System.Drawing.Point(55, 166)
        Me.txtDate.Name = "txtDate"
        Me.txtDate.Size = New System.Drawing.Size(100, 19)
        Me.txtDate.TabIndex = 11
        '
        'txtDateTime
        '
        Me.txtDateTime.Location = New System.Drawing.Point(55, 191)
        Me.txtDateTime.Name = "txtDateTime"
        Me.txtDateTime.Size = New System.Drawing.Size(100, 19)
        Me.txtDateTime.TabIndex = 12
        '
        'txtFree
        '
        Me.txtFree.Location = New System.Drawing.Point(55, 216)
        Me.txtFree.Name = "txtFree"
        Me.txtFree.Size = New System.Drawing.Size(100, 19)
        Me.txtFree.TabIndex = 13
        '
        'txtNumH
        '
        Me.txtNumH.Location = New System.Drawing.Point(55, 81)
        Me.txtNumH.Name = "txtNumH"
        Me.txtNumH.Size = New System.Drawing.Size(100, 19)
        Me.txtNumH.TabIndex = 2
        '
        'txtNum
        '
        Me.txtNum.Location = New System.Drawing.Point(55, 106)
        Me.txtNum.Name = "txtNum"
        Me.txtNum.Size = New System.Drawing.Size(100, 19)
        Me.txtNum.TabIndex = 3
        '
        'txtPost
        '
        Me.txtPost.Location = New System.Drawing.Point(55, 241)
        Me.txtPost.Name = "txtPost"
        Me.txtPost.Size = New System.Drawing.Size(100, 19)
        Me.txtPost.TabIndex = 14
        '
        'txtAppoint
        '
        Me.txtAppoint.Location = New System.Drawing.Point(55, 266)
        Me.txtAppoint.Name = "txtAppoint"
        Me.txtAppoint.Size = New System.Drawing.Size(100, 19)
        Me.txtAppoint.TabIndex = 15
        '
        'btnRun2
        '
        Me.btnRun2.Location = New System.Drawing.Point(195, 261)
        Me.btnRun2.Name = "btnRun2"
        Me.btnRun2.Size = New System.Drawing.Size(77, 24)
        Me.btnRun2.TabIndex = 16
        Me.btnRun2.Text = "実行"
        Me.btnRun2.UseVisualStyleBackColor = True
        '
        'lblFormatComment
        '
        Me.lblFormatComment.Location = New System.Drawing.Point(53, 334)
        Me.lblFormatComment.Name = "lblFormatComment"
        Me.lblFormatComment.Size = New System.Drawing.Size(328, 23)
        Me.lblFormatComment.TabIndex = 17
        Me.lblFormatComment.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'InputCheckTestForm
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(598, 429)
        Me.Controls.Add(Me.lblFormatComment)
        Me.Controls.Add(Me.btnRun2)
        Me.Controls.Add(Me.txtAppoint)
        Me.Controls.Add(Me.txtPost)
        Me.Controls.Add(Me.txtNum)
        Me.Controls.Add(Me.txtNumH)
        Me.Controls.Add(Me.txtFree)
        Me.Controls.Add(Me.txtDateTime)
        Me.Controls.Add(Me.txtDate)
        Me.Controls.Add(Me.txtAlphaNum)
        Me.Controls.Add(Me.lblErrorMessage)
        Me.Controls.Add(Me.btnRun1)
        Me.Controls.Add(Me.txtAlphaH)
        Me.Name = "InputCheckTestForm"
        Me.Text = "InputCheckTestForm"
        Me.ResumeLayout(False)
        Me.PerformLayout()

    End Sub
    Friend WithEvents txtAlphaH As System.Windows.Forms.TextBox
    Friend WithEvents btnRun1 As System.Windows.Forms.Button
    Friend WithEvents lblErrorMessage As System.Windows.Forms.Label
    Friend WithEvents txtAlphaNum As System.Windows.Forms.TextBox
    Friend WithEvents txtDate As System.Windows.Forms.TextBox
    Friend WithEvents txtDateTime As System.Windows.Forms.TextBox
    Friend WithEvents txtFree As System.Windows.Forms.TextBox
    Friend WithEvents txtNumH As System.Windows.Forms.TextBox
    Friend WithEvents txtNum As System.Windows.Forms.TextBox
    Friend WithEvents txtPost As System.Windows.Forms.TextBox
    Friend WithEvents txtAppoint As System.Windows.Forms.TextBox
    Friend WithEvents btnRun2 As System.Windows.Forms.Button
    Friend WithEvents lblFormatComment As System.Windows.Forms.Label
End Class
