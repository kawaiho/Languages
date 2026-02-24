Public Class MultiThreadFormTest

    Dim multiForm As KLib.KDialog.MultiThreadForm = Nothing

#Region "イベント"

    '実行２
    Private Sub RunButton2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles RunButton2.Click

        Me.RunButton.Enabled = False
        multiForm = New KLib.KDialog.MultiThreadForm(KLib.KDialog.MultiThreadForm.使用区分.制御する, 5)
        multiForm.Proc = AddressOf RunMethod2
        multiForm.Show()
        Me.Activate()

    End Sub

    Private Sub RunMethod2()

        For i As Integer = 1 To 5

            If multiForm.status = App.EnumClass.ThreadStatus.Cancel Then
                Exit Sub
            End If

            RunMethod2_sub(i)

        Next

    End Sub

    Private Sub RunMethod2_sub(ByVal i As Integer)

        multiForm.SetValue(i)
        Console.WriteLine("run" & i)
        System.Threading.Thread.Sleep(1000)

    End Sub

    '実行１
    Private Sub RunButton_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles RunButton.Click

        Me.RunButton.Enabled = False
        multiForm = New KLib.KDialog.MultiThreadForm(KLib.KDialog.MultiThreadForm.使用区分.制御しない, 5)
        multiForm.Proc = AddressOf RunMethod
        multiForm.Show()
        Me.Activate()

    End Sub

    Private Sub RunMethod()

        Console.WriteLine("run")
        System.Threading.Thread.Sleep(1000)

    End Sub


    '処理状況確認ボタン
    Private Sub CheckButton_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles CheckButton.Click

        If multiForm Is Nothing Then
            MessageBox.Show("処理が開始されてない")
            Exit Sub
        End If

        Select Case multiForm.status
            Case App.EnumClass.ThreadStatus.NotStart
                MessageBox.Show("処理が開始されてない")
            Case App.EnumClass.ThreadStatus.Progressing
                MessageBox.Show("処理中")
            Case App.EnumClass.ThreadStatus.Complete
                MessageBox.Show("正常終了")
            Case App.EnumClass.ThreadStatus.Cancel
                MessageBox.Show("キャンセル")
            Case App.EnumClass.ThreadStatus.Err
                MessageBox.Show("例外エラー発生" & vbNewLine & multiForm.exErr.Message)
        End Select

    End Sub

    '閉じるボタン
    Private Sub CloseButton_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles CloseButton.Click

        '処理が開始されてない
        If multiForm Is Nothing Then
            Me.Close()
            Exit Sub
        End If

        '処理が実行されて、終了している
        If multiForm.IsDisposed Then
            Me.Close()
            Exit Sub
        End If

        If MessageBox.Show("現在進行中の処理はキャンセルして終了しますか？", "", MessageBoxButtons.YesNo) = Windows.Forms.DialogResult.Yes Then
            Me.Close()
        Else
            Exit Sub
        End If

    End Sub

#End Region

End Class
