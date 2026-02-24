Public Class procWaitMsgTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Using w As New KLib.KDialog.procWaitMsg()

            w.Proc = AddressOf Main
            w.ShowDialog()
            w.Close()

            'エラー発生なら
            If w.Exception IsNot Nothing Then
                MessageBox.Show("例外が発生しました。" & vbNewLine & w.Exception.Message)
            End If

        End Using

    End Sub

    'テスト用メソッド
    Private Sub Main()

        Try
            '処理を開始
            For i As Integer = 1 To 5

                Console.WriteLine(i)
                System.Threading.Thread.Sleep(1000)

                '以下、例外を発生させるテスト
                'Dim Writer As New IO.StreamWriter("C:\test\test.txt", True)

                If i = 2 Then
                    Throw New Exception("想定外のエラー")
                End If

            Next

        Catch ex As Exception
            Throw New Exception(KLib.Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
        End Try

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Try
            Main2()

        Catch ex As Exception
            Throw New Exception(KLib.Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
        End Try

    End Sub

    Private Sub Main2()

        Try
            Using w As New KLib.KDialog.procWaitMsg()
                w.Proc = AddressOf Main2_sub
                w.ShowDialog()
                w.Close()

                'エラー発生なら
                If w.Exception IsNot Nothing Then
                    Throw New Exception(KLib.Util.MessageUtil.GetMethodNameMessaage(New StackFrame(True)), w.Exception)
                End If

            End Using

            Dim i As Integer = CType(a / b, Integer)

        Catch ex As Exception
            Throw New Exception(KLib.Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
        End Try

    End Sub

    Public Shared a As Integer = 1
    Public Shared b As Integer = 0

    'テスト用メソッド
    Private Sub Main2_sub()

        Try
            Dim i As Integer = CType(a / b, Integer)

        Catch ex As Exception
            Throw New Exception(KLib.Util.MessageUtil.GetSimpleExceptionMessaage(System.Reflection.MethodBase.GetCurrentMethod()), ex)
        End Try

    End Sub

End Class

