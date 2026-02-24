Public Class ErrorProviderCustomTest

    Private _UseErrorProvider As InputCheck.CustomErrorProvider

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        _UseErrorProvider = New InputCheck.CustomErrorProvider(Me.ErrorProvider1)

        '■必須チェック
        _UseErrorProvider.CheckHissu(Me.TextBox1)
        _UseErrorProvider.CheckHissu(Me.TextBox2)
        _UseErrorProvider.CheckHissu(Me.CheckBox1, ErrorIconAlignment.MiddleLeft)
        _UseErrorProvider.CheckHissu(Me.ComboBox1, ErrorIconAlignment.MiddleLeft)

        '■妥当性チェック
        _UseErrorProvider.CheckLength(Me.TextBox2, 3)

        If _UseErrorProvider.IsExistError() Then
            Me.lblError.Text = "エラーあり"
            Me.ActiveControl = _UseErrorProvider.GetFirstErrorControl
            Exit Sub
        End If

        'If _UseErrorProvider.IsExistError() Then
        '    Me.lblError.Text = "エラーあり"
        '    Exit Sub
        'End If

        Me.lblError.Text = "エラーなし"

        'デバッグ用
        _UseErrorProvider.ShowMessage()

    End Sub

End Class
