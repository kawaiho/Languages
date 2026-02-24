Public Class ConversionTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim strSample As New ArrayList
        strSample.Add("abc")
        strSample.Add("a b c")
        strSample.Add("a b c ")
        strSample.Add(" a b c ")
        strSample.Add("12345")
        strSample.Add("あいうえお")
        strSample.Add("aあbcい")
        strSample.Add("ばびぶはﾟひﾞふ")
        strSample.Add("")

        Dim c As New KLib.Util.String.Conversion

        For Each s As String In strSample
            Console.WriteLine(c.GetMojiSpace(s, 2))
        Next

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim c As New KLib.Util.String.Conversion
        Dim arrStr(2) As String
        Dim arrInt(2) As Integer

        arrStr(0) = "a"
        arrStr(1) = "b"
        arrStr(2) = "c"

        arrInt(0) = 1
        arrInt(1) = 2
        arrInt(2) = 3

        Console.WriteLine(c.AddComma(arrStr, True))
        Console.WriteLine(c.AddComma(arrStr, False))
        Console.WriteLine(c.AddComma(arrInt, True))
        Console.WriteLine(c.AddComma(arrInt, False))

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Try
            'Dim dt As Date
            'Dim str As String = "26"

            'dt = CDate(str)

            'Console.WriteLine(dt.ToString("yyyy/MM/dd"))
            'Console.WriteLine(dt.ToString("yyyyMMdd"))

            Dim c As New KLib.Util.String.Conversion
            '正常確認テスト
            Console.WriteLine(c.GetDate("5").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("15").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("815").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("0815").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("50815").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("050815").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("0050815").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("20050815").ToString("yyyy/MM/dd"))

            Console.WriteLine(c.GetDate(5).ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate(15).ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate(815).ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate(815).ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate(50815).ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate(50815).ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate(50815).ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate(20050815).ToString("yyyy/MM/dd"))

            '例外エラーテスト
            Console.WriteLine(c.GetDate("200508151").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("１").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("1561").ToString("yyyy/MM/dd"))
            Console.WriteLine(c.GetDate("ab").ToString("yyyy/MM/dd"))

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        Try
            Dim c As New KLib.Util.String.Conversion

            Console.WriteLine(c.GetNameRemoveSeqNo("TextBox1"))
            Console.WriteLine(c.GetNameRemoveSeqNo("Text1Box"))
            Console.WriteLine(c.GetNameRemoveSeqNo("1TextBox"))
            Console.WriteLine(c.GetNameRemoveSeqNo("a123"))
            Console.WriteLine(c.GetNameRemoveSeqNo("123"))
            Console.WriteLine(c.GetNameRemoveSeqNo("TextBox１"))
            Console.WriteLine(c.GetNameRemoveSeqNo("TextBox一二"))
            Console.WriteLine(c.GetNameRemoveSeqNo("TextBox一"))
            Console.WriteLine(c.GetNameRemoveSeqNo("Text一"))
            Console.WriteLine(c.GetNameRemoveSeqNo("TextBox一ニ三四五"))
            Console.WriteLine(c.GetNameRemoveSeqNo("TextBoxⅠⅱ"))
            Console.WriteLine(c.GetNameRemoveSeqNo("TextBox①"))

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click

        Try
            Dim c As New KLib.Util.String.Conversion

            Console.WriteLine(c.GetJoinedText("a", 3))
            Console.WriteLine(c.GetJoinedText(" ", 3))
            Console.WriteLine(c.GetJoinedText("あ", 0))
            Console.WriteLine(c.GetJoinedText("あああ", 0))

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub Button6_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button6.Click

        Try
            Dim c As New KLib.Util.String.Conversion

            Console.WriteLine(c.Get結合文字列("052", "123", "4567", "-"))
            Console.WriteLine(c.Get結合文字列("あ", "い", "う", ""))
            Console.WriteLine(c.Get結合文字列("", "", "", ""))
            Console.WriteLine(c.Get結合文字列("052", "123", "4567", " "))

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

End Class