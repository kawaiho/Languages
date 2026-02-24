'*******************************************************************
' 概要　　：システムに関するTips
'*******************************************************************

Public Class NetWorkUtilTest

    Private OnLine As Boolean = False

#Region "オンラインかどうか"

    'ネットワーク接続しているかどうか
    'IPアドレスなど
    Private Sub btnOnOff_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnOnOff.Click

        Dim ip As New KLib.SystemUtil.NetworkUtil

        If ip.chkIpAdpt() = 0 Then
            'Off Line
            OnLine = False
        Else
            'On Line
            OnLine = True
        End If

        Console.WriteLine(OnLine)

    End Sub

#End Region


End Class
