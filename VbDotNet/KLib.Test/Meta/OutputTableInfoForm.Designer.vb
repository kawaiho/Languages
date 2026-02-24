<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class OutputTableInfoForm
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
        Me.lstTable = New System.Windows.Forms.ListBox
        Me.lblAllCount = New System.Windows.Forms.Label
        Me.Label1 = New System.Windows.Forms.Label
        Me.btnOutDirSelect = New System.Windows.Forms.Button
        Me.lblOutDir = New System.Windows.Forms.Label
        Me.Label7 = New System.Windows.Forms.Label
        Me.btnClose = New System.Windows.Forms.Button
        Me.btnRun = New System.Windows.Forms.Button
        Me.lblSelectCount = New System.Windows.Forms.Label
        Me.Label3 = New System.Windows.Forms.Label
        Me.Label2 = New System.Windows.Forms.Label
        Me.SuspendLayout()
        '
        'lstTable
        '
        Me.lstTable.Font = New System.Drawing.Font("MS UI Gothic", 10.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.lstTable.FormattingEnabled = True
        Me.lstTable.Location = New System.Drawing.Point(29, 136)
        Me.lstTable.Name = "lstTable"
        Me.lstTable.SelectionMode = System.Windows.Forms.SelectionMode.MultiExtended
        Me.lstTable.Size = New System.Drawing.Size(276, 238)
        Me.lstTable.TabIndex = 2
        '
        'lblAllCount
        '
        Me.lblAllCount.Font = New System.Drawing.Font("MS UI Gothic", 12.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.lblAllCount.Location = New System.Drawing.Point(222, 380)
        Me.lblAllCount.Name = "lblAllCount"
        Me.lblAllCount.Size = New System.Drawing.Size(59, 19)
        Me.lblAllCount.TabIndex = 3
        Me.lblAllCount.TextAlign = System.Drawing.ContentAlignment.MiddleRight
        '
        'Label1
        '
        Me.Label1.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label1.Location = New System.Drawing.Point(57, 380)
        Me.Label1.Name = "Label1"
        Me.Label1.Size = New System.Drawing.Size(67, 19)
        Me.Label1.TabIndex = 4
        Me.Label1.Text = "選択件数"
        Me.Label1.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'btnOutDirSelect
        '
        Me.btnOutDirSelect.Location = New System.Drawing.Point(147, 23)
        Me.btnOutDirSelect.Name = "btnOutDirSelect"
        Me.btnOutDirSelect.Size = New System.Drawing.Size(75, 23)
        Me.btnOutDirSelect.TabIndex = 27
        Me.btnOutDirSelect.Text = "選択"
        Me.btnOutDirSelect.UseVisualStyleBackColor = True
        '
        'lblOutDir
        '
        Me.lblOutDir.ForeColor = System.Drawing.SystemColors.ActiveCaption
        Me.lblOutDir.Location = New System.Drawing.Point(44, 52)
        Me.lblOutDir.Name = "lblOutDir"
        Me.lblOutDir.Size = New System.Drawing.Size(247, 41)
        Me.lblOutDir.TabIndex = 26
        '
        'Label7
        '
        Me.Label7.ForeColor = System.Drawing.Color.Navy
        Me.Label7.Location = New System.Drawing.Point(42, 25)
        Me.Label7.Name = "Label7"
        Me.Label7.Size = New System.Drawing.Size(99, 18)
        Me.Label7.TabIndex = 25
        Me.Label7.Text = "出力先の指定"
        Me.Label7.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'btnClose
        '
        Me.btnClose.Location = New System.Drawing.Point(181, 422)
        Me.btnClose.Name = "btnClose"
        Me.btnClose.Size = New System.Drawing.Size(75, 23)
        Me.btnClose.TabIndex = 29
        Me.btnClose.Text = "閉じる"
        Me.btnClose.UseVisualStyleBackColor = True
        '
        'btnRun
        '
        Me.btnRun.Location = New System.Drawing.Point(77, 422)
        Me.btnRun.Name = "btnRun"
        Me.btnRun.Size = New System.Drawing.Size(75, 23)
        Me.btnRun.TabIndex = 28
        Me.btnRun.Text = "出力"
        Me.btnRun.UseVisualStyleBackColor = True
        '
        'lblSelectCount
        '
        Me.lblSelectCount.Font = New System.Drawing.Font("MS UI Gothic", 12.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.lblSelectCount.Location = New System.Drawing.Point(130, 380)
        Me.lblSelectCount.Name = "lblSelectCount"
        Me.lblSelectCount.Size = New System.Drawing.Size(59, 19)
        Me.lblSelectCount.TabIndex = 30
        Me.lblSelectCount.TextAlign = System.Drawing.ContentAlignment.MiddleRight
        '
        'Label3
        '
        Me.Label3.Font = New System.Drawing.Font("MS UI Gothic", 9.0!, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.Label3.Location = New System.Drawing.Point(200, 380)
        Me.Label3.Name = "Label3"
        Me.Label3.Size = New System.Drawing.Size(11, 19)
        Me.Label3.TabIndex = 31
        Me.Label3.Text = "/"
        Me.Label3.TextAlign = System.Drawing.ContentAlignment.MiddleRight
        '
        'Label2
        '
        Me.Label2.ForeColor = System.Drawing.Color.Navy
        Me.Label2.Location = New System.Drawing.Point(42, 115)
        Me.Label2.Name = "Label2"
        Me.Label2.Size = New System.Drawing.Size(145, 18)
        Me.Label2.TabIndex = 32
        Me.Label2.Text = "選択して下さい"
        Me.Label2.TextAlign = System.Drawing.ContentAlignment.MiddleLeft
        '
        'OutputTableInfoForm
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(337, 479)
        Me.Controls.Add(Me.Label2)
        Me.Controls.Add(Me.Label3)
        Me.Controls.Add(Me.lblSelectCount)
        Me.Controls.Add(Me.btnClose)
        Me.Controls.Add(Me.btnRun)
        Me.Controls.Add(Me.btnOutDirSelect)
        Me.Controls.Add(Me.lblOutDir)
        Me.Controls.Add(Me.Label7)
        Me.Controls.Add(Me.lstTable)
        Me.Controls.Add(Me.lblAllCount)
        Me.Controls.Add(Me.Label1)
        Me.Name = "OutputTableInfoForm"
        Me.Text = "テーブル定義のCSVファイル出力"
        Me.ResumeLayout(False)

    End Sub
    Friend WithEvents lstTable As System.Windows.Forms.ListBox
    Friend WithEvents lblAllCount As System.Windows.Forms.Label
    Friend WithEvents Label1 As System.Windows.Forms.Label
    Friend WithEvents btnOutDirSelect As System.Windows.Forms.Button
    Friend WithEvents lblOutDir As System.Windows.Forms.Label
    Friend WithEvents Label7 As System.Windows.Forms.Label
    Friend WithEvents btnClose As System.Windows.Forms.Button
    Friend WithEvents btnRun As System.Windows.Forms.Button
    Friend WithEvents lblSelectCount As System.Windows.Forms.Label
    Friend WithEvents Label3 As System.Windows.Forms.Label
    Friend WithEvents Label2 As System.Windows.Forms.Label

End Class
