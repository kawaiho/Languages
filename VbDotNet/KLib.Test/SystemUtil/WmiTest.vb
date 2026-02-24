Public Class WmiTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim c As New KLib.SystemUtil.Wmi
        Dim listWmi As New List(Of KLib.SystemUtil.WmiInfo)
        Dim listProp As New List(Of String)

        'プロパティを指定しない
        listWmi = c.GetWmiInfo("Win32_GroupUser")
        c.Console_Wmi(listWmi)

        'プロパティを指定するなら
        'listProp.Add("GroupComponent")
        'listWmi = c.GetWmiInfo("Win32_GroupUser", listProp)

    End Sub

#Region "管理者権限のユーザーを取得しセットする"

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim c As New KLib.SystemUtil.Wmi
        Console.WriteLine(c.GetAdminUser())

    End Sub

#End Region

End Class