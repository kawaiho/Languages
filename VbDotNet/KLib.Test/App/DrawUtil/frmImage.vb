Public Class frmImage

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim c As New MyLib.Image
        'イメージエンコーダに関する情報
        Dim ici As System.Drawing.Imaging.ImageCodecInfo

        ici = c.GetEncoderInfo("image/jpeg")

        If ici IsNot Nothing Then
            Console.WriteLine("あり")
        Else
            Console.WriteLine("なし")
        End If

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim saveDir As String = "D:\Kawai\Temp\image\"

        Dim c As New MyLib.Image
        Dim bmp1 As Bitmap = c.CaptureControlDotNet(Me)
        Dim bmp2 As Bitmap = c.CaptureControl(Me)
        Dim bmp3 As Bitmap = c.CaptureControlXP(Me)

        ' 取得した画像の保存
        bmp1.Save(saveDir & "test1_1.jpg", System.Drawing.Imaging.ImageFormat.Jpeg)
        bmp1.Save(saveDir & "test1_2.jpg")
        bmp1.Save(saveDir & "test1_3.png")
        bmp1.Save(saveDir & "test1_4.bmp")
        bmp1.Save(saveDir & "test1_5.bmp", System.Drawing.Imaging.ImageFormat.Jpeg)
        bmp2.Save(saveDir & "test2.jpg", System.Drawing.Imaging.ImageFormat.Jpeg)
        bmp3.Save(saveDir & "test3.jpg", System.Drawing.Imaging.ImageFormat.Jpeg)

    End Sub

    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click

        Dim saveDir As String = "D:\Kawai\Temp\image\"
        Dim c As New MyLib.Image
        Dim bmp As Bitmap = DirectCast(System.Drawing.Bitmap.FromFile(saveDir & "test1_2.jpg"), Bitmap)

        '印刷１
        'c.PrintImage(bmp)

        '印刷２
        Dim pd As New System.Drawing.Printing.PrintDocument
        pd.DefaultPageSettings.Landscape = True
        c.PrintImage(bmp, pd)

    End Sub

End Class