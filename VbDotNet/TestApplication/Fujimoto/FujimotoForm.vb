Public Class FujimotoForm

    Private _Ic As New KLib.InputCheck.TextBoxInputCheck
    Private _IME As New KLib.App.Ime     'IME
    Private preCtr As TextBox

    Private Sub WinAppForm_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        'キーイベントを有効にする
        Me.KeyPreview = True

        ''■MaxLength
        'Me.txtDate.MaxLength = 8

        '■許可する文字
        Me.txtShoriKB.PermitChars = New Char() {"1"c, "2"c, "3"c, "4"c}
        '数値
        Me.txtNum.PermitChars = New Char() {"0"c, "1"c, "2"c, "3"c, "4"c, "5"c, "6"c, "7"c, "8"c, "9"c}
        '半角カナカナ
        Me.txtHanKana.PermitChars = New Char() {"ｱ"c, "ｲ"c, "ｳ"c, "ｴ"c, "ｵ"c, "ｶ"c, "ｷ"c, "ｸ"c, "ｹ"c, "ｺ"c, "ｻ"c, "ｼ"c, "ｽ"c, "ｾ"c, "ｿ"c, "ﾀ"c, "ﾁ"c, "ﾂ"c, "ﾃ"c, "ﾄ"c, "ﾅ"c, "ﾆ"c, "ﾇ"c, "ﾈ"c, "ﾉ"c, "ﾊ"c, "ﾋ"c, "ﾌ"c, "ﾍ"c, "ﾎ"c, "ﾏ"c, "ﾐ"c, "ﾑ"c, "ﾒ"c, "ﾓ"c, "ﾔ"c, "ﾕ"c, "ﾖ"c, "ﾗ"c, "ﾘ"c, "ﾙ"c, "ﾚ"c, "ﾛ"c, "ﾜ"c, "ｦ"c, "ﾝ"c}

        '■IMEの制御
        _IME.Start()

        '全角ひらがな
        AddHandler Me.txtAll.GotFocus, AddressOf _IME.txtHiraganaZen_GotFocus

        '半角カタカナ
        AddHandler Me.txtHanKana.GotFocus, AddressOf _IME.txtFurigana_GotFocus

        '数字・アルファベット
        AddHandler Me.txtShoriKB.GotFocus, AddressOf _IME.txtAlphanumeric_GotFocus
        AddHandler Me.txtCode1.GotFocus, AddressOf _IME.txtAlphanumeric_GotFocus
        AddHandler Me.txtCode2.GotFocus, AddressOf _IME.txtAlphanumeric_GotFocus
        AddHandler Me.txtNum.GotFocus, AddressOf _IME.txtAlphanumeric_GotFocus
        AddHandler Me.txtDate.GotFocus, AddressOf _IME.txtAlphanumeric_GotFocus


        '■入力チェック
        'チェック対象テキストボックスのセット
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtShoriKB, 1, True, KLib.InputCheck.TextBoxInputCheck.Format.appoint, New Char() {"1"c, "2"c, "3"c, "4"c}))
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtCode1, 10, True, KLib.InputCheck.TextBoxInputCheck.Format.appoint, New Char() {"1"c, "2"c, "3"c, "4"c}))
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtCode2, 10, True, KLib.InputCheck.TextBoxInputCheck.Format.appoint, New Char() {"1"c, "2"c, "3"c, "4"c}))
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtCode3, 10, False, KLib.InputCheck.TextBoxInputCheck.Format.free))
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtAll, 5, True, KLib.InputCheck.TextBoxInputCheck.Format.free))
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtNum, 5, True, KLib.InputCheck.TextBoxInputCheck.Format.numericHalf))
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtHanKana, 5, False, KLib.InputCheck.TextBoxInputCheck.Format.free))
        _Ic.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtDate, -1, False, KLib.InputCheck.TextBoxInputCheck.Format.dateF))

        'エラー項目にフォーカスをセットするかどうか      
        _Ic.IsSetFocus = True
        'エラーがあった場合でもチェックを続けるかどうか
        _Ic.IsContinueToCheck = True

        'テキストボックスのバックカラーの設定
        _Ic.DefaultColor = System.Drawing.SystemColors.Window
        _Ic.EssentialErrorColor = Drawing.Color.Yellow
        _Ic.FormatErrorColor = Drawing.Color.Red
        _Ic.LengthErrorColor = Drawing.Color.Red

        '■ファンクション設定
        AddHandler Me.btn01.Click, AddressOf btn01_Click
        AddHandler Me.btn02.Click, AddressOf btn02_Click
        AddHandler Me.btn03.Click, AddressOf btn03_Click

    End Sub

    Private Sub WinAppForm_KeyDown(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyEventArgs) Handles MyBase.KeyDown

        If KLib.Util.FormUtil.Form_KeyDown(Me, e) Then
            Exit Sub
        End If

        Select Case e.KeyCode
            Case Keys.F1
                btn01_Click(sender, e)
            Case Keys.F2
                btn02_Click(sender, e)
            Case Keys.F3
                Select Case True
                    Case Me.ActiveControl Is Me.txtCode1, Me.ActiveControl Is Me.txtCode2
                        btn03_Click(sender, e)
                End Select
        End Select

    End Sub

