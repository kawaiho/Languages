Public Class ExtractTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            Dim c As New KLib.Util.String.Extract

            Dim sam1 As String = "123-4567"
            Dim sam2 As String = "123"
            Dim sam3 As String = "123-45"

            Console.WriteLine(c.Substring(sam1, 0, 3))
            Console.WriteLine(c.Substring(sam1, 4, 4))

            Console.WriteLine(c.Substring(sam2, 0, 3))
            Console.WriteLine(c.Substring(sam2, 4, 4))

            Console.WriteLine(c.Substring(sam3, 0, 3))
            Console.WriteLine(c.Substring(sam3, 4, 4))

            Console.WriteLine(c.Substring(sam3, 0))
            Console.WriteLine(c.Substring(sam3, 4))

            Console.WriteLine(c.Substring(sam3, 5, 10))
            Console.WriteLine(c.Substring(sam3, 5))
            Console.WriteLine(c.Substring(sam3, 6))

            'Ç®Ç‹ÇØ ÉGÉâÅ[î≠ê∂
            'Console.WriteLine(sam3.Substring(0, -1))
            'Console.WriteLine(sam3.Substring(-1, 3))
            'Console.WriteLine(sam3.Substring(0))

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim c As New KLib.Util.String.Extract
        Dim tmp As Nullable(Of Integer)
        tmp = c.GetTailNumber("")

        If tmp.Equals(Nothing) Then
            Console.WriteLine("Nothing")
        Else
            Console.WriteLine(tmp)
        End If

        Console.WriteLine(c.GetTailNumber("asg"))
        Console.WriteLine(c.GetTailNumber("asg0"))
        Console.WriteLine(c.GetTailNumber("asg1"))
        Console.WriteLine(c.GetTailNumber(""))
        Console.WriteLine(c.GetTailNumber("asg10"))
        Console.WriteLine(c.GetTailNumber("99asg54"))
        Console.WriteLine(c.GetTailNumber("9954"))
        Console.WriteLine(c.GetTailNumber("a59954"))
        Console.WriteLine(c.GetTailNumber("ÇPÇQ"))
        Console.WriteLine(c.GetTailNumber("ÇìÇìÇQ"))
        Console.WriteLine(c.GetTailNumber("123154684"))

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Dim c As New KLib.Util.String.Extract
        Dim target As Decimal
        Dim int As Integer
        Dim dec As Integer

        target = CDec(1234.56)
        int = 0
        dec = 0
        c.GetDecimalSplit(target, int, dec)
        Console.WriteLine(target & "," & int & "," & dec)

        target = CDec(1234)
        int = 0
        dec = 0
        c.GetDecimalSplit(target, int, dec)
        Console.WriteLine(target & "," & int & "," & dec)

        target = CDec(0.56)
        int = 0
        dec = 0
        c.GetDecimalSplit(target, int, dec)
        Console.WriteLine(target & "," & int & "," & dec)

        target = CDec(0)
        int = 0
        dec = 0
        c.GetDecimalSplit(target, int, dec)
        Console.WriteLine(target & "," & int & "," & dec)

    End Sub

End Class