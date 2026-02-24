<Global.Microsoft.VisualBasic.CompilerServices.DesignerGenerated()> _
Partial Class TicketBaseForm
    Inherits Form1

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
        Me.lblTitle = New KLib.GraphicLabelCtrl
        Me.pnlBottom = New System.Windows.Forms.Panel
        Me.tlpBottom = New System.Windows.Forms.TableLayoutPanel
        Me.tlpButton = New System.Windows.Forms.TableLayoutPanel
        Me.btnF01 = New KLib.GraphicalButtonCtrl
        Me.btnF04 = New KLib.GraphicalButtonCtrl
        Me.btnF02 = New KLib.GraphicalButtonCtrl
        Me.btnF03 = New KLib.GraphicalButtonCtrl
        Me.btnF07 = New KLib.GraphicalButtonCtrl
        Me.btnF06 = New KLib.GraphicalButtonCtrl
        Me.btnF08 = New KLib.GraphicalButtonCtrl
        Me.btnF05 = New KLib.GraphicalButtonCtrl
        Me.btnF09 = New KLib.GraphicalButtonCtrl
        Me.btnF10 = New KLib.GraphicalButtonCtrl
        Me.btnF12 = New KLib.GraphicalButtonCtrl
        Me.btnF11 = New KLib.GraphicalButtonCtrl
        Me.tlpFunctionName = New System.Windows.Forms.TableLayoutPanel
        Me.F1Label = New System.Windows.Forms.Label
        Me.F2Label = New System.Windows.Forms.Label
        Me.F3Label = New System.Windows.Forms.Label
        Me.F12Label = New System.Windows.Forms.Label
        Me.F4Label = New System.Windows.Forms.Label
        Me.F5Label = New System.Windows.Forms.Label
        Me.F6Label = New System.Windows.Forms.Label
        Me.F11Label = New System.Windows.Forms.Label
        Me.F7Label = New System.Windows.Forms.Label
        Me.F8Label = New System.Windows.Forms.Label
        Me.F9Label = New System.Windows.Forms.Label
        Me.F10Label = New System.Windows.Forms.Label
        Me.pnlBottom.SuspendLayout()
        Me.tlpBottom.SuspendLayout()
        Me.tlpButton.SuspendLayout()
        Me.tlpFunctionName.SuspendLayout()
        Me.SuspendLayout()
        '
        'lblTitle
        '
        Me.lblTitle.BackColor = System.Drawing.Color.DarkBlue
        Me.lblTitle.BackColor2 = System.Drawing.Color.CornflowerBlue
        Me.lblTitle.BorderStyle = System.Windows.Forms.BorderStyle.Fixed3D
        Me.lblTitle.Dock = System.Windows.Forms.DockStyle.Top
        Me.lblTitle.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 14.25!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.lblTitle.ForeColor = System.Drawing.Color.White
        Me.lblTitle.Location = New System.Drawing.Point(0, 0)
        Me.lblTitle.Margin = New System.Windows.Forms.Padding(0)
        Me.lblTitle.Name = "lblTitle"
        Me.lblTitle.Size = New System.Drawing.Size(1016, 34)
        Me.lblTitle.TabIndex = 1
        Me.lblTitle.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.lblTitle.UseCompatibleTextRendering = True
        '
        'pnlBottom
        '
        Me.pnlBottom.BackColor = System.Drawing.Color.Gainsboro
        Me.pnlBottom.Controls.Add(Me.tlpBottom)
        Me.pnlBottom.Dock = System.Windows.Forms.DockStyle.Bottom
        Me.pnlBottom.Location = New System.Drawing.Point(0, 654)
        Me.pnlBottom.Margin = New System.Windows.Forms.Padding(0)
        Me.pnlBottom.Name = "pnlBottom"
        Me.pnlBottom.Size = New System.Drawing.Size(1016, 70)
        Me.pnlBottom.TabIndex = 2
        '
        'tlpBottom
        '
        Me.tlpBottom.BackColor = System.Drawing.Color.Transparent
        Me.tlpBottom.ColumnCount = 1
        Me.tlpBottom.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 100.0!))
        Me.tlpBottom.Controls.Add(Me.tlpButton, 0, 1)
        Me.tlpBottom.Controls.Add(Me.tlpFunctionName, 0, 0)
        Me.tlpBottom.Dock = System.Windows.Forms.DockStyle.Fill
        Me.tlpBottom.Location = New System.Drawing.Point(0, 0)
        Me.tlpBottom.Margin = New System.Windows.Forms.Padding(0)
        Me.tlpBottom.Name = "tlpBottom"
        Me.tlpBottom.RowCount = 2
        Me.tlpBottom.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Absolute, 18.0!))
        Me.tlpBottom.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Absolute, 52.0!))
        Me.tlpBottom.Size = New System.Drawing.Size(1016, 70)
        Me.tlpBottom.TabIndex = 3
        '
        'tlpButton
        '
        Me.tlpButton.CellBorderStyle = System.Windows.Forms.TableLayoutPanelCellBorderStyle.Inset
        Me.tlpButton.ColumnCount = 14
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 0.9901941!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 0.9901941!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168845!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.16558!))
        Me.tlpButton.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.16558!))
        Me.tlpButton.Controls.Add(Me.btnF01, 0, 0)
        Me.tlpButton.Controls.Add(Me.btnF04, 3, 0)
        Me.tlpButton.Controls.Add(Me.btnF02, 1, 0)
        Me.tlpButton.Controls.Add(Me.btnF03, 2, 0)
        Me.tlpButton.Controls.Add(Me.btnF07, 7, 0)
        Me.tlpButton.Controls.Add(Me.btnF06, 6, 0)
        Me.tlpButton.Controls.Add(Me.btnF08, 8, 0)
        Me.tlpButton.Controls.Add(Me.btnF05, 5, 0)
        Me.tlpButton.Controls.Add(Me.btnF09, 10, 0)
        Me.tlpButton.Controls.Add(Me.btnF10, 11, 0)
        Me.tlpButton.Controls.Add(Me.btnF12, 13, 0)
        Me.tlpButton.Controls.Add(Me.btnF11, 12, 0)
        Me.tlpButton.Dock = System.Windows.Forms.DockStyle.Fill
        Me.tlpButton.Location = New System.Drawing.Point(0, 18)
        Me.tlpButton.Margin = New System.Windows.Forms.Padding(0)
        Me.tlpButton.Name = "tlpButton"
        Me.tlpButton.RowCount = 1
        Me.tlpButton.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 100.0!))
        Me.tlpButton.Size = New System.Drawing.Size(1016, 52)
        Me.tlpButton.TabIndex = 0
        '
        'btnF01
        '
        Me.btnF01.AlphaValue = 100
        Me.btnF01.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF01.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF01.BorderColor = System.Drawing.Color.Black
        Me.btnF01.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF01.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF01.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF01.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF01.DrawBorder = True
        Me.btnF01.DrawLabel = True
        Me.btnF01.Enabled = False
        Me.btnF01.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF01.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF01.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF01.ForeColor = System.Drawing.Color.Black
        Me.btnF01.Location = New System.Drawing.Point(6, 5)
        Me.btnF01.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF01.Name = "btnF01"
        Me.btnF01.Size = New System.Drawing.Size(72, 42)
        Me.btnF01.TabIndex = 400
        Me.btnF01.TabStop = False
        Me.btnF01.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF01.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF04
        '
        Me.btnF04.AlphaValue = 100
        Me.btnF04.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF04.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF04.BorderColor = System.Drawing.Color.Black
        Me.btnF04.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF04.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF04.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF04.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF04.DrawBorder = True
        Me.btnF04.DrawLabel = True
        Me.btnF04.Enabled = False
        Me.btnF04.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF04.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF04.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF04.ForeColor = System.Drawing.Color.Black
        Me.btnF04.Location = New System.Drawing.Point(252, 5)
        Me.btnF04.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF04.Name = "btnF04"
        Me.btnF04.Size = New System.Drawing.Size(72, 42)
        Me.btnF04.TabIndex = 1
        Me.btnF04.TabStop = False
        Me.btnF04.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF04.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF02
        '
        Me.btnF02.AlphaValue = 100
        Me.btnF02.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF02.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF02.BorderColor = System.Drawing.Color.Black
        Me.btnF02.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF02.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF02.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF02.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF02.DrawBorder = True
        Me.btnF02.DrawLabel = True
        Me.btnF02.Enabled = False
        Me.btnF02.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF02.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF02.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF02.ForeColor = System.Drawing.Color.Black
        Me.btnF02.Location = New System.Drawing.Point(88, 5)
        Me.btnF02.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF02.Name = "btnF02"
        Me.btnF02.Size = New System.Drawing.Size(72, 42)
        Me.btnF02.TabIndex = 401
        Me.btnF02.TabStop = False
        Me.btnF02.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF02.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF03
        '
        Me.btnF03.AlphaValue = 100
        Me.btnF03.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF03.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF03.BorderColor = System.Drawing.Color.Black
        Me.btnF03.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF03.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF03.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF03.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF03.DrawBorder = True
        Me.btnF03.DrawLabel = True
        Me.btnF03.Enabled = False
        Me.btnF03.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF03.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF03.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF03.ForeColor = System.Drawing.Color.Black
        Me.btnF03.Location = New System.Drawing.Point(170, 5)
        Me.btnF03.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF03.Name = "btnF03"
        Me.btnF03.Size = New System.Drawing.Size(72, 42)
        Me.btnF03.TabIndex = 0
        Me.btnF03.TabStop = False
        Me.btnF03.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF03.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF07
        '
        Me.btnF07.AlphaValue = 100
        Me.btnF07.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF07.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF07.BorderColor = System.Drawing.Color.Black
        Me.btnF07.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF07.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF07.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF07.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF07.DrawBorder = True
        Me.btnF07.DrawLabel = True
        Me.btnF07.Enabled = False
        Me.btnF07.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF07.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF07.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF07.ForeColor = System.Drawing.Color.Black
        Me.btnF07.Location = New System.Drawing.Point(509, 5)
        Me.btnF07.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF07.Name = "btnF07"
        Me.btnF07.Size = New System.Drawing.Size(72, 42)
        Me.btnF07.TabIndex = 4
        Me.btnF07.TabStop = False
        Me.btnF07.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF07.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF06
        '
        Me.btnF06.AlphaValue = 100
        Me.btnF06.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF06.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF06.BorderColor = System.Drawing.Color.Black
        Me.btnF06.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF06.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF06.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF06.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF06.DrawBorder = True
        Me.btnF06.DrawLabel = True
        Me.btnF06.Enabled = False
        Me.btnF06.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF06.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF06.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF06.ForeColor = System.Drawing.Color.Black
        Me.btnF06.Location = New System.Drawing.Point(427, 5)
        Me.btnF06.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF06.Name = "btnF06"
        Me.btnF06.Size = New System.Drawing.Size(72, 42)
        Me.btnF06.TabIndex = 3
        Me.btnF06.TabStop = False
        Me.btnF06.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF06.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF08
        '
        Me.btnF08.AlphaValue = 100
        Me.btnF08.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF08.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF08.BorderColor = System.Drawing.Color.Black
        Me.btnF08.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF08.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF08.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF08.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF08.DrawBorder = True
        Me.btnF08.DrawLabel = True
        Me.btnF08.Enabled = False
        Me.btnF08.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF08.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF08.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF08.ForeColor = System.Drawing.Color.Black
        Me.btnF08.Location = New System.Drawing.Point(591, 5)
        Me.btnF08.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF08.Name = "btnF08"
        Me.btnF08.Size = New System.Drawing.Size(72, 42)
        Me.btnF08.TabIndex = 5
        Me.btnF08.TabStop = False
        Me.btnF08.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF08.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF05
        '
        Me.btnF05.AlphaValue = 100
        Me.btnF05.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF05.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF05.BorderColor = System.Drawing.Color.Black
        Me.btnF05.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF05.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF05.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF05.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF05.DrawBorder = True
        Me.btnF05.DrawLabel = True
        Me.btnF05.Enabled = False
        Me.btnF05.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF05.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF05.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF05.ForeColor = System.Drawing.Color.Black
        Me.btnF05.Location = New System.Drawing.Point(345, 5)
        Me.btnF05.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF05.Name = "btnF05"
        Me.btnF05.Size = New System.Drawing.Size(72, 42)
        Me.btnF05.TabIndex = 2
        Me.btnF05.TabStop = False
        Me.btnF05.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF05.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF09
        '
        Me.btnF09.AlphaValue = 100
        Me.btnF09.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF09.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF09.BorderColor = System.Drawing.Color.Black
        Me.btnF09.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF09.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF09.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF09.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF09.DrawBorder = True
        Me.btnF09.DrawLabel = True
        Me.btnF09.Enabled = False
        Me.btnF09.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF09.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF09.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF09.ForeColor = System.Drawing.Color.Black
        Me.btnF09.Location = New System.Drawing.Point(684, 5)
        Me.btnF09.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF09.Name = "btnF09"
        Me.btnF09.Size = New System.Drawing.Size(72, 42)
        Me.btnF09.TabIndex = 402
        Me.btnF09.TabStop = False
        Me.btnF09.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF09.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF10
        '
        Me.btnF10.AlphaValue = 100
        Me.btnF10.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF10.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF10.BorderColor = System.Drawing.Color.Black
        Me.btnF10.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF10.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF10.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF10.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF10.DrawBorder = True
        Me.btnF10.DrawLabel = True
        Me.btnF10.Enabled = False
        Me.btnF10.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF10.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF10.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF10.ForeColor = System.Drawing.Color.Black
        Me.btnF10.Location = New System.Drawing.Point(766, 5)
        Me.btnF10.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF10.Name = "btnF10"
        Me.btnF10.Size = New System.Drawing.Size(72, 42)
        Me.btnF10.TabIndex = 403
        Me.btnF10.TabStop = False
        Me.btnF10.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF10.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF12
        '
        Me.btnF12.AlphaValue = 100
        Me.btnF12.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF12.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF12.BorderColor = System.Drawing.Color.Black
        Me.btnF12.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF12.CausesValidation = False
        Me.btnF12.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF12.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF12.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF12.DrawBorder = True
        Me.btnF12.DrawLabel = True
        Me.btnF12.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF12.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF12.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF12.ForeColor = System.Drawing.Color.Black
        Me.btnF12.Location = New System.Drawing.Point(930, 5)
        Me.btnF12.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF12.Name = "btnF12"
        Me.btnF12.Size = New System.Drawing.Size(80, 42)
        Me.btnF12.TabIndex = 7
        Me.btnF12.TabStop = False
        Me.btnF12.Text = "閉じる"
        Me.btnF12.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF12.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'btnF11
        '
        Me.btnF11.AlphaValue = 100
        Me.btnF11.AutoValidate = System.Windows.Forms.AutoValidate.EnablePreventFocusChange
        Me.btnF11.BackColor = System.Drawing.Color.FromArgb(CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer), CType(CType(224, Byte), Integer))
        Me.btnF11.BorderColor = System.Drawing.Color.Black
        Me.btnF11.BottomColor = System.Drawing.Color.DarkGray
        Me.btnF11.CausesValidation = False
        Me.btnF11.ColorFillMode = KLib.GraphicalButtonCtrl.ButtonFillMode.Gradation
        Me.btnF11.DialogResult = System.Windows.Forms.DialogResult.None
        Me.btnF11.Dock = System.Windows.Forms.DockStyle.Fill
        Me.btnF11.DrawBorder = True
        Me.btnF11.DrawLabel = True
        Me.btnF11.FocusBottomColor = System.Drawing.Color.Gold
        Me.btnF11.FocusTopColor = System.Drawing.Color.WhiteSmoke
        Me.btnF11.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.btnF11.ForeColor = System.Drawing.Color.Black
        Me.btnF11.Location = New System.Drawing.Point(848, 5)
        Me.btnF11.Margin = New System.Windows.Forms.Padding(4, 3, 4, 3)
        Me.btnF11.Name = "btnF11"
        Me.btnF11.Size = New System.Drawing.Size(72, 42)
        Me.btnF11.TabIndex = 6
        Me.btnF11.TabStop = False
        Me.btnF11.Text = "全てクリア"
        Me.btnF11.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        Me.btnF11.TopColor = System.Drawing.Color.WhiteSmoke
        '
        'tlpFunctionName
        '
        Me.tlpFunctionName.CellBorderStyle = System.Windows.Forms.TableLayoutPanelCellBorderStyle.Inset
        Me.tlpFunctionName.ColumnCount = 14
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 0.990002!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 0.990002!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.168878!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.16561!))
        Me.tlpFunctionName.ColumnStyles.Add(New System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 8.16561!))
        Me.tlpFunctionName.Controls.Add(Me.F1Label, 0, 0)
        Me.tlpFunctionName.Controls.Add(Me.F2Label, 1, 0)
        Me.tlpFunctionName.Controls.Add(Me.F3Label, 2, 0)
        Me.tlpFunctionName.Controls.Add(Me.F12Label, 13, 0)
        Me.tlpFunctionName.Controls.Add(Me.F4Label, 3, 0)
        Me.tlpFunctionName.Controls.Add(Me.F5Label, 5, 0)
        Me.tlpFunctionName.Controls.Add(Me.F6Label, 6, 0)
        Me.tlpFunctionName.Controls.Add(Me.F11Label, 12, 0)
        Me.tlpFunctionName.Controls.Add(Me.F7Label, 7, 0)
        Me.tlpFunctionName.Controls.Add(Me.F8Label, 8, 0)
        Me.tlpFunctionName.Controls.Add(Me.F9Label, 10, 0)
        Me.tlpFunctionName.Controls.Add(Me.F10Label, 11, 0)
        Me.tlpFunctionName.Dock = System.Windows.Forms.DockStyle.Fill
        Me.tlpFunctionName.Location = New System.Drawing.Point(0, 0)
        Me.tlpFunctionName.Margin = New System.Windows.Forms.Padding(0)
        Me.tlpFunctionName.Name = "tlpFunctionName"
        Me.tlpFunctionName.RowCount = 1
        Me.tlpFunctionName.RowStyles.Add(New System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 100.0!))
        Me.tlpFunctionName.Size = New System.Drawing.Size(1016, 18)
        Me.tlpFunctionName.TabIndex = 443
        '
        'F1Label
        '
        Me.F1Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F1Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F1Label.Location = New System.Drawing.Point(5, 2)
        Me.F1Label.Name = "F1Label"
        Me.F1Label.Size = New System.Drawing.Size(74, 14)
        Me.F1Label.TabIndex = 0
        Me.F1Label.Text = "F1"
        Me.F1Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F2Label
        '
        Me.F2Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F2Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F2Label.Location = New System.Drawing.Point(87, 2)
        Me.F2Label.Name = "F2Label"
        Me.F2Label.Size = New System.Drawing.Size(74, 14)
        Me.F2Label.TabIndex = 1
        Me.F2Label.Text = "F2"
        Me.F2Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F3Label
        '
        Me.F3Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F3Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F3Label.Location = New System.Drawing.Point(169, 2)
        Me.F3Label.Name = "F3Label"
        Me.F3Label.Size = New System.Drawing.Size(74, 14)
        Me.F3Label.TabIndex = 2
        Me.F3Label.Text = "F3"
        Me.F3Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F12Label
        '
        Me.F12Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F12Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F12Label.Location = New System.Drawing.Point(929, 2)
        Me.F12Label.Name = "F12Label"
        Me.F12Label.Size = New System.Drawing.Size(82, 14)
        Me.F12Label.TabIndex = 403
        Me.F12Label.Text = "F12"
        Me.F12Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F4Label
        '
        Me.F4Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F4Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F4Label.Location = New System.Drawing.Point(251, 2)
        Me.F4Label.Name = "F4Label"
        Me.F4Label.Size = New System.Drawing.Size(74, 14)
        Me.F4Label.TabIndex = 3
        Me.F4Label.Text = "F4"
        Me.F4Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F5Label
        '
        Me.F5Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F5Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F5Label.Location = New System.Drawing.Point(344, 2)
        Me.F5Label.Name = "F5Label"
        Me.F5Label.Size = New System.Drawing.Size(74, 14)
        Me.F5Label.TabIndex = 4
        Me.F5Label.Text = "F5"
        Me.F5Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F6Label
        '
        Me.F6Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F6Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F6Label.Location = New System.Drawing.Point(426, 2)
        Me.F6Label.Name = "F6Label"
        Me.F6Label.Size = New System.Drawing.Size(74, 14)
        Me.F6Label.TabIndex = 5
        Me.F6Label.Text = "F6"
        Me.F6Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F11Label
        '
        Me.F11Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F11Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F11Label.Location = New System.Drawing.Point(847, 2)
        Me.F11Label.Name = "F11Label"
        Me.F11Label.Size = New System.Drawing.Size(74, 14)
        Me.F11Label.TabIndex = 402
        Me.F11Label.Text = "F11"
        Me.F11Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F7Label
        '
        Me.F7Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F7Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F7Label.Location = New System.Drawing.Point(508, 2)
        Me.F7Label.Name = "F7Label"
        Me.F7Label.Size = New System.Drawing.Size(74, 14)
        Me.F7Label.TabIndex = 6
        Me.F7Label.Text = "F7"
        Me.F7Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F8Label
        '
        Me.F8Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F8Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F8Label.Location = New System.Drawing.Point(590, 2)
        Me.F8Label.Name = "F8Label"
        Me.F8Label.Size = New System.Drawing.Size(74, 14)
        Me.F8Label.TabIndex = 7
        Me.F8Label.Text = "F8"
        Me.F8Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F9Label
        '
        Me.F9Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F9Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F9Label.Location = New System.Drawing.Point(683, 2)
        Me.F9Label.Name = "F9Label"
        Me.F9Label.Size = New System.Drawing.Size(74, 14)
        Me.F9Label.TabIndex = 400
        Me.F9Label.Text = "F9"
        Me.F9Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'F10Label
        '
        Me.F10Label.Dock = System.Windows.Forms.DockStyle.Fill
        Me.F10Label.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, CType(128, Byte))
        Me.F10Label.Location = New System.Drawing.Point(765, 2)
        Me.F10Label.Name = "F10Label"
        Me.F10Label.Size = New System.Drawing.Size(74, 14)
        Me.F10Label.TabIndex = 401
        Me.F10Label.Text = "F10"
        Me.F10Label.TextAlign = System.Drawing.ContentAlignment.MiddleCenter
        '
        'TicketBaseForm
        '
        Me.AutoScaleDimensions = New System.Drawing.SizeF(6.0!, 12.0!)
        Me.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font
        Me.ClientSize = New System.Drawing.Size(1016, 743)
        Me.ControlBox = False
        Me.Controls.Add(Me.lblTitle)
        Me.Controls.Add(Me.pnlBottom)
        Me.Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!)
        Me.KeyPreview = True
        Me.Name = "TicketBaseForm"
        Me.Text = ""
        Me.Controls.SetChildIndex(Me.pnlBottom, 0)
        Me.Controls.SetChildIndex(Me.lblTitle, 0)
        Me.pnlBottom.ResumeLayout(False)
        Me.tlpBottom.ResumeLayout(False)
        Me.tlpButton.ResumeLayout(False)
        Me.tlpFunctionName.ResumeLayout(False)
        Me.ResumeLayout(False)

    End Sub
    Friend WithEvents lblTitle As KLib.GraphicLabelCtrl
    Friend WithEvents pnlBottom As System.Windows.Forms.Panel
    Friend WithEvents tlpFunctionName As System.Windows.Forms.TableLayoutPanel
    Friend WithEvents F8Label As System.Windows.Forms.Label
    Friend WithEvents F7Label As System.Windows.Forms.Label
    Friend WithEvents F6Label As System.Windows.Forms.Label
    Friend WithEvents F5Label As System.Windows.Forms.Label
    Friend WithEvents F4Label As System.Windows.Forms.Label
    Friend WithEvents F3Label As System.Windows.Forms.Label
    Friend WithEvents F2Label As System.Windows.Forms.Label
    Friend WithEvents F1Label As System.Windows.Forms.Label
    Friend WithEvents tlpButton As System.Windows.Forms.TableLayoutPanel
    Friend WithEvents btnF08 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF07 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF12 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF11 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF04 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF03 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF06 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF05 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF01 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF02 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF10 As KLib.GraphicalButtonCtrl
    Friend WithEvents btnF09 As KLib.GraphicalButtonCtrl
    Friend WithEvents F12Label As System.Windows.Forms.Label
    Friend WithEvents F11Label As System.Windows.Forms.Label
    Friend WithEvents F10Label As System.Windows.Forms.Label
    Friend WithEvents F9Label As System.Windows.Forms.Label
    Friend WithEvents tlpBottom As System.Windows.Forms.TableLayoutPanel
End Class