#Region "F01:終了"

    Private Sub btn01_Click(ByVal sender As System.Object, ByVal e As System.EventArgs)
        Me.Close()
    End Sub

#End Region

#Region "F02:クリア"

    Private Sub btn02_Click(ByVal sender As System.Object, ByVal e As System.EventArgs)
        KLib.Util.ControlUtil.ClearForTextBox(Me, "txt", True)
        Me.ToolStripMsg.Text = "クリアしました"
        Me.ActiveControl = btn02
        Me.txtShoriKB.Focus()
    End Sub

#End Region

#Region "F03:検索"

    Private Sub btn03_Click(ByVal sender As System.Object, ByVal e As System.EventArgs)
        'F3Handler(sender, e, preCtr)
        Dim txtCtr As TextBox
        Dim result As DialogResult
        Dim isClick As Boolean

        If Me.ActiveControl Is btn03 Then
            'クリックされた場合
            txtCtr = preCtr
            isClick = True
        Else
            'ファンクションキー押下の場合
            txtCtr = DirectCast(Me.ActiveControl, TextBox)
            isClick = False
        End If

        Select Case True
            Case txtCtr Is Me.txtCode1
                result = MessageBox.Show(txtCtr.Name, "", MessageBoxButtons.OKCancel)
            Case txtCtr Is Me.txtCode2
                result = MessageBox.Show(txtCtr.Name, "", MessageBoxButtons.OKCancel)
        End Select

        If result = DialogResult.OK Then
            txtCtr.Text = "1"
            If isClick Then
                Me.SelectNextControl(txtCtr, True, True, True, True)
                Me.SelectNextControl(txtCtr, True, True, True, True)
            Else
                Me.SelectNextControl(Me.ActiveControl, True, True, True, True)
            End If
        Else
            If isClick Then
                txtCtr.Focus()
            End If
        End If

    End Sub


#End Region

#Region "Enter & Validating"

    Private Sub txtCode_Enter(ByVal sender As System.Object, ByVal e As System.EventArgs) _
        Handles txtShoriKB.Enter, txtCode1.Enter, txtCode2.Enter, txtCode3.Enter

        SetButtonEnable()

        Select Case True
            Case sender Is txtShoriKB, sender Is txtCode1, sender Is txtCode2, sender Is txtCode3
                Me.btn01.Enabled = True
                Me.btn01.Text = "終了"
                Me.btn02.Enabled = True
                Me.btn02.Text = "クリア"
        End Select

        Select Case True
            Case sender Is txtCode1, sender Is txtCode2
                Me.btn03.Enabled = True
                Me.btn03.Text = "検索"
        End Select

    End Sub

    Private Sub txtCode_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs) _
        Handles txtShoriKB.Validating, txtCode1.Validating, txtCode2.Validating, txtCode3.Validating

        Dim ctr As TextBox = DirectCast(sender, TextBox)
        preCtr = ctr

        If Not ActiveControl.CausesValidation Then
            Exit Sub
        End If

        Dim msg As String

        If Not _Ic.Check(ctr.Name) Then
            msg = _Ic.GetErrorMessage(KLib.InputCheck.TextBoxInputCheck.ErrorMessgeKB.one)
            Me.ToolStripMsg.Text = msg
            Exit Sub
        Else
            Me.ToolStripMsg.Text = ""
        End If

        If ctr Is txtCode3 Then
            If Not _Ic.Check(1) Then
                msg = _Ic.GetErrorMessage(KLib.InputCheck.TextBoxInputCheck.ErrorMessgeKB.one)
                Me.ToolStripMsg.Text = msg
            End If
        End If

    End Sub

#End Region


    Private Sub SetButtonEnable()

        Me.btn01.Enabled = False
        Me.btn02.Enabled = False
        Me.btn03.Enabled = False
        Me.btn04.Enabled = False
        Me.btn05.Enabled = False
        Me.btn06.Enabled = False
        Me.btn07.Enabled = False
        Me.btn08.Enabled = False
        Me.btn09.Enabled = False
        Me.btn10.Enabled = False
        Me.btn11.Enabled = False
        Me.btn12.Enabled = False

    End Sub






#Region "ボタンイベント"

    Private Sub btnRun_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnRun.Click

        Dim msg As String

        If Not _Ic.Check(2) Then
            msg = _Ic.GetErrorMessage(KLib.InputCheck.TextBoxInputCheck.ErrorMessgeKB.one)
            Me.ToolStripMsg.Text = msg
        End If

    End Sub

    Private Sub btnEnd_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnEnd.Click

        btn01_Click(sender, e)

    End Sub



#End Region

End Class