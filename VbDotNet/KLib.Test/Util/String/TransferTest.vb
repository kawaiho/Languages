Public Class frmTransferData

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            Dim tra As New KLib.Util.String.TransferData

            Dim sho As Short = Nothing
            Dim int As Integer = Nothing
            Dim lng As Long = Nothing
            Dim str As String = String.Empty
            Dim myDate As Date = Nothing

            Dim dbNull As DBNull = Nothing

            'nothing でエラーが出ないことを確認
            tra.SetValue(sho, Nothing)
            tra.SetValue(int, Nothing)
            tra.SetValue(lng, Nothing)
            tra.SetValue(str, Nothing)
            tra.SetValue(myDate, Nothing)

            Console.WriteLine(sho)
            Console.WriteLine(int)
            Console.WriteLine(lng)
            Console.WriteLine(str)
            Console.WriteLine(myDate)
            Console.WriteLine()

            'DBNull でエラーが出ないことを確認
            tra.SetValue(sho, dbNull)
            tra.SetValue(int, dbNull)
            tra.SetValue(lng, dbNull)
            tra.SetValue(str, dbNull)
            tra.SetValue(myDate, dbNull)

            Console.WriteLine(sho)
            Console.WriteLine(int)
            Console.WriteLine(lng)
            Console.WriteLine(str)
            Console.WriteLine(myDate)
            Console.WriteLine()

            '値がある場合 でエラーが出ないことを確認
            tra.SetValue(sho, 0)
            tra.SetValue(int, 0)
            tra.SetValue(lng, 0)
            tra.SetValue(str, "あ")
            tra.SetValue(myDate, Now)

            Console.WriteLine(sho)
            Console.WriteLine(int)
            Console.WriteLine(lng)
            Console.WriteLine(str)
            Console.WriteLine(myDate)
            Console.WriteLine()

            '値がある場合 でエラーが出ないことを確認
            tra.SetValue(sho, 100)
            tra.SetValue(int, 200)
            tra.SetValue(lng, 300)
            tra.SetValue(str, "abc")
            tra.SetValue(myDate, Now)

            Console.WriteLine(sho)
            Console.WriteLine(int)
            Console.WriteLine(lng)
            Console.WriteLine(str)
            Console.WriteLine(myDate)
            Console.WriteLine()

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub


End Class