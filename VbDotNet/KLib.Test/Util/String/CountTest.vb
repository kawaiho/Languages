Public Class CountTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim c As New KLib.Util.String.Count
        Dim ans As New List(Of Integer)

        'ans.Add(c.GetStringCount("abcd", "a"))
        'ans.Add(c.GetStringCount("abcabc", "a"))
        'ans.Add(c.GetStringCount("abcd", "ab"))
        'ans.Add(c.GetStringCount("12345678901234567890", "123"))
        'ans.Add(c.GetStringCount("12345678901234567890", "3"))
        'ans.Add(c.GetStringCount("‚ ‚¢‚¤‚¦‚¨1234567890‚ ‚¢‚¤‚¦‚¨", "‚ "))
        'ans.Add(c.GetStringCount("111222333", "11"))
        'ans.Add(c.GetStringCount("1212121212", "21"))
        'ans.Add(c.GetStringCount("‚ ‚¢‚¤‚¦‚¨12345‚¨1678‚¨1", "‚¨1"))
        ans.Add(c.GetStringCount("", "123"))
        ans.Add(c.GetStringCount("‚ ‚¢‚¤‚¦‚¨12345‚¨1678‚¨1", ""))
        ans.Add(c.GetStringCount("‚ ‚¢‚¤‚¦‚¨", "‚ ‚¢‚¤‚¦‚¨‚ ‚¢‚¤‚¦‚¨"))

        For i As Integer = 0 To ans.Count - 1
            Console.WriteLine(ans(i))
        Next

    End Sub

End Class