Public Class ListCompareTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim list1 As New List(Of String)
        Dim list2 As New List(Of String)

        list1.Add("‘Œê")
        list1.Add("‘Œê")
        list1.Add("‰pŒê1")
        list1.Add("‰pŒê2")
        list1.Add("")
        list1.Add("”Šw1")

        list2.Add("‘Œê")
        list2.Add("‘Œê2")
        list2.Add("‰pŒê1")
        list2.Add("‰pŒê1")
        list2.Add("‰pŒê2")
        list2.Add("”Šw2")
        list2.Add("”Šw2")
        list2.Add("")
        list2.Add("true")

        Dim c As New KLib.Util.listCompare
        Dim listCompare As New List(Of KLib.Util.ComparePair)
        listCompare = c.GetDifference(list1, list2)

    End Sub

End Class