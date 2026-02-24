Public Class FormPositionTest

    Private clsF As KLib.FileUtil.FormPosition

    Private Sub frmFormPosition_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        clsF = New KLib.FileUtil.FormPosition
        clsF.SaveFileName = TestStart.TEMP_DIRECTORY & "FPositionFile\" & Me.Name & ".txt"
        clsF.ReadFile(Me)

    End Sub

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        clsF.SaveFile(Me)
        Me.Close()

    End Sub

End Class