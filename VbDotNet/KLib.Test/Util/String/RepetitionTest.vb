Public Class RepetitionTest

    Private repetition As New KLib.Util.String.Repetition

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim ar As New List(Of String)
        ar.Add("çëåÍ")
        ar.Add("çëåÍ")
        ar.Add("âpåÍ")
        ar.Add("âpåÍ")
        ar.Add("êîäw")

        KLib.DebugUtil.Dw.Out(ar)

        KLib.DebugUtil.Dw.Out(repetition.Remove(ar))

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim ar As New Dictionary(Of Integer, String)
        ar.Add(1, "çëåÍ")
        ar.Add(2, "çëåÍ")
        ar.Add(3, "âpåÍ")
        ar.Add(4, "âpåÍ")
        ar.Add(5, "êîäw")

        KLib.DebugUtil.Dw.Out(ar)
        KLib.DebugUtil.Dw.Out(repetition.Remove(ar))

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Dim list As New List(Of String)
        list.Add("a")
        list.Add("b")
        list.Add("b")
        list.Add("c")
        list.Add("c")
        list.Add("c")

        Dim newList As List(Of String) = repetition.Rename(list, "_")
        KLib.DebugUtil.Dw.Out(newList)

    End Sub

    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click

        Dim list As New List(Of String)
        list.Add("a")
        list.Add("b")
        list.Add("b")
        list.Add("c")
        list.Add("c")
        list.Add("d")
        list.Add("e")
        list.Add("f")
        list.Add("g")
        list.Add("g")
        list.Add("g")

        Dim newList As List(Of String) = repetition.RenameToSeqNo(list, True)
        KLib.DebugUtil.Dw.Out(newList)

    End Sub
End Class
