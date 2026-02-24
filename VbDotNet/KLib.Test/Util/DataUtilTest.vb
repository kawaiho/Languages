Public Class DataUtilTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim dt As DataTable = KLib.DebugUtil.MakeData.DataTableRandom()
        Dim c As New KLib.Util.DataUtil

        Dim sortDt As DataTable = c.GetSortedDataTable(dt, "NO DESC,ALP DESC")
        KLib.DebugUtil.Dw.Out(sortDt)

        Dim sortDt2 As DataTable = c.GetSortedDataTable(dt, "NO,ALP DESC")
        KLib.DebugUtil.Dw.Out(sortDt2)

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim dt As DataTable = KLib.DebugUtil.MakeData.DataTable
        Dim c As New KLib.Util.DataUtil

        Dim newDt As DataTable = c.GetSpecifiedRangeDataTable(dt, 80, 90)
        KLib.DebugUtil.Dw.Out(newDt)

        Dim newDt2 As DataTable = c.GetSpecifiedRangeDataTable(dt, 80, Nothing)
        KLib.DebugUtil.Dw.Out(newDt2)

        Dim newDt3 As DataTable = c.GetSpecifiedRangeDataTable(dt, 0, 0)
        KLib.DebugUtil.Dw.Out(newDt3)

        Dim newDt4 As DataTable = c.GetSpecifiedRangeDataTable(dt, 0, -1)
        KLib.DebugUtil.Dw.Out(newDt4)

        Dim newDt5 As DataTable = c.GetSpecifiedRangeDataTable(dt, -1, 5)
        KLib.DebugUtil.Dw.Out(newDt5)

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Dim dt1 As DataTable = KLib.DebugUtil.MakeData.DataTable10
        Dim dt2 As DataTable = KLib.DebugUtil.MakeData.DataTable20
        Dim c As New KLib.Util.DataUtil
        Dim newDt As DataTable = c.GetMergeDataTable(dt1, dt2)
        KLib.DebugUtil.Dw.Out(newDt)

        dt1 = c.GetMergeDataTable(dt1, dt1)
        KLib.DebugUtil.Dw.Out(dt1)

    End Sub

End Class