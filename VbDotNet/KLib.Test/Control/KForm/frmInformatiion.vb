Public Class frmInformatiion

    Private _Con As String = "Server=LT24kaihatsu2;uid=TicketUser;database=ticketTest;pwd=123"
    Private _Db As KLib.DB.SQLSeverUtil
    Dim _Dt As DataTable

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim f As New KLib.KForm.InformationForm

        f.Show()

        '_Db = New MyLib.DBAccess(_Con)

        '_Dt = _Db.GetDataTable("SELECT * FROM 画面情報")
        'DebugUtil.Dw.Out(_Dt)

        'UpdateTable()

        '_Dt = _Db.GetDataTable("SELECT * FROM 画面情報")
        'DebugUtil.Dw.Out(_Dt)

        'Me.Label2.Text = _Dt.Rows(0).Item("テキスト").ToString

    End Sub

    Private Sub UpdateTable()

        Try
            'コネクションを開く
            _Db.StartConnection()

            'トランザクション開始
            _Db.BeginTransaction()

            Dim sbSQL As New System.Text.StringBuilder

            sbSQL.Length = 0

            sbSQL.Append(" UPDATE")
            sbSQL.Append("  画面情報")
            sbSQL.Append(" SET")
            sbSQL.Append("  テキスト = '").Append(Me.Label1.Text).Append("'")
            sbSQL.Append(" WHERE")
            sbSQL.Append("  画面名称 = '").Append("チケット振替").Append("'")

            '実行
            _Db.Update(sbSQL.ToString())

            'コミット
            _Db.CommitTransaction()

        Catch ex As Exception
            'ロールバック
            _Db.RollbackTransaction()
            MessageBox.Show(ex.Message)
        Finally
            'コネクションを閉じる
            _Db.StopConnection()
        End Try

    End Sub

    Private Sub UpdateTable2()

        Try
            Dim sbSQL As New System.Text.StringBuilder

            sbSQL.Length = 0

            sbSQL.Append(" UPDATE")
            sbSQL.Append("  画面情報")
            sbSQL.Append(" SET")
            sbSQL.Append("  テキスト = '").Append(Me.Label1.Text).Append("'")
            sbSQL.Append(" WHERE")
            sbSQL.Append("  画面名称 = ").Append("チケット振替")

            '実行
            _Db.Update(sbSQL.ToString())

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try


    End Sub

End Class