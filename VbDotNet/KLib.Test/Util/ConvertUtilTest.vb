Public Class ConvertUtilTest

    Dim mConvert As New KLib.Util.ConvertUtil

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim myList As List(Of List(Of String))
        myList = KLib.DebugUtil.MakeData.ListofList

        Dim dt As DataTable = mConvert.ListStoDt(myList, False)
        KLib.DebugUtil.Dw.Out(dt)

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        KLib.DebugUtil.Dw.Out(mConvert.DictIStoArray(KLib.DebugUtil.MakeData.Dictionary_IS))

    End Sub


    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        KLib.DebugUtil.Dw.Out(mConvert.DictISStoDt(KLib.DebugUtil.MakeData.Dictionary_ItoSS))

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        Dim s1 As String = "$100"
        Dim s2 As String = "1,000"
        Dim s3 As String = "a"

        Console.WriteLine(KLib.Util.ConvertUtil.ToInt32(s1))
        Console.WriteLine(KLib.Util.ConvertUtil.ToInt32(s2))
        Console.WriteLine(KLib.Util.ConvertUtil.ToInt32(s3))

    End Sub
End Class
