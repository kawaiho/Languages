Public Class ProgressDialogTest

    Private pd_main As KLib.KDialog.ProgressDialog

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        pd_main = New KLib.KDialog.ProgressDialog

        With pd_main

            '以下の設定は任意

            'ダイアログのタイトルを設定()
            .Title = "テスト"
            'プログレスバーの最小値を設定()
            .Minimum = 0
            'プログレスバーの最大値を設定()
            .Maximum = 5
            'プログレスバーの初期値を設定()
            .Value = 0

            '進行状況ダイアログを表示する
            .Show(Me)

            '▼ここに処理したいメソッドを指定する
            Try
                main()

            Catch ex As Exception
                .Canceled = True
                MessageBox.Show("例外が発生しました。" & vbNewLine & ex.Message)

            End Try

            'ダイアログを閉じる
            .Close()

        End With

    End Sub

    '処理したいメソッド
    Private Sub main()

        '処理を開始
        Dim i As Integer

        For i = 1 To 5

            'プログレスバーの値を変更する
            pd_main.Value = i
            'メッセージを変更する
            pd_main.Message = i.ToString() + "番目を処理中..."

            'キャンセルされた時はループを抜ける
            If pd_main.Canceled Then
                Exit For
            End If

            '0.5秒間待機する（本来なら何らかの処理を行う）
            System.Threading.Thread.Sleep(1000)

            'Me.Refresh()

            '以下テスト用
            '①例外エラーを発生させる
            If i = 2 Then
                Throw New Exception
            End If

            '②例外以外のエラーを発生させる
            If i = 6 Then
                Throw New Exception("何かのエラー", Nothing)
            End If

        Next i

    End Sub

End Class
