Public Class TextBoxInputCheckTest

    Private c As New KLib.InputCheck.TextBoxInputCheck


    Private Sub InputCheckTestForm_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        'チェック対象テキストボックスのセット
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtAlphaH, 5, False, KLib.InputCheck.TextBoxInputCheck.Format.alphaHalf))
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtAlphaNum, 5, False, KLib.InputCheck.TextBoxInputCheck.Format.alphaNum))
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtNumH, 5, False, KLib.InputCheck.TextBoxInputCheck.Format.numericHalf))
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(1, Me.txtNum, 5, False, KLib.InputCheck.TextBoxInputCheck.Format.numeric))

        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtDate, -1, False, KLib.InputCheck.TextBoxInputCheck.Format.dateF))
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtDateTime, -1, False, KLib.InputCheck.TextBoxInputCheck.Format.dateTime))
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtFree, 5, False, KLib.InputCheck.TextBoxInputCheck.Format.free))
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtPost, -1, False, KLib.InputCheck.TextBoxInputCheck.Format.post))
        c.AddItem(New KLib.InputCheck.TextBoxInputCheck.Item(2, Me.txtAppoint, 5, False, KLib.InputCheck.TextBoxInputCheck.Format.appoint, New Char() {"a"c, "あ"c, "1"c, "１"c}))

        'エラー項目にフォーカスをセットするかどうか      
        c.IsSetFocus = True
        'エラーがあった場合でもチェックを続けるかどうか
        c.IsContinueToCheck = True

        'テキストボックスのバックカラーの設定
        c.DefaultColor = System.Drawing.SystemColors.Window
        c.EssentialErrorColor = Drawing.Color.Yellow
        c.FormatErrorColor = Drawing.Color.Red
        c.LengthErrorColor = Drawing.Color.Red

    End Sub

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnRun1.Click

        If Not c.Check(1) Then
            Me.lblErrorMessage.Text = c.GetErrorMessage(KLib.InputCheck.TextBoxInputCheck.ErrorMessgeKB.one)
        Else
            Me.lblErrorMessage.Text = "エラーはありません。"
        End If

    End Sub

    Private Sub btnRun2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnRun2.Click

        If Not c.Check(2) Then
            Me.lblErrorMessage.Text = c.GetErrorMessage(KLib.InputCheck.TextBoxInputCheck.ErrorMessgeKB.all)
        Else
            Me.lblErrorMessage.Text = "エラーはありません。"
        End If

    End Sub

    Private Sub txtAlphaH_Enter(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles _
        txtAlphaH.Enter, _
        txtAlphaNum.Enter, _
        txtAppoint.Enter, _
        txtDate.Enter, _
        txtDateTime.Enter, _
        txtFree.Enter, _
        txtNum.Enter, _
        txtNumH.Enter, _
        txtPost.Enter

        Me.lblFormatComment.Text = c.GetFormatComment(DirectCast(sender, TextBox).Name)

    End Sub

    '個々でチェックする場合
    Private Sub txtAlphaH_Validating(ByVal sender As System.Object, ByVal e As System.ComponentModel.CancelEventArgs) Handles txtAlphaH.Validating

        Dim txtBoxCtr As TextBox = DirectCast(sender, TextBox)
        If Not c.Check(txtBoxCtr.Name) Then
            'MessageBox.Show(c.GetErrorMessage(InputCheck.ErrorMessgeKB.all))

            Me.lblErrorMessage.Text = c.GetErrorMessage(KLib.InputCheck.TextBoxInputCheck.ErrorMessgeKB.all)
            'Me.lblErrorMessage.Refresh()
            'txtBoxCtr.Focus()

        Else
            Me.lblErrorMessage.Text = "エラーはありません。"
        End If

    End Sub


End Class