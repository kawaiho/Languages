Public Class frmCalc

    Private calc As CalcInputCheck
    Private num1 As Integer
    Private num2 As Integer

    Private Sub frmCalc_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        Me.Text = "計算アプリケーション"
        'Me.lblLoginUser.Text = Share.LoginUserNM

    End Sub

    Private Sub btnPlus_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles btnPlus.Click, btnMinus.Click

        '基本入力チェック
        Try
            InputCheck()

        Catch ex As KLib.App.FormCtrCheckException
            For Each ctr As Control In ex.controls
                ctr.BackColor = Color.Red
            Next

            ex.controls(0).Select()
            MessageBox.Show(ex.Message)
            Exit Sub

        Catch ex As Exception
            'MyLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'MyLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub

        End Try


        '計算開始
        calc = New CalcInputCheck
        Dim msg As New List(Of String)

        Try
            Select Case DirectCast(sender, Button).Name
                Case Me.btnPlus.Name
                    Me.lblKekka.Text = calc.Plus(Integer.Parse(Me.txtNum1.Text.ToString), Integer.Parse(Me.txtNum2.Text.ToString)).ToString()
                Case Me.btnMinus.Name
                    Me.lblKekka.Text = calc.Minus(Integer.Parse(Me.txtNum1.Text.ToString), Integer.Parse(Me.txtNum2.Text.ToString)).ToString()
            End Select

        Catch ex As CalcException
            'この画面固有の入力エラーの場合
            msg.Add(ex.Message)
            'MyLib.LogUtil.Log.Output(New StackFrame(True), msg)
            'MyLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Me.txtNum1.Select()
            Exit Sub

        Catch ex As Exception
            '本来の例外エラー発生
            'MyLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'MyLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub

        End Try

    End Sub

    Private Sub InputCheck()

        Dim listCtr As New List(Of Control)

        '必須入力チェック
        Me.txtNum1.BackColor = Color.White
        If Me.txtNum1.Text.ToString.Equals("") Then
            listCtr.Add(Me.txtNum1)
        End If

        Me.txtNum2.BackColor = Color.White
        If Me.txtNum2.Text.ToString.Equals("") Then
            listCtr.Add(Me.txtNum2)
        End If

        If listCtr.Count > 0 Then
            Throw New KLib.App.FormCtrCheckException("必須入力です。", listCtr)
        End If

        '数値入力チェック
        Me.txtNum1.BackColor = Color.White
        If Not Validation.IsNumeric(Me.txtNum1.Text.ToString) Then
            listCtr.Add(Me.txtNum1)
        End If

        Me.txtNum2.BackColor = Color.White
        If Not Validation.IsNumeric(Me.txtNum2.Text.ToString) Then
            listCtr.Add(Me.txtNum2)
        End If

        If listCtr.Count > 0 Then
            Throw New KLib.App.FormCtrCheckException("数字を入力してください。", listCtr)
        End If

    End Sub

End Class

